//
//  TideWindowDerivationTests.swift
//  TideWindowTests
//
//  R-2.1.1 · UT-201 · E02-F01 AC3 (BOUNDARY).
//
//  Deterministic by construction: no clock, no network, no container. Every
//  input is a literal, so a failure here is always the algorithm and never the
//  environment.
//

import Foundation
import Testing
@testable import TideWindow

@Suite("Tide window derivation — R-2.1.1")
struct TideWindowDerivationTests {

    private let sut = TideWindowDerivation()
    private let spotId = UUID()
    private let coordinate = Coordinate(latitude: 37.8183, longitude: -122.5280)
    private let epoch = Date(timeIntervalSince1970: 1_786_000_000)

    private func extreme(_ minutesFromEpoch: Double, _ height: Double, _ kind: ExtremeKind) -> TideExtreme {
        TideExtreme(
            id: UUID(),
            timestamp: epoch.addingTimeInterval(minutesFromEpoch * 60),
            heightMeters: height,
            kind: kind,
            datum: "MLLW",
            fetchedAt: epoch
        )
    }

    private func rule(
        _ phase: StagePhase, min: Double = 0.0, max: Double = 1.0
    ) -> WindowRule {
        WindowRule(
            id: UUID(), name: "Test", presetKey: nil,
            stagePhase: phase, stageFractionMin: min, stageFractionMax: max,
            heightMinMeters: nil, heightMaxMeters: nil,
            gustComfortKnots: 12, gustCutoffKnots: 20,
            preferredBearingDegrees: nil, bearingArcDegrees: 45,
            cloudMaxPercent: 100, lightPreference: .any, isCustom: false
        )
    }

    private var wideHorizon: DateInterval {
        DateInterval(start: epoch.addingTimeInterval(-86_400), duration: 30 * 86_400)
    }

    /// A plain semidiurnal day: low, high, low, high at 6-hour spacing.
    private var oneDay: [TideExtreme] {
        [extreme(0, 0.2, .low), extreme(360, 1.8, .high),
         extreme(720, 0.3, .low), extreme(1080, 1.9, .high)]
    }

    // MARK: - Phase selection (step 2)

    /// A segment's phase is decided by where it ENDS: a pair ending on a high
    /// is rising. Getting this backwards would silently return every window at
    /// the opposite tide, which is the kind of bug that produces confidently
    /// wrong verdicts rather than an error.
    @Test("A segment ending on a high is rising; ending on a low is falling")
    func phaseComesFromTheSegmentEnd() {
        let rising = sut.derive(extremes: oneDay, rule: rule(.rising),
                                spotId: spotId, coordinate: coordinate, horizon: wideHorizon)
        let falling = sut.derive(extremes: oneDay, rule: rule(.falling),
                                 spotId: spotId, coordinate: coordinate, horizon: wideHorizon)

        // low→high at 0–360 and 720–1080.
        #expect(rising.count == 2)
        // high→low at 360–720.
        #expect(falling.count == 1)

        let firstRising = try? #require(rising.first)
        #expect(firstRising?.startAt == epoch)
    }

    @Test("Extremes are sorted before use, so caller order cannot change the result")
    func inputOrderIsIrrelevant() {
        let forward = sut.derive(extremes: oneDay, rule: rule(.falling),
                                 spotId: spotId, coordinate: coordinate, horizon: wideHorizon)
        let reversed = sut.derive(extremes: oneDay.reversed(), rule: rule(.falling),
                                  spotId: spotId, coordinate: coordinate, horizon: wideHorizon)

        #expect(forward.map(\.startAt) == reversed.map(\.startAt))
    }

    // MARK: - Fractional slice (step 4)

    /// "The last 40% of the ebb" has to become a real span, which is the whole
    /// point of the feature (§1.2: the user currently interpolates this in their
    /// head from a table of extremes).
    @Test("stageFraction slices the segment, not the day")
    func fractionSlicesTheSegment() throws {
        let lastForty = rule(.falling, min: 0.6, max: 1.0)
        let windows = sut.derive(extremes: oneDay, rule: lastForty,
                                 spotId: spotId, coordinate: coordinate, horizon: wideHorizon)

        let window = try #require(windows.first)
        // Falling segment runs 360→720 min, so the last 40% is 576→720.
        #expect(window.startAt == epoch.addingTimeInterval(576 * 60))
        #expect(window.endAt == epoch.addingTimeInterval(720 * 60))
    }

    // MARK: - AC3 BOUNDARY (step 5)

    /// AC3, both sides, to the second. `>=` is inclusive: exactly 30 minutes is
    /// emitted. An accidental `>` would silently drop a window the PRD says must
    /// exist, and no other test would notice.
    @Test("Exactly 30 minutes is emitted; one second less is not")
    func thirtyMinuteBoundaryIsInclusive() {
        // A falling segment lasting exactly 30 min, taken whole.
        let exact = [extreme(0, 1.8, .high), extreme(30, 0.2, .low)]
        let atLimit = sut.derive(extremes: exact, rule: rule(.falling),
                                 spotId: spotId, coordinate: coordinate, horizon: wideHorizon)
        #expect(atLimit.count == 1, "1800s is inclusive")
        #expect(atLimit.first?.duration == 1800)

        // 29 min 59 s.
        let short = [extreme(0, 1.8, .high), extreme(29.9833333, 0.2, .low)]
        let below = sut.derive(extremes: short, rule: rule(.falling),
                               spotId: spotId, coordinate: coordinate, horizon: wideHorizon)
        #expect(below.isEmpty, "below 1800s emits nothing — and raises no error")
    }

    // MARK: - Slack (step 3 exception)

    /// Slack is NOT a fraction of a segment — it is ±60 min around the extreme
    /// itself, and stageFraction does not apply. Treating it as a segment would
    /// produce windows at completely the wrong time.
    @Test("Slack spans 2 hours centred on the extreme, ignoring stageFraction")
    func slackIsCentredOnTheExtreme() throws {
        // A narrow fraction that would matter if slack used it.
        let narrow = rule(.highSlack, min: 0.9, max: 1.0)
        let windows = sut.derive(extremes: oneDay, rule: narrow,
                                 spotId: spotId, coordinate: coordinate, horizon: wideHorizon)

        #expect(windows.count == 2, "two highs in the day")
        let first = try #require(windows.first)
        #expect(first.startAt == epoch.addingTimeInterval((360 - 60) * 60))
        #expect(first.endAt == epoch.addingTimeInterval((360 + 60) * 60))
        #expect(first.duration == 7200)
    }

    @Test("lowSlack selects lows, not highs")
    func lowSlackSelectsLows() throws {
        let windows = sut.derive(extremes: oneDay, rule: rule(.lowSlack),
                                 spotId: spotId, coordinate: coordinate, horizon: wideHorizon)
        #expect(windows.count == 2)
        let first = try #require(windows.first)
        #expect(first.startAt == epoch.addingTimeInterval(-60 * 60))
    }

    // MARK: - Gaps (the exception)

    /// R-2.1.1: a pair more than 16 h apart is a HOLE in the CO-OPS response.
    /// Deriving a window across it would invent a tide that was never
    /// published — on an app whose claim is that these are the real numbers.
    @Test("A gap over 16 hours is skipped, not interpolated across")
    func gapsAreSkipped() {
        let withGap = [
            extreme(0, 1.8, .high),
            extreme(60 * 20, 0.2, .low),      // 20 h later — a hole
            extreme(60 * 26, 1.7, .high),
        ]
        let windows = sut.derive(extremes: withGap, rule: rule(.falling),
                                 spotId: spotId, coordinate: coordinate, horizon: wideHorizon)

        #expect(windows.isEmpty, "the only falling segment straddles the gap")
    }

    @Test("A 16-hour gap exactly is still usable")
    func sixteenHourGapIsInclusive() {
        let atLimit = [extreme(0, 1.8, .high), extreme(60 * 16, 0.2, .low)]
        let windows = sut.derive(extremes: atLimit, rule: rule(.falling),
                                 spotId: spotId, coordinate: coordinate, horizon: wideHorizon)
        #expect(windows.count == 1)
    }

    // MARK: - Horizon and post-conditions

    @Test("Windows outside the horizon are not emitted")
    func horizonIsRespected() {
        let narrow = DateInterval(start: epoch, duration: 60 * 60)
        let windows = sut.derive(extremes: oneDay, rule: rule(.rising),
                                 spotId: spotId, coordinate: coordinate, horizon: narrow)
        #expect(windows.isEmpty)
    }

    @Test("Every emitted window satisfies R-2.1.1's post-conditions")
    func postConditionsHold() {
        let windows = sut.derive(extremes: oneDay, rule: rule(.rising),
                                 spotId: spotId, coordinate: coordinate, horizon: wideHorizon)

        #expect(windows.isEmpty == false)
        for window in windows {
            #expect(window.duration >= TideWindow.minimumDuration)
            #expect(window.endAt > window.startAt)
            #expect(window.startAt >= wideHorizon.start)
            #expect(window.endAt <= wideHorizon.end)
            #expect(window.status == .derived, "scoring is R-2.2.1's job")
            #expect(window.spotId == spotId)
        }
    }

    @Test("Fewer than two extremes yields nothing rather than crashing")
    func insufficientDataIsEmpty() {
        #expect(sut.derive(extremes: [], rule: rule(.rising),
                           spotId: spotId, coordinate: coordinate, horizon: wideHorizon).isEmpty)
        #expect(sut.derive(extremes: [extreme(0, 1.0, .high)], rule: rule(.rising),
                           spotId: spotId, coordinate: coordinate, horizon: wideHorizon).isEmpty)
    }
}

@Suite("Tide interpolation — R-2.1.1 step 6")
struct TideInterpolationTests {

    private let epoch = Date(timeIntervalSince1970: 1_786_000_000)

    private func extreme(_ minutes: Double, _ height: Double, _ kind: ExtremeKind) -> TideExtreme {
        TideExtreme(id: UUID(), timestamp: epoch.addingTimeInterval(minutes * 60),
                    heightMeters: height, kind: kind, datum: "MLLW", fetchedAt: epoch)
    }

    private var oneDay: [TideExtreme] {
        [extreme(0, 0.2, .low), extreme(360, 1.8, .high),
         extreme(720, 0.3, .low), extreme(1080, 1.9, .high)]
    }

    @Test("Interpolating exactly at an extreme returns its published height")
    func exactHitsArePublishedValues() {
        let atHigh = TideInterpolation.height(at: epoch.addingTimeInterval(360 * 60),
                                              extremes: oneDay)
        #expect(atHigh == 1.8)
    }

    /// THE property that matters. A plain cubic spline overshoots between
    /// extremes; `midHeightMeters` is 50% of the score via R-2.2.1's tide factor
    /// and is compared against the user's height band, so an overshoot invents
    /// water the published extremes say is not there.
    @Test("The curve never exceeds its bracketing extremes")
    func interpolationIsMonotone() throws {
        let low = 0.2, high = 1.8
        // Sample the whole rising segment densely.
        for step in 0...60 {
            let t = epoch.addingTimeInterval(Double(step) * 6 * 60)
            let height = try #require(TideInterpolation.height(at: t, extremes: oneDay))

            #expect(height >= low - 0.0001, "undershoot at step \(step): \(height)")
            #expect(height <= high + 0.0001, "OVERSHOOT at step \(step): \(height)")
        }
    }

    @Test("The rising segment increases monotonically")
    func risingSegmentNeverReverses() throws {
        var previous = -Double.infinity
        for step in 0...60 {
            let t = epoch.addingTimeInterval(Double(step) * 6 * 60)
            let height = try #require(TideInterpolation.height(at: t, extremes: oneDay))
            #expect(height >= previous - 0.0001, "reversal at step \(step)")
            previous = height
        }
    }

    @Test("Midway up a segment sits between the two extremes, not at either")
    func midpointIsBetween() throws {
        let mid = try #require(
            TideInterpolation.height(at: epoch.addingTimeInterval(180 * 60), extremes: oneDay)
        )
        #expect(mid > 0.2 && mid < 1.8)
    }

    /// Returning nil rather than a guess is the point: R-2.1.1 forbids
    /// interpolating across a gap, and a plausible number is worse than none.
    @Test("A time inside a gap returns nil, not a guess")
    func gapReturnsNil() {
        let withGap = [extreme(0, 1.8, .high), extreme(60 * 20, 0.2, .low)]
        let inside = TideInterpolation.height(at: epoch.addingTimeInterval(60 * 10 * 60),
                                              extremes: withGap)
        #expect(inside == nil)
    }

    @Test("A time outside the data is not extrapolated")
    func outsideRangeReturnsNil() {
        #expect(TideInterpolation.height(at: epoch.addingTimeInterval(-3600),
                                         extremes: oneDay) == nil)
        #expect(TideInterpolation.height(at: epoch.addingTimeInterval(9999 * 60),
                                         extremes: oneDay) == nil)
    }

    @Test("Two extremes are enough — the tangent degrades to one-sided")
    func twoExtremesSuffice() throws {
        let pair = [extreme(0, 0.2, .low), extreme(360, 1.8, .high)]
        let mid = try #require(
            TideInterpolation.height(at: epoch.addingTimeInterval(180 * 60), extremes: pair)
        )
        #expect(mid > 0.2 && mid < 1.8)
    }
}
