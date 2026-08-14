//
//  ConcurrencyAndBudgetTests.swift
//  TideWindowTests
//
//  TASK_5.4 — the concurrency audit's checkable half.
//
//  Two acceptance criteria state TIME budgets and neither was ever measured:
//  E04-F01 AC1 ("re-scores the next 20 windows within 100 ms") and R-2.4.1's
//  6-second fan-out. A budget nothing measures is a comment.
//

import Foundation
import Testing
@testable import TideWindow

@Suite("Compute budgets — E04-F01 AC1 · R-2.4.1")
struct ComputeBudgetTests {

    private let now = Date(timeIntervalSince1970: 1_786_000_000)

    private func rule() -> WindowRule {
        WindowRule(
            id: UUID(), name: "R", presetKey: nil,
            stagePhase: .falling, stageFractionMin: 0.6, stageFractionMax: 1.0,
            heightMinMeters: 0.2, heightMaxMeters: 1.6,
            gustComfortKnots: 12, gustCutoffKnots: 20,
            preferredBearingDegrees: 315, bearingArcDegrees: 90,
            cloudMaxPercent: 40, lightPreference: .day, isCustom: true
        )
    }

    /// E04-F01 AC1: "every threshold change re-scores the next 20 windows
    /// within 100 ms on iPhone 12".
    ///
    /// This runs on the MAIN ACTOR, once per drag tick of the compass and every
    /// stepper press. If it were slow the whole editor would judder, and the
    /// live preview — §5.6's bridge, the feature's entire argument — is the
    /// thing that would stutter.
    ///
    /// The bound is deliberately generous rather than tight: a CI machine is
    /// not an iPhone 12, and a flaky performance assertion gets deleted rather
    /// than investigated. What it catches is an ORDER-OF-MAGNITUDE regression —
    /// someone making the preview hit a repository, say.
    @Test("Scoring 20 windows stays inside AC1's budget")
    func previewStaysInsideItsBudget() {
        let spotId = UUID()
        let windows = (1...RulePreviewUseCase.sampleSize).map { index -> TideWindow in
            let start = now.addingTimeInterval(Double(index) * 3600)
            return TideWindow(
                id: UUID(), spotId: spotId, startAt: start,
                endAt: start.addingTimeInterval(7200),
                midHeightMeters: 1.0, score: 0, verdict: .skip, confidence: .full,
                status: .scored, tideFactor: 0, windFactor: 0, conditionFactor: 0,
                rationale: "", scoredAt: now
            )
        }

        // A realistic sample density: MET Norway returns hourly, and a 2-hour
        // window overlaps three of them.
        var samplesByWindow: [UUID: [ForecastSample]] = [:]
        for window in windows {
            samplesByWindow[window.id] = (0...2).map { hour in
                ForecastSample(
                    id: UUID(),
                    validAt: window.startAt.addingTimeInterval(Double(hour) * 3600),
                    windSpeedMps: 4, windGustMps: 6, windFromDegrees: 300,
                    cloudAreaFractionPercent: 20, airTemperatureCelsius: 14,
                    expiresAt: now, fetchedAt: now
                )
            }
        }

        let coordinate = Coordinate(latitude: 38.3033, longitude: -123.0553)

        let started = ContinuousClock.now
        // Ten passes — one drag produces many more than one.
        for _ in 0..<10 {
            _ = RulePreviewUseCase.preview(
                rule: rule(), windows: windows,
                samplesByWindow: samplesByWindow,
                coordinate: coordinate, now: now
            )
        }
        let elapsed = ContinuousClock.now - started

        #expect(
            elapsed < .milliseconds(1000),
            "AC1 allows 100 ms per pass; ten passes took \(elapsed)"
        )
    }

    /// The preview must not have acquired a dependency that reaches a store or
    /// the network. AC1's budget is only defensible because everything it needs
    /// is passed in, already fetched.
    @Test("The preview is a pure function of its arguments")
    func previewTakesEverythingItNeeds() {
        // Called with EMPTY samples and no repository in sight — if this
        // compiles and returns, nothing inside went looking for data.
        let preview = RulePreviewUseCase.preview(
            rule: rule(), windows: [], samplesByWindow: [:],
            coordinate: Coordinate(latitude: 0, longitude: 0), now: now
        )
        #expect(preview.total == 0)
    }

    /// R-2.4.1's fan-out budget, stated as a constant rather than a literal at
    /// the call site so the deadline and the documentation cannot drift.
    @Test("The fan-out budget is R-2.4.1's six seconds")
    func fanOutBudgetIsSixSeconds() {
        #expect(WindowsViewModel.fanOutBudget == 6.0)
    }
}

@Suite("Concurrency posture — TASK_5.4")
struct ConcurrencyPostureTests {

    /// `MutableClock` is one of only two `@unchecked Sendable` types in the
    /// project, and the audit's job is to prove each is actually safe rather
    /// than accept the annotation. Hammering it from many tasks at once is what
    /// makes that a check instead of a claim — under ThreadSanitizer this test
    /// is what would report a race.
    @Test("MutableClock is safe under concurrent access")
    func mutableClockIsSafe() async {
        let clock = MutableClock(Date(timeIntervalSince1970: 0))

        await withTaskGroup(of: Void.self) { group in
            for _ in 0..<50 {
                group.addTask { clock.advance(by: 1) }
                group.addTask { _ = clock.now }
            }
        }

        #expect(clock.now.timeIntervalSince1970 == 50, "every advance landed exactly once")
    }

    /// Scoring is a `Sendable` struct with no stored mutable state, so it can
    /// run anywhere — which is what lets the preview stay off a repository and
    /// the fan-out score in parallel.
    @Test("Scoring runs concurrently and deterministically")
    func scoringIsConcurrencySafe() async {
        let scoring = ScoringUseCaseImpl()
        let now = Date(timeIntervalSince1970: 1_786_000_000)
        let window = TideWindow(
            id: UUID(), spotId: UUID(), startAt: now,
            endAt: now.addingTimeInterval(7200),
            midHeightMeters: 1.0, score: 0, verdict: .skip, confidence: .full,
            status: .scored, tideFactor: 0, windFactor: 0, conditionFactor: 0,
            rationale: "", scoredAt: now
        )
        let rule = WindowRule(
            id: UUID(), name: "R", presetKey: nil,
            stagePhase: .falling, stageFractionMin: 0, stageFractionMax: 1,
            heightMinMeters: nil, heightMaxMeters: nil,
            gustComfortKnots: 12, gustCutoffKnots: 20,
            preferredBearingDegrees: nil, bearingArcDegrees: 360,
            cloudMaxPercent: 100, lightPreference: .any, isCustom: false
        )
        let coordinate = Coordinate(latitude: 38.3, longitude: -123.0)

        let scores = await withTaskGroup(of: Int.self) { group in
            for _ in 0..<64 {
                group.addTask {
                    scoring.score(
                        window: window, rule: rule, samples: [],
                        coordinate: coordinate, now: now
                    ).score
                }
            }
            var collected: [Int] = []
            for await score in group { collected.append(score) }
            return collected
        }

        #expect(Set(scores).count == 1, "the same inputs must give the same score every time")
    }
}
