//
//  SparseForecastTests.swift
//  TideWindowTests
//
//  From about the third day MET Norway publishes one sample every six hours, so
//  most two- and three-hour windows have none inside them. Those are scored from
//  the samples on either side, as an estimate that never reaches Go.
//

import Foundation
import Testing
@testable import TideWindow

@MainActor
@Suite("Windows between two forecast times — R-2.2.3")
struct SparseForecastTests {

    private static let epoch = Date(timeIntervalSince1970: 1_786_000_000)
    private static let knots = ScoringUseCaseImpl.metresPerSecondToKnots
    private let sut = ScoringUseCaseImpl()
    private let coordinate = Coordinate(latitude: 37.8183, longitude: -122.5280)

    /// Two hours long, starting `hours` after the epoch.
    private static func window(at hours: Double, spotId: UUID = UUID()) -> TideWindow {
        let start = epoch.addingTimeInterval(hours * 3600)
        return TideWindow(
            id: UUID(), spotId: spotId, startAt: start, endAt: start.addingTimeInterval(2 * 3600),
            midHeightMeters: 1, score: 0, verdict: .skip, confidence: .tideOnly, status: .derived,
            tideFactor: 0, windFactor: 0, conditionFactor: 0, rationale: "", scoredAt: .distantPast
        )
    }

    /// No gust, as MET Norway answers outside the Nordic area.
    private static func sample(
        at hours: Double, wind: Double, gust: Double? = nil, fetchedAt: Date = epoch
    ) -> ForecastSample {
        ForecastSample(
            id: UUID(), validAt: epoch.addingTimeInterval(hours * 3600),
            windSpeedMps: wind / knots, windGustMps: gust.map { $0 / knots },
            windFromDegrees: 315, cloudAreaFractionPercent: 0, airTemperatureCelsius: nil,
            expiresAt: epoch.addingTimeInterval(3600), fetchedAt: fetchedAt
        )
    }

    private func score(_ samples: [ForecastSample], now: Date = epoch) -> ScoredResult {
        // Comfort 12 kt, cutoff 20 kt.
        sut.score(
            window: Self.window(at: 2), rule: RulePresets.lastOfTheEbb(), samples: samples,
            coordinate: coordinate, now: now
        )
    }

    @Test("Calm on both sides: scored with wind, but never a Go")
    func calmOnBothSides() {
        let result = score([Self.sample(at: 0, wind: 5), Self.sample(at: 6, wind: 5)])
        #expect(result.confidence.rawValue == "estimated")
        #expect(result.windFactor == 1)
        #expect(result.verdict == .marginal)
        #expect(result.score == ScoringUseCaseImpl.goThreshold - 1, "ranks below every Go")
    }

    /// Capping instead of scaling gave 5 kt and 18 kt the same 69.
    @Test("Among estimates, the calmer window still scores higher")
    func calmerEstimateRanksHigher() {
        let calm = score([Self.sample(at: 0, wind: 5), Self.sample(at: 6, wind: 5)])
        let windy = score([Self.sample(at: 0, wind: 5), Self.sample(at: 6, wind: 18)])
        #expect(calm.score > windy.score)
    }

    @Test("The stronger side decides", arguments: [(5.0, 25.0), (25.0, 5.0)])
    func strongerSideDecides(before: Double, after: Double) {
        let result = score([Self.sample(at: 0, wind: before), Self.sample(at: 6, wind: after)])
        #expect(result.confidence.rawValue == "estimated")
        #expect(result.verdict == .skip)
    }

    @Test("A sample inside the window is used alone")
    func sampleInsideWins() {
        let result = score([
            Self.sample(at: 0, wind: 30), Self.sample(at: 3, wind: 5, gust: 8),
            Self.sample(at: 6, wind: 30),
        ])
        #expect(result.confidence == .full)
        #expect(result.verdict == .go)
    }

    /// The rules are gust limits. Without a gust the app cannot know they hold.
    @Test("Sustained wind alone is never a Go, however calm")
    func noGustIsNeverGo() {
        let result = score([Self.sample(at: 3, wind: 2)])
        #expect(result.confidence == .estimated)
        #expect(result.verdict == .marginal)
        #expect(result.score < ScoringUseCaseImpl.goThreshold)
    }

    @Test("One side only is not enough: past the end of the forecast stays tide-only")
    func oneSideIsTideOnly() {
        #expect(score([Self.sample(at: 0, wind: 5)]).confidence == .tideOnly)
        #expect(score([Self.sample(at: 6, wind: 5)]).confidence == .tideOnly)
    }

    @Test("A hole wider than the six-hour step is not bridged")
    func wideHoleIsTideOnly() {
        let result = score([Self.sample(at: 0, wind: 5), Self.sample(at: 7, wind: 5)])
        #expect(result.confidence == .tideOnly)
    }

    @Test("An old estimate says it is old, and stays below Go")
    func oldEstimate() {
        let result = score(
            [Self.sample(at: 0, wind: 5), Self.sample(at: 6, wind: 5)],
            now: Self.epoch.addingTimeInterval(4 * 3600)
        )
        #expect(result.confidence == .stale)
        #expect(result.verdict == .marginal)
    }

    // MARK: - The list

    private func rows(windows hours: [Double], samples: [ForecastSample]) async throws -> [TideWindow] {
        let spot = Spot(
            id: UUID(), name: "Alpha", latitude: 37.8199, longitude: -122.4783,
            status: .active, createdAt: Self.epoch, updatedAt: Self.epoch,
            sortIndex: 0, stationId: "9414290"
        )
        let viewModel = WindowsViewModel(
            spotRepository: MockSpotRepository(spots: [spot]),
            ruleRepository: MockRuleRepository(rules: [spot.id: RulePresets.lastOfTheEbb()]),
            windowRepository: MockWindowRepository(),
            derivation: FixedWindows(windows: hours.map { Self.window(at: $0, spotId: spot.id) }),
            forecast: MockForecastRepository(samples: samples),
            entitlement: MockEntitlementService(entitlement: .pro),
            stationIndex: MockStationIndex(), clock: FixedClock(at: Self.epoch)
        )
        await viewModel.load()
        return try #require(viewModel.state.value).map(\.window)
    }

    /// The last window's later sample lies outside the span of all windows.
    @Test("The first and the last window get their outer samples too")
    func outerSamplesAreRequested() async throws {
        let rows = try await rows(
            windows: [2, 8], samples: [0, 6, 12].map { Self.sample(at: $0, wind: 5) }
        )
        #expect(rows.count == 2)
        #expect(rows.allSatisfy { $0.confidence.rawValue == "estimated" })
    }

    @Test("Without a gust the row says wind, not gust")
    func sustainedWindIsNotCalledGust() async throws {
        let sustained = try await rows(windows: [2], samples: [Self.sample(at: 3, wind: 9)])
        #expect(sustained[0].rationale.contains("wind 9 kt from NW"), "got \(sustained[0].rationale)")
        #expect(sustained[0].rationale.contains("gust 9") == false)

        let gusty = try await rows(windows: [2], samples: [Self.sample(at: 3, wind: 9, gust: 14)])
        #expect(gusty[0].rationale.contains("gust 14 kt from NW"), "got \(gusty[0].rationale)")
    }

    /// §19.1: "falling tide, gust 9 knots from northwest" (G36).
    @Test("A row is spoken in words, with or without a gust")
    @MainActor
    func rowIsSpokenInWords() async throws {
        let sustained = try await rows(windows: [2], samples: [Self.sample(at: 3, wind: 9)])
        let gusty = try await rows(windows: [2], samples: [Self.sample(at: 3, wind: 9, gust: 14)])
        for (window, ending) in [(sustained[0], "wind 9 knots from northwest"), (gusty[0], "gust 14 knots from northwest")] {
            let row = WindowRow(ranked: RankedWindow(window: window, spotName: "Alpha"), isFirst: true)
            #expect(row.accessibilityValue(now: Self.epoch).hasSuffix(", \(ending)"), "got \(row.accessibilityValue(now: Self.epoch))")
        }
    }

    @Test("Every direction the app can write has a spoken name", arguments: zip(
        [0.0, 45, 90, 135, 180, 225, 270, 315],
        ["north", "northeast", "east", "southeast", "south", "southwest", "west", "northwest"]
    ))
    func everyDirection(degrees: Double, name: String) {
        #expect(SpokenWind.expand("gust 8 kt from \(WindowsViewModel.compass(degrees))") == "gust 8 knots from \(name)")
    }

    /// The tide-only sentence, a height and a spot of plain text have no wind in them.
    @Test("Text without wind is left alone", arguments: ["Tide only — no wind data", "Any direction", "1.2 m"])
    func otherTextIsUntouched(text: String) {
        #expect(SpokenWind.expand(text) == text)
    }
}

private struct FixedWindows: WindowDerivationServicing {
    let windows: [TideWindow]
    func deriveWindows(
        for spot: Spot, rule: WindowRule, horizonDays: Int
    ) async throws -> [TideWindow] { windows }
}
