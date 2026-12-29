//
//  RefreshCancellationTests.swift
//  TideWindowTests
//
//  A refresh can be cut short in two ways: the R-2.4.1 deadline, and the view
//  that asked for it going away. Neither may damage what the user already had.
//

import Foundation
import Testing
@testable import TideWindow

@Suite("Cancelled requests are reported as cancelled, not as an outage")
struct CancelledRequestTests {

    private func outcome(
        _ request: @escaping @Sendable () async throws -> Void
    ) async -> (any Error)? {
        let task = Task { try await request() }
        try? await Task.sleep(for: .milliseconds(100))
        task.cancel()
        do {
            try await task.value
            return nil
        } catch {
            return error
        }
    }

    @Test("MET Norway")
    func metNorway() async {
        let repository = MetNoForecastRepository(session: StallingURLProtocol.session())
        let error = await outcome {
            _ = try await repository.samples(
                latitude: 37.8, longitude: -122.4,
                covering: DateInterval(start: .now, duration: 3600)
            )
        }
        #expect(error is CancellationError, "got \(String(describing: error))")
    }

    @Test("NOAA CO-OPS")
    func coOps() async {
        let repository = CoOpsTidePredictionRepository(
            session: StallingURLProtocol.session(), stationIndex: MockStationIndex()
        )
        let error = await outcome {
            _ = try await repository.extremes(
                stationId: "9414290", from: .now, to: .now.addingTimeInterval(86_400)
            )
        }
        #expect(error is CancellationError, "got \(String(describing: error))")
    }
}

@MainActor
@Suite("An interrupted refresh keeps what the user had — R-2.4.1")
struct InterruptedRefreshTests {

    private static let epoch = Date(timeIntervalSince1970: 1_786_000_000)

    private let spot = Spot(
        id: UUID(), name: "Alpha", latitude: 37.8199, longitude: -122.4783,
        status: .active, createdAt: epoch, updatedAt: epoch,
        sortIndex: 0, stationId: "9414290"
    )

    private func makeSUT(
        store: MockWindowRepository,
        forecast: any ForecastRepository,
        budget: TimeInterval = 6
    ) -> WindowsViewModel {
        WindowsViewModel(
            spotRepository: MockSpotRepository(spots: [spot]),
            ruleRepository: MockRuleRepository(rules: [spot.id: RulePresets.lastOfTheEbb()]),
            windowRepository: store,
            derivation: ThreeWindows(),
            forecast: forecast,
            entitlement: MockEntitlementService(entitlement: .pro),
            stationIndex: MockStationIndex(),
            clock: FixedClock(at: Self.epoch),
            fanOutBudget: budget
        )
    }

    // MARK: - The deadline

    @Test("Hitting the deadline does not replace saved full scores with tide-only ones")
    func deadlineKeepsSavedScores() async throws {
        let store = MockWindowRepository()
        await makeSUT(store: store, forecast: MockForecastRepository()).load()
        let saved = try await store.windows(forSpot: spot.id)
        try #require(saved.count == 3)
        try #require(saved.allSatisfy { $0.confidence == .full })

        let sut = makeSUT(
            store: store,
            forecast: MetNoForecastRepository(session: StallingURLProtocol.session()),
            budget: 0.2
        )
        await sut.load()

        #expect(try await store.windows(forSpot: spot.id) == saved)

        // The list still answers, and says which half of the answer is missing.
        let shown = try #require(sut.state.value).map(\.window)
        #expect(shown.allSatisfy { $0.confidence == .tideOnly && $0.verdict != .go })
        #expect(Set(shown.map(\.id)) == Set(saved.map(\.id)), "a tapped row still opens")
        #expect(sut.forecastBanner != nil)
    }

    @Test("A first load that hits the deadline shows tide-only windows that can be opened")
    func deadlineOnFirstLoad() async throws {
        let store = MockWindowRepository()
        let sut = makeSUT(
            store: store,
            forecast: MetNoForecastRepository(session: StallingURLProtocol.session()),
            budget: 0.2
        )
        await sut.load()

        let shown = try #require(sut.state.value).map(\.window)
        #expect(shown.count == 3)
        #expect(shown.allSatisfy { $0.confidence == .tideOnly })
        let saved = try await store.windows(forSpot: spot.id)
        #expect(Set(shown.map(\.id)) == Set(saved.map(\.id)))
    }

    // MARK: - The view going away

    @Test("Leaving the tab during the first load does not end in the empty screen")
    func leavingDuringFirstLoad() async throws {
        let forecast = MockForecastRepository()
        await forecast.setDelay(0.2)
        let sut = makeSUT(store: MockWindowRepository(), forecast: forecast)

        let view = Task { await sut.load() }
        try await Task.sleep(for: .milliseconds(50))
        view.cancel()
        await view.value

        #expect(sut.state.value?.count == 3, "got \(sut.state)")
    }

    @Test("A pull-to-refresh that is cancelled leaves the list in place")
    func cancelledPullKeepsTheList() async throws {
        let forecast = MockForecastRepository()
        let sut = makeSUT(store: MockWindowRepository(), forecast: forecast)
        await sut.load()
        try #require(sut.state.value?.count == 3)

        await forecast.setDelay(0.2)
        let pull = Task { await sut.refresh(manual: true) }
        try await Task.sleep(for: .milliseconds(50))
        pull.cancel()
        await pull.value

        #expect(sut.state.value?.count == 3, "got \(sut.state)")
    }
}

// MARK: - Stubs

/// Accepts every request and never answers, like a stalled connection. The real
/// `URLSession` is what matters here: it reports cancellation as
/// `URLError.cancelled`, which a hand-written mock would not reproduce.
private final class StallingURLProtocol: URLProtocol, @unchecked Sendable {
    static func session() -> URLSession {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [StallingURLProtocol.self]
        return URLSession(configuration: configuration)
    }

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func startLoading() {}
    override func stopLoading() {}
}

private struct ThreeWindows: WindowDerivationServicing {
    func deriveWindows(
        for spot: Spot, rule: WindowRule, horizonDays: Int
    ) async throws -> [TideWindow] {
        let epoch = Date(timeIntervalSince1970: 1_786_000_000)
        return (1...3).map { index in
            let start = epoch.addingTimeInterval(Double(index) * 6 * 3600)
            return TideWindow(
                id: UUID(), spotId: spot.id,
                startAt: start, endAt: start.addingTimeInterval(2 * 3600),
                midHeightMeters: 1.0, score: 0, verdict: .skip,
                confidence: .tideOnly, status: .derived,
                tideFactor: 0, windFactor: 0, conditionFactor: 0,
                rationale: "", scoredAt: .distantPast
            )
        }
    }
}
