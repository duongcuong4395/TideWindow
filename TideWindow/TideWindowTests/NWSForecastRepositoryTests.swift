//
//  NWSForecastRepositoryTests.swift
//  TideWindowTests
//
//  The National Weather Service forecast, and MET Norway behind it. The network
//  is never touched.
//

import Foundation
import Testing
@testable import TideWindow

@Suite("National Weather Service parsing")
struct NWSParsingTests {

    private static func hour(_ text: String) -> Date { MetNoRequest.iso8601.date(from: "2026-12-31T\(text):00:00Z")! }

    private func layers(
        speed: String = #"{"validTime":"2026-12-31T17:00:00+00:00/PT3H","value":36}"#,
        gust: String = #"{"validTime":"2026-12-31T17:00:00+00:00/PT1H","value":54},{"validTime":"2026-12-31T18:00:00+00:00/PT2H","value":36}"#,
        unit: String = "wmoUnit:km_h-1"
    ) -> Data {
        Data("""
        {"properties":{
          "windSpeed":{"uom":"\(unit)","values":[\(speed)]},
          "windGust":{"uom":"\(unit)","values":[\(gust)]},
          "windDirection":{"uom":"wmoUnit:degree_(angle)","values":[{"validTime":"2026-12-31T12:00:00+00:00/P1D","value":180}]},
          "skyCover":{"uom":"wmoUnit:percent","values":[{"validTime":"2026-12-31T12:00:00+00:00/P1DT6H","value":40}]}
        }}
        """.utf8)
    }

    private func parse(_ data: Data) throws -> [ForecastSample] {
        try NWSForecastRepository.parse(data, expiresAt: .distantFuture, fetchedAt: .distantPast)
    }

    @Test("Layers with different intervals line up hour by hour, in m/s")
    func layersLineUp() throws {
        let samples = try parse(layers())
        #expect(samples.map(\.validAt) == ["17", "18", "19"].map(Self.hour))
        #expect(samples.map(\.windSpeedMps) == [10, 10, 10])
        #expect(samples.map(\.windGustMps) == [15, 10, 10])
        #expect(samples.allSatisfy { $0.windFromDegrees == 180 && $0.cloudAreaFractionPercent == 40 })
        #expect(samples[0].validUntil == Self.hour("18"))
    }

    @Test("Metres per second are read as they are")
    func metresPerSecond() throws {
        #expect(try parse(layers(unit: "wmoUnit:m_s-1")).first?.windSpeedMps == 36)
    }

    @Test("An unknown unit is an error, not a number")
    func unknownUnit() {
        #expect(throws: AppError.forecastUnavailable) { try parse(layers(unit: "wmoUnit:kt")) }
    }

    @Test("A missing gust stays missing; a missing wind speed drops the hour")
    func missingValues() throws {
        let noGust = try parse(layers(gust: #"{"validTime":"2026-12-31T17:00:00+00:00/PT1H","value":null}"#))
        #expect(noGust.count == 3 && noGust.allSatisfy { $0.windGustMps == nil })
        let noSpeed = try parse(layers(speed: #"{"validTime":"2026-12-31T17:00:00+00:00/PT3H","value":null}"#))
        #expect(noSpeed.isEmpty)
    }

    @Test("Intervals", arguments: [
        ("PT1H", 3600.0), ("PT18H", 64_800), ("P1D", 86_400), ("P7DT12H", 648_000), ("PT30M", 1800),
    ])
    func intervals(duration: String, seconds: Double) {
        let interval = NWSForecastRepository.interval("2026-12-31T17:00:00+00:00/\(duration)")
        #expect(interval == DateInterval(start: Self.hour("17"), duration: seconds))
    }

    @Test("Malformed intervals are refused", arguments: ["", "2026-12-31T17:00:00+00:00", "x/PT1H", "2026-12-31T17:00:00+00:00/PT0H",
        "2026-12-31T17:00:00+00:00/P1M", "2026-12-31T17:00:00+00:00/PT5", "2026-12-31T17:00:00+00:00/3H",
    ])
    func malformedIntervals(text: String) {
        #expect(NWSForecastRepository.interval(text) == nil)
    }

    /// Bodega Harbor, 31 December: scored Go, 90, from 15 kt of sustained wind
    /// while the gust was 29 kt and the limit 20.
    @Test("A gust above the limit is a Skip however calm the average looks")
    func gustOverTheLimitSkips() throws {
        let start = Self.hour("17").addingTimeInterval(13 * 60)
        let window = TideWindow(
            id: UUID(), spotId: UUID(), startAt: start, endAt: Self.hour("20"),
            midHeightMeters: 1, score: 0, verdict: .skip, confidence: .tideOnly, status: .derived,
            tideFactor: 0, windFactor: 0, conditionFactor: 0, rationale: "", scoredAt: .distantPast
        )
        // 27.8 km/h is 15 kt, 53.7 km/h is 29 kt. The gust hour starts before
        // the window does, and still blows through its first 47 minutes.
        let samples = try NWSForecastRepository.parse(
            layers(
                speed: #"{"validTime":"2026-12-31T17:00:00+00:00/PT3H","value":27.8}"#,
                gust: #"{"validTime":"2026-12-31T17:00:00+00:00/PT1H","value":53.7},{"validTime":"2026-12-31T18:00:00+00:00/PT2H","value":15}"#
            ),
            expiresAt: .distantFuture, fetchedAt: start
        )
        let result = ScoringUseCaseImpl().score(
            window: window, rule: RulePresets.lastOfTheEbb(), samples: samples,
            coordinate: Coordinate(latitude: 38.31, longitude: -123.05), now: start
        )
        #expect(result.verdict == .skip)
        #expect(result.confidence == .full)
    }
}

@Suite("National Weather Service requests", .serialized)
struct NWSRequestTests {

    private let span = DateInterval(start: .now, duration: 6 * 3600)

    /// Starts on the current hour, so the samples fall inside `span`.
    private static var forecastBody: String {
        let hour = Date(timeIntervalSince1970: (Date().timeIntervalSince1970 / 3600).rounded(.down) * 3600)
        let time = MetNoRequest.iso8601.string(from: hour).replacing("+0000", with: "+00:00") + "/PT9H"
        func layer(_ unit: String) -> String { #"{"uom":"\#(unit)","values":[{"validTime":"\#(time)","value":18}]}"# }
        return """
        {"properties":{"windSpeed":\(layer("wmoUnit:km_h-1")),"windGust":\(layer("wmoUnit:km_h-1")),\
        "windDirection":\(layer("wmoUnit:degree_(angle)")),"skyCover":\(layer("wmoUnit:percent"))}}
        """
    }

    private static let point = #"{"properties":{"gridId":"MTR","gridX":68,"gridY":133}}"#

    private func samples(_ repository: NWSForecastRepository) async throws -> [ForecastSample] {
        try await repository.samples(latitude: 38.31, longitude: -123.05, covering: span)
    }

    @Test("Looks the point up, then asks for its grid, and identifies itself")
    func requests() async throws {
        RoutedURLProtocol.reset(["/points/": (200, Self.point), "/gridpoints/": (200, Self.forecastBody)])
        let result = try await samples(NWSForecastRepository(session: RoutedURLProtocol.session()))

        #expect(result.isEmpty == false)
        #expect(RoutedURLProtocol.seen.map { $0.url?.path() } == ["/points/38.3100,-123.0500", "/gridpoints/MTR/68,133"])
        #expect(RoutedURLProtocol.seen.allSatisfy {
            $0.value(forHTTPHeaderField: "User-Agent")?.hasPrefix("TideWindow/") == true
        })
    }

    @Test("A second refresh within the hour costs nothing")
    func cached() async throws {
        RoutedURLProtocol.reset(["/points/": (200, Self.point), "/gridpoints/": (200, Self.forecastBody)])
        let repository = NWSForecastRepository(session: RoutedURLProtocol.session())
        _ = try await samples(repository)
        _ = try await samples(repository)
        #expect(RoutedURLProtocol.seen.count == 2)
    }

    @Test("A grid that no longer answers is looked up again")
    func redrawnGrid() async throws {
        RoutedURLProtocol.reset(["/points/": (200, Self.point), "/gridpoints/": (404, "")])
        let repository = NWSForecastRepository(session: RoutedURLProtocol.session())
        await #expect(throws: AppError.forecastUnavailable) { try await samples(repository) }
        await #expect(throws: AppError.forecastUnavailable) { try await samples(repository) }
        #expect(RoutedURLProtocol.seen.filter { $0.url?.path().hasPrefix("/points/") == true }.count == 2)
    }

    @Test("A page that is not a forecast is an outage, not a crash or a calm day")
    func garbage() async {
        RoutedURLProtocol.reset(["/points/": (200, "<html></html>")])
        let repository = NWSForecastRepository(session: RoutedURLProtocol.session())
        await #expect(throws: AppError.forecastUnavailable) { try await samples(repository) }
    }
}

@Suite("Second forecast source")
struct FallbackForecastTests {

    private let epoch = Date(timeIntervalSince1970: 1_786_000_000)
    private let first = MockForecastRepository()
    private let second = MockForecastRepository(samples: [])

    private func ask() async throws -> [ForecastSample] {
        try await FallbackForecastRepository(primary: first, fallback: second).samples(
            latitude: 38, longitude: -123, covering: DateInterval(start: epoch, duration: 3600)
        )
    }

    @Test("The second is left alone while the first answers")
    func firstAnswers() async throws {
        #expect(try await ask().isEmpty == false)
        #expect(await second.samplesCallCount == 0)
    }

    @Test("The second answers when the first fails, and its error is the one reported")
    func firstFails() async throws {
        await first.setError(.forecastUnavailable)
        #expect(try await ask().isEmpty)
        await second.setError(.forecastRejected(reason: "403"))
        await #expect(throws: AppError.forecastRejected(reason: "403")) { try await ask() }
    }

    @Test("A cancelled refresh does not start a second request")
    func cancelled() async {
        await first.setDelay(5)
        let task = Task { try await ask() }
        try? await Task.sleep(for: .milliseconds(50))
        task.cancel()
        await #expect(throws: CancellationError.self) { try await task.value }
        #expect(await second.samplesCallCount == 0)
    }
}

/// Answers by path prefix. `StubURLProtocol` answers from one shared queue, so
/// two suites using it at the same time would take each other's responses.
private final class RoutedURLProtocol: URLProtocol, @unchecked Sendable {
    private static let lock = NSLock()
    nonisolated(unsafe) private static var routes: [String: (Int, String)] = [:]
    nonisolated(unsafe) private static var requests: [URLRequest] = []

    static var seen: [URLRequest] { lock.withLock { requests } }

    static func reset(_ routes: [String: (Int, String)]) {
        lock.withLock {
            self.routes = routes
            requests = []
        }
    }

    static func session() -> URLSession {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [RoutedURLProtocol.self]
        return URLSession(configuration: configuration)
    }

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func stopLoading() {}

    override func startLoading() {
        let path = request.url?.path() ?? ""
        let (status, body) = Self.lock.withLock {
            Self.requests.append(request)
            return Self.routes.first { path.hasPrefix($0.key) }?.value ?? (500, "")
        }
        if let url = request.url,
           let response = HTTPURLResponse(url: url, statusCode: status, httpVersion: nil, headerFields: nil) {
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        }
        client?.urlProtocol(self, didLoad: Data(body.utf8))
        client?.urlProtocolDidFinishLoading(self)
    }
}
