//
//  TideInterpolation.swift
//  TideWindow
//
//  R-2.1.1 step 6: "monotone cubic interpolation of height at the window
//  midpoint using the four nearest extremes."
//
//  WHY MONOTONE, specifically. A plain cubic spline through tide extremes
//  OVERSHOOTS: between a low of 0.2 m and a high of 1.8 m it will happily
//  produce 1.9 m, or dip below 0.2 m on the way up. That is not a cosmetic
//  wobble — `midHeightMeters` feeds the tide factor T in R-2.2.1, which is 50%
//  of the score, and it is compared against the user's height band. An
//  overshoot invents water that the published extremes say is not there, on an
//  app whose entire claim is "these are the real NOAA numbers" (AP-05).
//
//  Fritsch–Carlson filtering guarantees the interpolant is monotone on every
//  interval where the data is, so the curve can never exceed the bracketing
//  extremes. That is the property this app needs; smoothness is secondary.
//

import Foundation

enum TideInterpolation {

    /// Height at `time`, interpolated from the surrounding extremes.
    ///
    /// - Returns: nil when fewer than two extremes bracket the time, or when
    ///   the bracketing pair straddles a data gap. Returning nil rather than a
    ///   guess is deliberate: R-2.1.1's exception says never interpolate across
    ///   a gap, and a plausible-looking number is worse than no number here.
    static func height(
        at time: Date,
        extremes: [TideExtreme],
        maximumGap: TimeInterval = TideWindowDerivation.maximumExtremeGap
    ) -> Double? {
        let sorted = extremes.sorted { $0.timestamp < $1.timestamp }
        guard sorted.count >= 2 else { return nil }

        // Locate the bracketing pair.
        guard let upperIndex = sorted.firstIndex(where: { $0.timestamp >= time }),
              upperIndex > 0
        else {
            // Exactly on the first sample is a legitimate hit; anything else is
            // outside the data and must not be extrapolated.
            if let first = sorted.first, first.timestamp == time { return first.heightMeters }
            return nil
        }

        let lower = sorted[upperIndex - 1]
        let upper = sorted[upperIndex]

        // R-2.1.1 exception: a pair more than 16 h apart is a hole in the CO-OPS
        // response, not a long segment.
        guard upper.timestamp.timeIntervalSince(lower.timestamp) <= maximumGap else {
            return nil
        }

        // The four nearest extremes: one before the pair and one after, where
        // they exist. Fewer is fine — the tangent estimator degrades to a
        // one-sided slope at the ends rather than failing.
        let previous = upperIndex - 2 >= 0 ? sorted[upperIndex - 2] : nil
        let next = upperIndex + 1 < sorted.count ? sorted[upperIndex + 1] : nil

        return hermite(
            at: time, previous: previous, lower: lower, upper: upper, next: next
        )
    }

    // MARK: - Fritsch–Carlson

    private static func hermite(
        at time: Date,
        previous: TideExtreme?,
        lower: TideExtreme,
        upper: TideExtreme,
        next: TideExtreme?
    ) -> Double {
        let h = upper.timestamp.timeIntervalSince(lower.timestamp)
        guard h > 0 else { return lower.heightMeters }

        // Secant slope of the interval being interpolated.
        let delta = (upper.heightMeters - lower.heightMeters) / h

        let m0 = tangent(before: previous, at: lower, after: upper, intervalSlope: delta)
        let m1 = tangent(before: lower, at: upper, after: next, intervalSlope: delta)

        // Fritsch–Carlson: clamp tangents into the monotone region. Without this
        // the cubic overshoots the bracketing extremes.
        let (t0, t1) = clampedForMonotonicity(m0: m0, m1: m1, delta: delta)

        let t = time.timeIntervalSince(lower.timestamp) / h
        let t2 = t * t
        let t3 = t2 * t

        // Standard cubic Hermite basis.
        let h00 = 2 * t3 - 3 * t2 + 1
        let h10 = t3 - 2 * t2 + t
        let h01 = -2 * t3 + 3 * t2
        let h11 = t3 - t2

        // Split into named terms: the single summed expression exceeded the
        // Swift type checker's budget.
        let startTerm: Double = h00 * lower.heightMeters
        let startTangent: Double = h10 * h * t0
        let endTerm: Double = h01 * upper.heightMeters
        let endTangent: Double = h11 * h * t1

        return startTerm + startTangent + endTerm + endTangent
    }

    /// Central difference where both neighbours exist, one-sided at the ends.
    private static func tangent(
        before: TideExtreme?,
        at point: TideExtreme,
        after: TideExtreme?,
        intervalSlope: Double
    ) -> Double {
        guard let before, let after else { return intervalSlope }

        let hLeft = point.timestamp.timeIntervalSince(before.timestamp)
        let hRight = after.timestamp.timeIntervalSince(point.timestamp)
        guard hLeft > 0, hRight > 0 else { return intervalSlope }

        let slopeLeft = (point.heightMeters - before.heightMeters) / hLeft
        let slopeRight = (after.heightMeters - point.heightMeters) / hRight

        // A turning point — which every tide extreme is — has slope zero. Using
        // the average here would carry momentum through the peak and overshoot.
        if slopeLeft * slopeRight <= 0 { return 0 }

        return (slopeLeft + slopeRight) / 2
    }

    private static func clampedForMonotonicity(
        m0: Double, m1: Double, delta: Double
    ) -> (Double, Double) {
        // Flat interval: the only monotone interpolant is flat.
        guard delta != 0 else { return (0, 0) }

        var t0 = m0 / delta
        var t1 = m1 / delta

        // Tangents opposing the secant would reverse direction mid-interval.
        if t0 < 0 { t0 = 0 }
        if t1 < 0 { t1 = 0 }

        // Constrain to the circle of radius 3 — the Fritsch–Carlson condition.
        let magnitude = (t0 * t0 + t1 * t1).squareRoot()
        if magnitude > 3 {
            let scale = 3 / magnitude
            t0 *= scale
            t1 *= scale
        }

        return (t0 * delta, t1 * delta)
    }
}
