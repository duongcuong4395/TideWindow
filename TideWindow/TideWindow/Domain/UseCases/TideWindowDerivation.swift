//
//  TideWindowDerivation.swift
//  TideWindow
//
//  R-2.1.1 Tide Window Derivation · UT-201 · E02-F01.
//
//  Pure Domain computation over `TideExtreme` rows — no network inside the
//  derivation itself, and no clock read except the one passed in. This is the
//  function that turns "four published extremes a day" into "the actual spans
//  that match my stage rule", which §1.2 names as the entire task the user is
//  currently doing by hand.
//

import Foundation

protocol WindowDerivationUseCase: Sendable {
    func derive(
        extremes: [TideExtreme],
        rule: WindowRule,
        spotId: UUID,
        coordinate: Coordinate,
        horizon: DateInterval
    ) -> [TideWindow]
}

struct TideWindowDerivation: WindowDerivationUseCase {

    /// R-2.1.1 exception: consecutive extremes more than 16 h apart indicate a
    /// gap in the CO-OPS response, not a very long segment. Real semidiurnal
    /// tides put extremes ~6 h apart, so 16 h is unambiguous.
    static let maximumExtremeGap: TimeInterval = 16 * 3600

    /// R-2.1.1 step 3: slack windows span ±60 min around the extreme itself.
    static let slackHalfWidth: TimeInterval = 60 * 60

    func derive(
        extremes: [TideExtreme],
        rule: WindowRule,
        spotId: UUID,
        coordinate: Coordinate,
        horizon: DateInterval
    ) -> [TideWindow] {
        // Step 1: order ascending. The caller's order is not trusted — a
        // repository, a cache and a network response can each produce a
        // different one, and every step below depends on this.
        let sorted = extremes.sorted { $0.timestamp < $1.timestamp }
        guard sorted.count >= 2 else { return [] }

        let spans: [DateInterval]
        switch rule.stagePhase {
        case .rising, .falling:
            spans = segmentSpans(in: sorted, rule: rule)
        case .highSlack, .lowSlack:
            spans = slackSpans(in: sorted, rule: rule)
        }

        return spans.compactMap { span in
            guard let span = lit(span, rule: rule, coordinate: coordinate) else { return nil }
            return window(for: span, extremes: sorted, rule: rule, spotId: spotId, horizon: horizon)
        }
    }

    // MARK: - Rising / falling segments

    private func segmentSpans(in sorted: [TideExtreme], rule: WindowRule) -> [DateInterval] {
        var spans: [DateInterval] = []

        for (first, second) in zip(sorted, sorted.dropFirst()) {
            let duration = second.timestamp.timeIntervalSince(first.timestamp)

            // R-2.1.1 exception. Skipping is the whole point: interpolating
            // across a hole would invent a tide that was never published.
            guard duration > 0, duration <= Self.maximumExtremeGap else { continue }

            // Step 2: the segment's phase is decided by where it ENDS.
            let phase: StagePhase = second.kind == .high ? .rising : .falling
            guard phase == rule.stagePhase else { continue }

            // Step 4: the window is the fractional slice of the segment the
            // rule asks for — "the last 40% of the ebb" becomes a real span.
            let start = first.timestamp.addingTimeInterval(duration * rule.stageFractionMin)
            let end = first.timestamp.addingTimeInterval(duration * rule.stageFractionMax)
            guard end > start else { continue }

            spans.append(DateInterval(start: start, end: end))
        }

        return spans
    }

    // MARK: - Dawn

    /// A `.dawn` rule asks for the part of the tide span inside the dawn, so the
    /// window IS that part. Emitting the whole span would tell the user to be
    /// there hours before sunrise, and a span with no dawn in it would still
    /// score up to 90 and lead a list that ranks by score.
    private func lit(
        _ span: DateInterval, rule: WindowRule, coordinate: Coordinate
    ) -> DateInterval? {
        guard rule.lightPreference == .dawn else { return span }
        return SolarPosition.dawnOverlap(
            of: span, latitude: coordinate.latitude, longitude: coordinate.longitude
        )
    }

    // MARK: - Slack windows

    /// Step 3's exception: slack is not a fraction of a segment, it is a fixed
    /// span centred on the extreme itself. `stageFraction` does not apply.
    private func slackSpans(in sorted: [TideExtreme], rule: WindowRule) -> [DateInterval] {
        let wanted: ExtremeKind = rule.stagePhase == .highSlack ? .high : .low

        return sorted
            .filter { $0.kind == wanted }
            .map {
                DateInterval(
                    start: $0.timestamp.addingTimeInterval(-Self.slackHalfWidth),
                    end: $0.timestamp.addingTimeInterval(Self.slackHalfWidth)
                )
            }
    }

    // MARK: - Window construction

    private func window(
        for span: DateInterval,
        extremes: [TideExtreme],
        rule: WindowRule,
        spotId: UUID,
        horizon: DateInterval
    ) -> TideWindow? {
        // Step 5. `>=` is deliberate and is what AC3 asserts on both sides:
        // exactly 1800 s is emitted, 1799 s is not.
        guard span.duration >= TideWindow.minimumDuration else { return nil }

        // Post-condition: wholly within the requested horizon. A window half
        // outside it would be scored against a forecast that does not cover it.
        guard span.start >= horizon.start, span.end <= horizon.end else { return nil }

        // Step 6. No mid-height means no tide factor, and R-2.2.1 needs one —
        // so a window we cannot place on the curve is not emitted at all
        // rather than emitted with a substituted value.
        let midpoint = span.start.addingTimeInterval(span.duration / 2)
        guard let midHeight = TideInterpolation.height(at: midpoint, extremes: extremes) else {
            return nil
        }

        // Step 7: emitted in `derived`. Scoring is R-2.2.1's job, so every
        // factor is zero and the verdict is provisional until it runs.
        return TideWindow(
            id: UUID(),
            spotId: spotId,
            startAt: span.start,
            endAt: span.end,
            midHeightMeters: midHeight,
            score: 0,
            verdict: .skip,
            confidence: .tideOnly,
            status: .derived,
            tideFactor: 0,
            windFactor: 0,
            conditionFactor: 0,
            rationale: "",
            scoredAt: .distantPast
        )
    }
}
