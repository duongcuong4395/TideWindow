//
//  ScoringUseCase.swift
//  TideWindow
//
//  R-2.2.1 Window Scoring Formula · R-2.2.2 Verdict Banding · R-2.2.3 Partial
//  Scoring · UT-202/203/204.
//
//  THE product. Everything else in this app fetches, stores or draws; this
//  decides. §8 requires it at 100% branch coverage, and R-2.2.1's post-condition
//  requires that identical inputs ALWAYS produce an identical score with no
//  clock read inside the formula — so the clock is a parameter and there is not
//  a single `Date()` below.
//

import Foundation

/// The decomposed result. Every factor is retained because §5.6 promises the
/// user that "no score is ever shown without that breakdown one tap away" —
/// a score the app cannot explain is exactly the opaque rating the product
/// positions against.
struct ScoredResult: Equatable, Sendable {
    let score: Int
    let verdict: Verdict
    let confidence: WindowConfidence
    let tideFactor: Double
    let windFactor: Double
    let conditionFactor: Double
}

protocol ScoringUseCase: Sendable {
    func score(
        window: TideWindow,
        rule: WindowRule,
        samples: [ForecastSample],
        coordinate: Coordinate,
        now: Date
    ) -> ScoredResult
}

struct ScoringUseCaseImpl: ScoringUseCase {

    // R-2.2.1 weights. They sum to 1.0 and are NOT renormalised when a factor
    // is missing — see R-2.2.3 below for why that matters.
    static let tideWeight = 0.50
    static let windWeight = 0.30
    static let conditionWeight = 0.20

    /// 0.5 ft in metres. R-2.2.1 fixes the tide falloff at this distance.
    static let tideFalloffMeters = 0.1524

    static let metresPerSecondToKnots = 1.943844

    // R-2.2.2 bands.
    static let goThreshold = 70
    static let marginalThreshold = 40

    /// A perfect score for a window that falls between two forecast times.
    /// Below `.go` by SCORE, not only by verdict: the list ranks by score, and
    /// an estimate must not sit above a Go the forecast covers. Scaled rather
    /// than capped, or every estimate would tie.
    static let estimateCeiling = Double(goThreshold - 1)

    /// R-2.2.2. Below this the verdict is capped at `.marginal`: the gust is
    /// more than halfway from the comfort limit to the cutoff. Wind is only 30
    /// of 100 points, so without the cap a perfect tide stays above 70 right up
    /// to the cutoff and the verdict jumps from `.go` straight to `.skip`.
    static let goSpeedFactor = 0.5

    func score(
        window: TideWindow,
        rule: WindowRule,
        samples: [ForecastSample],
        coordinate: Coordinate,
        now: Date
    ) -> ScoredResult {
        let tide = tideFactor(midHeight: window.midHeightMeters, rule: rule)
        let outsideDawn = rule.lightPreference == .dawn
            && isLit(window: window, rule: rule, coordinate: coordinate) == false

        let (overlapping, isEstimated) = window.forecast(from: samples)

        // R-2.2.3. No overlapping samples means tide-only — and the weights are
        // deliberately NOT renormalised. Renormalising would let a tide-only
        // window outrank a fully-scored one, which is the precise failure this
        // rule exists to prevent: the app would recommend the window it knows
        // LEAST about.
        guard overlapping.isEmpty == false else {
            let partial = Int((100 * Self.tideWeight * tide).rounded())
            return ScoredResult(
                score: partial,
                // Capped at .marginal because a tide-only score can never reach
                // 50, and the .go band starts at 70.
                verdict: outsideDawn
                    ? .skip : verdict(for: partial, speedFactor: 1, confidence: .tideOnly),
                confidence: .tideOnly,
                tideFactor: tide, windFactor: 0, conditionFactor: 0
            )
        }

        let speed = speedFactor(samples: overlapping, rule: rule)
        let direction = directionFactor(samples: overlapping, rule: rule)
        let wind = speed * direction
        let condition = conditionFactor(
            window: window, samples: overlapping, rule: rule, coordinate: coordinate
        )

        let weighted = Self.tideWeight * tide
            + Self.windWeight * wind
            + Self.conditionWeight * condition
        let raw = Int(((isEstimated ? Self.estimateCeiling : 100) * weighted).rounded())
        let clamped = min(100, max(0, raw))

        // R-2.5.2 staleness is decided by the freshest sample's age.
        var confidence = self.confidence(of: overlapping, now: now)
        if isEstimated, confidence == .full { confidence = .estimated }

        return ScoredResult(
            score: clamped,
            verdict: outsideDawn
                ? .skip : verdict(for: clamped, speedFactor: speed, confidence: confidence),
            confidence: confidence,
            tideFactor: tide, windFactor: wind, conditionFactor: condition
        )
    }

    // MARK: - T

    /// R-2.2.1. An unconstrained band scores 1.0 — the user did not ask about
    /// height, so height cannot count against the window.
    func tideFactor(midHeight: Double, rule: WindowRule) -> Double {
        guard rule.heightMinMeters != nil || rule.heightMaxMeters != nil else { return 1.0 }

        let low = rule.heightMinMeters ?? -.greatestFiniteMagnitude
        let high = rule.heightMaxMeters ?? .greatestFiniteMagnitude
        if midHeight >= low && midHeight <= high { return 1.0 }

        let distance = midHeight < low ? low - midHeight : midHeight - high
        return max(0, 1 - (distance / Self.tideFalloffMeters))
    }

    // MARK: - W

    /// R-2.2.1. Gust falls back to sustained speed where MET Norway omits it —
    /// never to a "typical" value, which would invent wind the forecast does
    /// not claim.
    func speedFactor(samples: [ForecastSample], rule: WindowRule) -> Double {
        let gusts = samples.map { ($0.windGustMps ?? $0.windSpeedMps) * Self.metresPerSecondToKnots }
        guard let maxGust = gusts.max() else { return 0 }

        if maxGust <= rule.gustComfortKnots { return 1.0 }
        if maxGust >= rule.gustCutoffKnots { return 0.0 }

        let span = rule.gustCutoffKnots - rule.gustComfortKnots
        guard span > 0 else { return 0 }
        return (rule.gustCutoffKnots - maxGust) / span
    }

    /// R-2.2.1. Bearings are circular, so the mean is a vector mean — averaging
    /// 350° and 10° arithmetically gives 180°, the exact opposite direction.
    func directionFactor(samples: [ForecastSample], rule: WindowRule) -> Double {
        guard let preferred = rule.preferredBearingDegrees else { return 1.0 }
        guard samples.isEmpty == false else { return 0 }

        var x = 0.0, y = 0.0
        for sample in samples {
            let radians = sample.windFromDegrees * .pi / 180
            x += cos(radians)
            y += sin(radians)
        }
        let meanBearing = atan2(y, x) * 180 / .pi
        let difference = circularDifference(meanBearing, preferred)

        if difference <= rule.bearingArcDegrees / 2 { return 1.0 }
        if difference <= rule.bearingArcDegrees / 2 + 45 { return 0.5 }
        return 0.0
    }

    /// Shortest angle between two bearings, 0...180.
    func circularDifference(_ a: Double, _ b: Double) -> Double {
        let raw = abs(a - b).truncatingRemainder(dividingBy: 360)
        return raw > 180 ? 360 - raw : raw
    }

    // MARK: - C

    func conditionFactor(
        window: TideWindow, samples: [ForecastSample],
        rule: WindowRule, coordinate: Coordinate
    ) -> Double {
        let meanCloud = samples.map(\.cloudAreaFractionPercent)
            .reduce(0, +) / Double(samples.count)
        let cloudOK = meanCloud <= rule.cloudMaxPercent

        let lightOK = isLit(window: window, rule: rule, coordinate: coordinate)

        if cloudOK && lightOK { return 1.0 }
        if cloudOK || lightOK { return 0.5 }
        return 0.0
    }

    /// At least half the window falls in the light the rule asks for.
    private func isLit(window: TideWindow, rule: WindowRule, coordinate: Coordinate) -> Bool {
        let interval = DateInterval(start: window.startAt, end: window.endAt)
        let latitude = coordinate.latitude, longitude = coordinate.longitude

        switch rule.lightPreference {
        case .any:
            return true
        case .day, .night:
            let daylight = SolarPosition.daylightFraction(
                of: interval, latitude: latitude, longitude: longitude
            )
            return (rule.lightPreference == .day ? daylight : 1 - daylight) >= 0.5
        case .dawn:
            let dawn = SolarPosition.dawnOverlap(
                of: interval, latitude: latitude, longitude: longitude
            )
            return (dawn?.duration ?? 0) >= interval.duration / 2
        }
    }

    // MARK: - Verdict

    /// R-2.2.2. The gust cutoff is a HARD override: a window the user
    /// physically cannot stand in is not a marginal window, whatever the tide
    /// did. R-2.5.2 additionally caps stale and tide-only data at `.marginal`,
    /// so a `.go` is never shown from data the app does not trust.
    func verdict(for score: Int, speedFactor: Double, confidence: WindowConfidence) -> Verdict {
        if speedFactor == 0 { return .skip }

        let banded: Verdict
        // The tolerance keeps a gust exactly at the halfway point a `.go`:
        // converting m/s to knots can leave 0.5 a hair short.
        if score >= Self.goThreshold {
            banded = speedFactor < Self.goSpeedFactor - 1e-9 ? .marginal : .go
        }
        else if score >= Self.marginalThreshold { banded = .marginal }
        else { banded = .skip }

        switch confidence {
        case .full:
            return banded
        case .stale:
            // R-2.5.2 re-caps at TWELVE hours, not three. Between 3 h and 12 h
            // the data is marked stale and the verdict stands.
            return banded
        case .tideOnly, .estimated, .veryStale:
            return banded == .go ? .marginal : banded
        }
    }

    /// R-2.5.2's two thresholds, which are NOT the same event.
    ///
    /// "If `now − fetchedAt > 3 h`, set `confidence = .stale` and render the
    /// banner. If `> 12 h`, ADDITIONALLY re-cap verdict at `.marginal`."
    ///
    /// The first implementation had a single `.stale` case and re-capped on it,
    /// so a genuinely `.go` window was reported `.marginal` from three hours —
    /// nine hours early.
    static let staleAfter: TimeInterval = 3 * 3600
    static let veryStaleAfter: TimeInterval = 12 * 3600

    func confidence(of samples: [ForecastSample], now: Date) -> WindowConfidence {
        guard let freshest = samples.map(\.fetchedAt).max() else { return .tideOnly }
        let age = now.timeIntervalSince(freshest)
        if age > Self.veryStaleAfter { return .veryStale }
        if age > Self.staleAfter { return .stale }
        return .full
    }
}
