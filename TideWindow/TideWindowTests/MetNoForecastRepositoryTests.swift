//
//  MetNoForecastRepositoryTests.swift
//  TideWindowTests
//
//  Parsing and R-2.5.1 cache behaviour. The network itself is never touched —
//  every assertion here runs against a fixture, because a test that calls
//  api.met.no is both flaky and a load contribution to a service that asks us
//  to cache.
//

import Foundation
import Testing
@testable import TideWindow

@Suite("MET Norway parsing and cache — R-2.5.1")
struct MetNoForecastRepositoryTests {

    private let fetchedAt = Date(timeIntervalSince1970: 1_786_000_000)

    private func envelope(_ rows: String) -> Data {
        Data(#"{"properties":{"timeseries":[\#(rows)]}}"#.utf8)
    }

    private func row(
        time: String, speed: String = "3.0", gust: String? = "7.2",
        direction: String = "315", cloud: String = "12.5", temperature: String = "16.1"
    ) -> String {
        var details = """
            "air_temperature":\(temperature),"cloud_area_fraction":\(cloud),\
            "wind_from_direction":\(direction),"wind_speed":\(speed)
            """
        if let gust { details += ",\"wind_speed_of_gust\":\(gust)" }
        return #"{"time":"\#(time)","data":{"instant":{"details":{\#(details)}}}}"#
    }

    @Test("A complete row maps to a ForecastSample")
    func parsesCompleteRow() throws {
        let samples = try MetNoForecastRepository.parse(
            envelope(row(time: "2026-08-11T12:00:00Z")),
            expiresAt: fetchedAt.addingTimeInterval(1800), fetchedAt: fetchedAt
        )

        let sample = try #require(samples.first)
        #expect(samples.count == 1)
        #expect(sample.windSpeedMps == 3.0)
        #expect(sample.windGustMps == 7.2)
        #expect(sample.windFromDegrees == 315)
        #expect(sample.cloudAreaFractionPercent == 12.5)
        #expect(sample.airTemperatureCelsius == 16.1)
        #expect(sample.validAt == Date(timeIntervalSince1970: 1_786_449_600))  // 2026-08-11T12:00:00Z
    }

    /// Gust is absent past +60 h even on `/complete`, which covers days 3–7 of
    /// our horizon. It must stay nil so `ScoringUseCaseImpl.speedFactor` applies
    /// its documented sustained-speed fallback, rather than this layer inventing
    /// a gust multiplier the forecast never claimed.
    @Test("A row without gust keeps windGustMps nil rather than substituting")
    func missingGustStaysNil() throws {
        let samples = try MetNoForecastRepository.parse(
            envelope(row(time: "2026-08-14T12:00:00Z", gust: nil)),
            expiresAt: fetchedAt, fetchedAt: fetchedAt
        )
        let sample = try #require(samples.first)
        #expect(sample.windGustMps == nil)
        #expect(sample.windSpeedMps == 3.0)
    }

    /// Defaulting a missing bearing to 0 would read as "due north" and feed the
    /// direction factor a confident wrong answer.
    @Test("A row missing wind speed or direction is dropped, not defaulted")
    func rowsMissingWindAreDropped() throws {
        let noSpeed = #"{"time":"2026-08-11T12:00:00Z","data":{"instant":{"details":{"wind_from_direction":315}}}}"#
        let noDirection = #"{"time":"2026-08-11T13:00:00Z","data":{"instant":{"details":{"wind_speed":3.0}}}}"#

        let samples = try MetNoForecastRepository.parse(
            envelope("\(noSpeed),\(noDirection),\(row(time: "2026-08-11T14:00:00Z"))"),
            expiresAt: fetchedAt, fetchedAt: fetchedAt
        )

        #expect(samples.count == 1)
        #expect(samples.first?.validAt == Date(timeIntervalSince1970: 1_786_456_800))  // 2026-08-11T14:00:00Z
    }

    @Test("An unparseable body throws rather than yielding an empty forecast")
    func malformedBodyThrows() {
        #expect(throws: AppError.forecastUnavailable) {
            try MetNoForecastRepository.parse(
                Data("<html>502 Bad Gateway</html>".utf8),
                expiresAt: fetchedAt, fetchedAt: fetchedAt
            )
        }
    }

    @Test("Every sample carries the response's expiry, so R-2.5.2 can age it")
    func expiryIsStampedOnSamples() throws {
        let expiresAt = fetchedAt.addingTimeInterval(900)
        let samples = try MetNoForecastRepository.parse(
            envelope("\(row(time: "2026-08-11T12:00:00Z")),\(row(time: "2026-08-11T13:00:00Z"))"),
            expiresAt: expiresAt, fetchedAt: fetchedAt
        )
        #expect(samples.count == 2)
        #expect(samples.allSatisfy { $0.expiresAt == expiresAt })
        #expect(samples.allSatisfy { $0.fetchedAt == fetchedAt })
    }

    /// R-1.1.2 again, one layer up: two spots inside the same 4-decimal cell are
    /// the same request on the wire, so they must be the same cache entry.
    @Test("The cache key is the truncated coordinate")
    func cacheKeyIsTruncated() {
        let a = MetNoForecastRepository.cacheKey(latitude: 37.819912, longitude: -122.478351)
        let b = MetNoForecastRepository.cacheKey(latitude: 37.819934, longitude: -122.478359)
        #expect(a == b)
        #expect(a == "37.8199,-122.4784")

        let far = MetNoForecastRepository.cacheKey(latitude: 37.8299, longitude: -122.4784)
        #expect(far != a)
    }
}
