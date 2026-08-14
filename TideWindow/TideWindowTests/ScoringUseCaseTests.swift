//
//  ScoringUseCaseTests.swift
//  TideWindowTests
//
//  R-2.2.1 · R-2.2.2 · R-2.2.3 · UT-202/203/204 · E02-F02 AC3 (BOUNDARY).
//
//  §8 requires this engine at 100% branch coverage. Every input below is a
//  literal and the clock is injected, so R-2.2.1's post-condition — identical
//  inputs always produce an identical score — is testable rather than asserted.
//

import Foundation
import Testing
@testable import TideWindow

@Suite("Scoring engine — R-2.2.x")
struct ScoringUseCaseTests {

    private let sut = ScoringUseCaseImpl()
    private let epoch = Date(timeIntervalSince1970: 1_786_000_000)
    /// Point Bonita, so the light factor runs against a real US coastline.
    private let coordinate = Coordinate(latitude: 37.8183, longitude: -122.5280)

    private func window(midHeight: Double = 1.0) -> TideWindow {
        TideWindow(
            id: UUID(), spotId: UUID(),
            startAt: epoch, endAt: epoch.addingTimeInterval(2 * 3600),
            midHeightMeters: midHeight, score: 0, verdict: .skip,
            confidence: .tideOnly, status: .derived,
            tideFactor: 0, windFactor: 0, conditionFactor: 0,
            rationale: "", scoredAt: .distantPast
        )
    }

    private func rule(
        heightMin: Double? = nil, heightMax: Double? = nil,
        comfort: Double = 12, cutoff: Double = 20,
        bearing: Double? = nil, arc: Double = 45,
        cloudMax: Double = 100, light: LightPreference = .any
    ) -> WindowRule {
        WindowRule(
            id: UUID(), name: "R", presetKey: nil,
            stagePhase: .falling, stageFractionMin: 0, stageFractionMax: 1,
            heightMinMeters: heightMin, heightMaxMeters: heightMax,
            gustComfortKnots: comfort, gustCutoffKnots: cutoff,
            preferredBearingDegrees: bearing, bearingArcDegrees: arc,
            cloudMaxPercent: cloudMax, lightPreference: light, isCustom: false
        )
    }

    private func sample(
        minutes: Double = 30, gustKnots: Double? = nil, speedKnots: Double = 5,
        bearing: Double = 315, cloud: Double = 0, fetchedMinutesAgo: Double = 0
    ) -> ForecastSample {
        ForecastSample(
            id: UUID(),
            validAt: epoch.addingTimeInterval(minutes * 60),
            windSpeedMps: speedKnots / ScoringUseCaseImpl.metresPerSecondToKnots,
            windGustMps: gustKnots.map { $0 / ScoringUseCaseImpl.metresPerSecondToKnots },
            windFromDegrees: bearing,
            cloudAreaFractionPercent: cloud,
            airTemperatureCelsius: 14,
            expiresAt: epoch.addingTimeInterval(1800),
            fetchedAt: epoch.addingTimeInterval(-fetchedMinutesAgo * 60)
        )
    }

    // MARK: - Determinism (R-2.2.1 post-condition)

    /// "The same inputs always produce the same score (pure function, no clock
    /// read inside the formula — the clock is an injected parameter)."
    @Test("Identical inputs always produce an identical result")
    func scoringIsDeterministic() {
        let w = window(), r = rule(), s = [sample()]
        let first = sut.score(window: w, rule: r, samples: s, coordinate: coordinate, now: epoch)
        let second = sut.score(window: w, rule: r, samples: s, coordinate: coordinate, now: epoch)
        #expect(first == second)
    }

    // MARK: - T (tide factor)

    @Test("An unconstrained height band scores 1.0 — height cannot count against you")
    func unconstrainedTideIsPerfect() {
        #expect(sut.tideFactor(midHeight: 99, rule: rule()) == 1.0)
    }

    @Test("Inside the band scores 1.0; outside falls off linearly over 0.5 ft")
    func tideFalloff() {
        let r = rule(heightMin: 0.5, heightMax: 1.5)

        #expect(sut.tideFactor(midHeight: 1.0, rule: r) == 1.0, "inside")
        #expect(sut.tideFactor(midHeight: 1.5, rule: r) == 1.0, "the edge is inside")

        // Half the falloff distance out → half the factor.
        let half = ScoringUseCaseImpl.tideFalloffMeters / 2
        #expect(abs(sut.tideFactor(midHeight: 1.5 + half, rule: r) - 0.5) < 0.0001)

        // Beyond the falloff distance → zero, never negative.
        #expect(sut.tideFactor(midHeight: 5.0, rule: r) == 0)
        #expect(sut.tideFactor(midHeight: -5.0, rule: r) == 0)
    }

    // MARK: - AC3 BOUNDARY: the gust cutoff

    /// "Given gustComfort 12 and gustCutoff 20 and a window whose max gust is
    /// exactly 20.0 kt, then speedFactor == 0, windFactor == 0 and
    /// verdict == .skip by the hard cutoff REGARDLESS of a perfect tide factor."
    @Test("Gust exactly at the cutoff forces skip, whatever the tide did")
    func gustAtCutoffForcesSkip() {
        let result = sut.score(
            window: window(),                       // unconstrained tide → T = 1.0
            rule: rule(comfort: 12, cutoff: 20),
            samples: [sample(gustKnots: 20.0)],
            coordinate: coordinate, now: epoch
        )

        #expect(result.windFactor == 0)
        #expect(result.verdict == .skip, "hard override, not a band lookup")
        #expect(result.tideFactor == 1.0, "the tide was perfect and it did not matter")
    }

    /// "And given max gust 19.9 kt, then speedFactor > 0 and the verdict follows
    /// the score band." One tenth of a knot either side of the cutoff.
    @Test("Gust just below the cutoff scores normally")
    func gustJustBelowCutoff() {
        let result = sut.score(
            window: window(), rule: rule(comfort: 12, cutoff: 20),
            samples: [sample(gustKnots: 19.9)],
            coordinate: coordinate, now: epoch
        )

        #expect(result.windFactor > 0)
        #expect(result.verdict != .skip || result.score < 40)
    }

    @Test("At or below comfort the speed factor is a full 1.0")
    func gustAtComfortIsPerfect() {
        #expect(sut.speedFactor(samples: [sample(gustKnots: 12)], rule: rule()) == 1.0)
        #expect(sut.speedFactor(samples: [sample(gustKnots: 5)], rule: rule()) == 1.0)
    }

    @Test("Between comfort and cutoff the speed factor interpolates linearly")
    func speedFactorInterpolates() {
        // Midway between 12 and 20 is 16 → 0.5.
        let mid = sut.speedFactor(samples: [sample(gustKnots: 16)], rule: rule())
        #expect(abs(mid - 0.5) < 0.0001)
    }

    /// MET Norway omits gust at some steps. R-2.2.1 falls back to sustained
    /// speed — never to a "typical" value, which would invent wind the forecast
    /// does not claim.
    @Test("A missing gust falls back to sustained speed, not to a default")
    func missingGustFallsBackToSpeed() {
        let noGust = sut.speedFactor(
            samples: [sample(gustKnots: nil, speedKnots: 16)], rule: rule()
        )
        #expect(abs(noGust - 0.5) < 0.0001, "16 kt sustained is treated as the gust")
    }

    @Test("The strongest gust in the window decides, not the average")
    func strongestGustWins() {
        let samples = [sample(minutes: 10, gustKnots: 5), sample(minutes: 50, gustKnots: 25)]
        #expect(sut.speedFactor(samples: samples, rule: rule()) == 0, "25 kt is over cutoff")
    }

    // MARK: - Direction

    @Test("No preferred bearing means direction cannot count against you")
    func noBearingIsPerfect() {
        #expect(sut.directionFactor(samples: [sample(bearing: 180)], rule: rule()) == 1.0)
    }

    @Test("Inside the arc scores 1.0, just outside 0.5, far outside 0.0")
    func directionBands() {
        let r = rule(bearing: 315, arc: 45)   // half-arc 22.5°

        #expect(sut.directionFactor(samples: [sample(bearing: 315)], rule: r) == 1.0)
        #expect(sut.directionFactor(samples: [sample(bearing: 335)], rule: r) == 1.0)
        // Beyond 22.5° but within 67.5°.
        #expect(sut.directionFactor(samples: [sample(bearing: 355)], rule: r) == 0.5)
        // Opposite.
        #expect(sut.directionFactor(samples: [sample(bearing: 135)], rule: r) == 0.0)
    }

    /// Bearings are circular. Averaging 350° and 10° arithmetically gives 180° —
    /// the exact OPPOSITE direction — which would score a perfect northerly as
    /// a southerly and invert the verdict.
    @Test("The mean bearing is circular, not arithmetic")
    func circularMeanWrapsCorrectly() {
        let straddling = [sample(minutes: 10, bearing: 350), sample(minutes: 50, bearing: 10)]
        let r = rule(bearing: 0, arc: 45)

        #expect(sut.directionFactor(samples: straddling, rule: r) == 1.0,
                "mean of 350 and 10 is 0, not 180")
    }

    @Test("Circular difference is the shortest angle, never over 180")
    func circularDifferenceIsShortest() {
        #expect(sut.circularDifference(350, 10) == 20)
        #expect(sut.circularDifference(10, 350) == 20)
        #expect(sut.circularDifference(0, 180) == 180)
    }

    // MARK: - AC3 BOUNDARY: the score bands

    /// "Given a score of exactly 70, verdict == .go (>= is inclusive); and given
    /// exactly 40, .marginal."
    @Test("Band edges are inclusive at 70 and 40")
    func bandEdgesAreInclusive() {
        #expect(sut.verdict(for: 70, speedFactor: 1, confidence: .full) == .go)
        #expect(sut.verdict(for: 69, speedFactor: 1, confidence: .full) == .marginal)
        #expect(sut.verdict(for: 40, speedFactor: 1, confidence: .full) == .marginal)
        #expect(sut.verdict(for: 39, speedFactor: 1, confidence: .full) == .skip)
    }

    // MARK: - R-2.2.3 partial scoring

    /// The rule that stops the app recommending the window it knows LEAST about.
    /// The weights are NOT renormalised, so a tide-only score cannot exceed 50
    /// and therefore can never reach the .go band at 70.
    @Test("No overlapping forecast scores tide-only and can never reach GO")
    func partialScoringCannotReachGo() {
        let result = sut.score(
            window: window(), rule: rule(),
            samples: [],                        // nothing overlaps
            coordinate: coordinate, now: epoch
        )

        #expect(result.confidence == .tideOnly)
        #expect(result.score <= 50, "un-renormalised: 50% weight is the ceiling")
        #expect(result.windFactor == 0)
        #expect(result.conditionFactor == 0)
        #expect(result.verdict != .go)
    }

    @Test("A perfect tide with no forecast scores exactly 50, not 100")
    func perfectTideOnlyIsFifty() {
        let result = sut.score(
            window: window(), rule: rule(), samples: [],
            coordinate: coordinate, now: epoch
        )
        #expect(result.score == 50)
    }

    /// Samples outside the window must not count — a forecast for six hours
    /// later says nothing about this window.
    @Test("Samples outside the window are ignored")
    func nonOverlappingSamplesIgnored() {
        let outside = [sample(minutes: 600, gustKnots: 40)]
        let result = sut.score(
            window: window(), rule: rule(), samples: outside,
            coordinate: coordinate, now: epoch
        )
        #expect(result.confidence == .tideOnly, "nothing overlapped")
    }

    // MARK: - R-2.5.2 staleness

    /// CORRECTED 2026-08-14 (TASK_5.3). This test previously asserted that a
    /// 3h20m-old forecast capped the verdict, and it PASSED — because the
    /// implementation did that too. Both were wrong.
    ///
    /// R-2.5.2: "If `now − fetchedAt > 3 h`, set `confidence = .stale` and
    /// render the staleness banner. If `now − fetchedAt > 12 h`, ADDITIONALLY
    /// re-cap verdict at `.marginal`." The re-cap belongs to the TWELVE-hour
    /// threshold. Capping from three cost nine hours of under-reporting: a
    /// genuinely `.go` window shown as `.marginal` on a product whose whole
    /// claim is that the verdict can be trusted.
    ///
    /// A test that agrees with the code is not evidence the code is right.
    @Test("Between 3 and 12 hours the data is stale but the verdict stands")
    func staleDataIsMarkedButNotCapped() {
        let stale = [sample(gustKnots: 2, fetchedMinutesAgo: 200)]   // 3h20m
        let result = sut.score(
            window: window(), rule: rule(), samples: stale,
            coordinate: coordinate, now: epoch
        )

        #expect(result.confidence == .stale, "the banner shows from 3 h")
        #expect(result.verdict == .go, "R-2.5.2 re-caps at 12 h, not 3 h")
    }

    @Test("Past 12 hours the verdict re-caps at marginal")
    func veryStaleDataCapsVerdict() {
        let veryStale = [sample(gustKnots: 2, fetchedMinutesAgo: 13 * 60)]
        let result = sut.score(
            window: window(), rule: rule(), samples: veryStale,
            coordinate: coordinate, now: epoch
        )

        #expect(result.confidence == .veryStale)
        #expect(result.verdict != .go, "a GO is never shown from 12-hour-old data")
    }

    @Test("Fresh forecast keeps full confidence")
    func freshDataIsFull() {
        let fresh = [sample(gustKnots: 2, fetchedMinutesAgo: 10)]
        let result = sut.score(
            window: window(), rule: rule(), samples: fresh,
            coordinate: coordinate, now: epoch
        )
        #expect(result.confidence == .full)
    }

    // MARK: - Clamping

    @Test("The score is always within 0...100")
    func scoreIsClamped() {
        let perfect = sut.score(
            window: window(), rule: rule(),
            samples: [sample(gustKnots: 1, cloud: 0)],
            coordinate: coordinate, now: epoch
        )
        #expect(perfect.score >= 0 && perfect.score <= 100)

        let awful = sut.score(
            window: window(midHeight: 99), rule: rule(heightMin: 0, heightMax: 1),
            samples: [sample(gustKnots: 50, cloud: 100)],
            coordinate: coordinate, now: epoch
        )
        #expect(awful.score >= 0 && awful.score <= 100)
    }

    // MARK: - Condition factor

    @Test("Cloud over the ceiling with any-light halves the condition factor")
    func cloudAffectsCondition() {
        let r = rule(cloudMax: 40, light: .any)
        let cloudy = sut.conditionFactor(
            window: window(), samples: [sample(cloud: 90)], rule: r, coordinate: coordinate
        )
        #expect(cloudy == 0.5, "light OK, cloud not")

        let clear = sut.conditionFactor(
            window: window(), samples: [sample(cloud: 10)], rule: r, coordinate: coordinate
        )
        #expect(clear == 1.0)
    }

    // MARK: - Branches §4 requires at 100% and coverage said were never run
    //
    // Added 2026-08-11 after FW-3's denominator was corrected: with the whole
    // app target as the denominator, a 93.79% scoring engine was invisible
    // inside a 40% overall figure. These are the four uncovered branches.

    /// The `?? -.greatestFiniteMagnitude` autoclosure — a ceiling with no floor.
    /// A user who says "under 0.6 m" has not said anything about how LOW is too
    /// low, so nothing below the ceiling may be penalised.
    @Test("A max-only height band is unbounded below")
    func heightBandWithOnlyAMaximum() {
        let r = rule(heightMax: 0.6)
        #expect(sut.tideFactor(midHeight: 0.6, rule: r) == 1.0)
        #expect(sut.tideFactor(midHeight: -3.0, rule: r) == 1.0, "no floor was stated")

        // And it still falls off ABOVE the ceiling, at the R-2.2.1 rate.
        let halfFalloff = 0.6 + ScoringUseCaseImpl.tideFalloffMeters / 2
        #expect(abs(sut.tideFactor(midHeight: halfFalloff, rule: r) - 0.5) < 0.0001)
    }

    /// The mirrored `?? .greatestFiniteMagnitude` autoclosure — a floor with no
    /// ceiling.
    @Test("A min-only height band is unbounded above")
    func heightBandWithOnlyAMinimum() {
        let r = rule(heightMin: 1.2)
        #expect(sut.tideFactor(midHeight: 1.2, rule: r) == 1.0)
        #expect(sut.tideFactor(midHeight: 9.0, rule: r) == 1.0, "no ceiling was stated")

        let belowFloor = 1.2 - ScoringUseCaseImpl.tideFalloffMeters
        #expect(sut.tideFactor(midHeight: belowFloor, rule: r) == 0.0)
    }

    /// The `.night` arm of the light preference. It is the inverse of `.day`,
    /// and the inversion is the part worth pinning: getting `1 - daylight`
    /// backwards would recommend every night window at noon.
    @Test("A night rule inverts the daylight test")
    func nightPreferenceInvertsDaylight() {
        // ~13:00 PDT — solidly daylight at this coordinate.
        let noonWindow = TideWindow(
            id: UUID(), spotId: UUID(),
            startAt: Date(timeIntervalSince1970: 1_781_035_200),
            endAt: Date(timeIntervalSince1970: 1_781_038_800),
            midHeightMeters: 1.0, score: 0, verdict: .skip,
            confidence: .tideOnly, status: .derived,
            tideFactor: 0, windFactor: 0, conditionFactor: 0,
            rationale: "", scoredAt: .distantPast
        )
        let clearSample = ForecastSample(
            id: UUID(), validAt: noonWindow.startAt.addingTimeInterval(1800),
            windSpeedMps: 2, windGustMps: 3, windFromDegrees: 315,
            cloudAreaFractionPercent: 5, airTemperatureCelsius: 16,
            expiresAt: epoch, fetchedAt: epoch
        )

        let byDay = sut.conditionFactor(
            window: noonWindow, samples: [clearSample],
            rule: rule(cloudMax: 40, light: .day), coordinate: coordinate
        )
        let byNight = sut.conditionFactor(
            window: noonWindow, samples: [clearSample],
            rule: rule(cloudMax: 40, light: .night), coordinate: coordinate
        )

        #expect(byDay == 1.0, "clear sky, full daylight, day rule")
        #expect(byNight == 0.5, "same window fails the night test — cloud OK, light not")
    }

    /// The `return 0.0` arm: BOTH sub-conditions fail. Distinct from the 0.5
    /// arm, and the difference is 20% of the score.
    @Test("Cloud and light both failing zeroes the condition factor")
    func bothConditionsFailingIsZero() {
        let noonWindow = TideWindow(
            id: UUID(), spotId: UUID(),
            startAt: Date(timeIntervalSince1970: 1_781_035_200),
            endAt: Date(timeIntervalSince1970: 1_781_038_800),
            midHeightMeters: 1.0, score: 0, verdict: .skip,
            confidence: .tideOnly, status: .derived,
            tideFactor: 0, windFactor: 0, conditionFactor: 0,
            rationale: "", scoredAt: .distantPast
        )
        let overcast = ForecastSample(
            id: UUID(), validAt: noonWindow.startAt.addingTimeInterval(1800),
            windSpeedMps: 2, windGustMps: 3, windFromDegrees: 315,
            cloudAreaFractionPercent: 95, airTemperatureCelsius: 16,
            expiresAt: epoch, fetchedAt: epoch
        )

        let factor = sut.conditionFactor(
            window: noonWindow, samples: [overcast],
            rule: rule(cloudMax: 40, light: .night), coordinate: coordinate
        )
        #expect(factor == 0.0, "overcast AND daylight under a night rule")
    }
}

@Suite("Solar position — civil twilight")
struct SolarPositionTests {

    /// Point Bonita, CA.
    private let latitude = 37.8183
    private let longitude = -122.5280

    @Test("Midsummer daylight at 38°N is roughly 15 hours civil-to-civil")
    func summerDaylightIsPlausible() throws {
        // 21 June 2026, midday UTC.
        let midsummer = Date(timeIntervalSince1970: 1_781_006_400)
        let daylight = try #require(
            SolarPosition.civilDaylight(on: midsummer, latitude: latitude, longitude: longitude)
        )
        let hours = daylight.duration / 3600
        #expect(hours > 14 && hours < 16.5, "got \(hours) h")
    }

    @Test("Midwinter daylight is materially shorter than midsummer")
    func winterIsShorterThanSummer() throws {
        let midsummer = Date(timeIntervalSince1970: 1_781_006_400)
        let midwinter = Date(timeIntervalSince1970: 1_766_620_800)   // 25 Dec 2025

        let summer = try #require(
            SolarPosition.civilDaylight(on: midsummer, latitude: latitude, longitude: longitude)
        )
        let winter = try #require(
            SolarPosition.civilDaylight(on: midwinter, latitude: latitude, longitude: longitude)
        )
        #expect(winter.duration < summer.duration - 3600)
    }

    /// R-2.2.1 uses a 0.5 fraction threshold, not a midpoint test — which
    /// matters for a 2-hour slack window straddling dawn, the "Dawn glass-off"
    /// preset's exact case.
    /// R-2.2.1 uses a 0.5 fraction threshold rather than a midpoint test, which
    /// is what makes a 2-hour slack window straddling dawn score correctly —
    /// the "Dawn glass-off" preset's exact case.
    ///
    /// Note the timestamps are UTC and Point Bonita is at −122.5°, so UTC noon
    /// is roughly 05:00 local — near civil dawn, not midday. An earlier version
    /// of this test called UTC noon "solar noon" and expected full daylight; it
    /// got 0.72, which was the CODE being right and the test being wrong. Solar
    /// noon here is ~20:00 UTC.
    @Test("Daylight fraction is bounded, and full at local solar noon")
    func daylightFractionIsBounded() {
        let solarNoonUTC = Date(timeIntervalSince1970: 1_781_035_200)   // ~13:00 PDT
        let midday = DateInterval(start: solarNoonUTC, duration: 3600)
        let fraction = SolarPosition.daylightFraction(
            of: midday, latitude: latitude, longitude: longitude
        )
        #expect(fraction >= 0 && fraction <= 1)
        #expect(fraction == 1.0, "an hour around local solar noon is entirely daylight")
    }

    /// The dawn-straddling case the 0.5 threshold exists for: a window that is
    /// partly before civil dawn must score a FRACTION, not a boolean.
    @Test("A window straddling civil dawn scores a partial fraction")
    func dawnStraddleIsPartial() {
        // UTC noon at this longitude is close to civil dawn.
        let nearDawn = Date(timeIntervalSince1970: 1_781_006_400)
        let straddling = DateInterval(start: nearDawn, duration: 3600)
        let fraction = SolarPosition.daylightFraction(
            of: straddling, latitude: latitude, longitude: longitude
        )
        #expect(fraction > 0 && fraction < 1, "partly dark, partly light — got \(fraction)")
    }
}
