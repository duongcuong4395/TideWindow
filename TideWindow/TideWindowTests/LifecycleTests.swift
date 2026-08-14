//
//  LifecycleTests.swift
//  TideWindowTests
//
//  TASK_5.3 — scene phase, cold start, and R-2.5.2's two thresholds.
//

import Foundation
import Testing
@testable import TideWindow

@Suite("App lifecycle — TASK_5.3")
@MainActor
struct AppLifecycleTests {

    private let now = Date(timeIntervalSince1970: 1_786_000_000)

    /// A launch with no prior background is not a return — nothing to refresh.
    @Test("A cold start does not ask for a refresh")
    func coldStartDoesNotRefresh() {
        let lifecycle = AppLifecycle(clock: FixedClock(at: now))
        #expect(lifecycle.shouldRefreshOnForeground() == false)
    }

    /// Glancing at the notification shade and coming straight back should NOT
    /// wipe and re-derive what the user was reading.
    @Test("A brief absence resumes rather than re-deriving")
    func briefAbsenceResumes() {
        let clock = MutableClock(now)
        let lifecycle = AppLifecycle(clock: clock)

        lifecycle.didEnterBackground()
        clock.advance(by: 30)
        #expect(lifecycle.shouldRefreshOnForeground() == false)
    }

    /// Long enough away and the numbers on screen may have aged past R-2.5.2's
    /// thresholds. Re-derive BEFORE the user reads a stale one.
    @Test("A long absence re-derives")
    func longAbsenceRefreshes() {
        let clock = MutableClock(now)
        let lifecycle = AppLifecycle(clock: clock)

        lifecycle.didEnterBackground()
        clock.advance(by: AppLifecycle.refreshAfterBackgroundedFor)
        #expect(lifecycle.shouldRefreshOnForeground())
    }

    /// The threshold is deliberately shorter than R-2.5.2's 3-hour staleness
    /// mark: the point is to refresh before a stale number is read, not after.
    @Test("The refresh threshold sits below the staleness threshold")
    func refreshBeatsStaleness() {
        #expect(AppLifecycle.refreshAfterBackgroundedFor < ScoringUseCaseImpl.staleAfter)
    }

    /// A clock that moved backwards — time zone change, or the user setting the
    /// date — must not make a stale foreground look fresh forever.
    @Test("A backwards clock is treated as a long absence")
    func backwardsClockRefreshes() {
        let clock = MutableClock(now)
        let lifecycle = AppLifecycle(clock: clock)

        lifecycle.didEnterBackground()
        clock.advance(by: -3600)
        #expect(lifecycle.shouldRefreshOnForeground())
    }

    @Test("Becoming active clears the pending decision")
    func becomingActiveClears() {
        let clock = MutableClock(now)
        let lifecycle = AppLifecycle(clock: clock)

        lifecycle.didEnterBackground()
        clock.advance(by: 3600)
        #expect(lifecycle.shouldRefreshOnForeground())

        lifecycle.didBecomeActive()
        #expect(lifecycle.shouldRefreshOnForeground() == false, "one refresh per absence")
    }
}

@Suite("Staleness thresholds — R-2.5.2")
struct StalenessTests {

    private let now = Date(timeIntervalSince1970: 1_786_000_000)
    private let scoring = ScoringUseCaseImpl()

    private func sample(fetchedHoursAgo hours: Double) -> ForecastSample {
        ForecastSample(
            id: UUID(), validAt: now,
            windSpeedMps: 3, windGustMps: 5, windFromDegrees: 315,
            cloudAreaFractionPercent: 10, airTemperatureCelsius: 15,
            expiresAt: now, fetchedAt: now.addingTimeInterval(-hours * 3600)
        )
    }

    /// "If `now − fetchedAt > 3 h`, set `confidence = .stale`."
    @Test("Three hours marks stale, twelve marks very stale")
    func thresholdsAreDistinct() {
        #expect(scoring.confidence(of: [sample(fetchedHoursAgo: 1)], now: now) == .full)
        #expect(scoring.confidence(of: [sample(fetchedHoursAgo: 4)], now: now) == .stale)
        #expect(scoring.confidence(of: [sample(fetchedHoursAgo: 13)], now: now) == .veryStale)
    }

    /// THE defect. R-2.5.2 re-caps the verdict at TWELVE hours; the first
    /// implementation had one `.stale` case and re-capped on it, so a genuinely
    /// `.go` window was reported `.marginal` from three hours — nine hours of
    /// under-reporting, on a product whose whole claim is that the verdict can
    /// be trusted.
    @Test("A stale but not very stale window keeps its .go verdict")
    func staleDoesNotRecapTheVerdict() {
        let verdict = scoring.verdict(for: 90, speedFactor: 1, confidence: .stale)
        #expect(verdict == .go, "R-2.5.2 re-caps at 12 h, not 3 h")
    }

    /// Past twelve hours the re-cap DOES apply.
    @Test("A very stale window re-caps at marginal")
    func veryStaleRecapsTheVerdict() {
        #expect(scoring.verdict(for: 90, speedFactor: 1, confidence: .veryStale) == .marginal)
    }

    /// R-2.2.3: a tide-only window has never had wind data at all, which is a
    /// different claim from old wind data — and it re-caps regardless of age.
    @Test("A tide-only window still re-caps")
    func tideOnlyStillRecaps() {
        #expect(scoring.verdict(for: 90, speedFactor: 1, confidence: .tideOnly) == .marginal)
    }

    /// The re-cap only ever lowers. A `.skip` does not become `.marginal`
    /// because the data got old — that would make stale data look BETTER.
    ///
    /// `speedFactor: 1` throughout: R-2.2.2's hard gust cutoff is a separate
    /// override that returns `.skip` before any of this runs, and mixing the
    /// two would make these assertions pass for the wrong reason.
    @Test("The re-cap never raises a verdict")
    func recapNeverRaises() {
        #expect(scoring.verdict(for: 10, speedFactor: 1, confidence: .veryStale) == .skip)
        #expect(scoring.verdict(for: 10, speedFactor: 1, confidence: .tideOnly) == .skip)
    }
}
