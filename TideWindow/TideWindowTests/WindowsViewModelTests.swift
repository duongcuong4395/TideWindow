//
//  WindowsViewModelTests.swift
//  TideWindowTests
//
//  E02-F02 AC1 · AC2 · AC4 · AC6 · AC12, plus R-2.4.1 and R-2.5.1.
//
//  The clock is injected and the fan-out budget is a parameter, so the 6 s
//  deadline is testable in milliseconds rather than by waiting six seconds per
//  assertion.
//

import Foundation
import Testing
@testable import TideWindow

@MainActor
@Suite("Windows — E02-F02")
struct WindowsViewModelTests {

    private static let epoch = Date(timeIntervalSince1970: 1_786_000_000)

    private func spot(_ name: String, id: UUID = UUID()) -> Spot {
        Spot(
            id: id, name: name, latitude: 37.8199, longitude: -122.4783,
            status: .active, createdAt: Self.epoch, updatedAt: Self.epoch,
            sortIndex: 0, stationId: "9414290"
        )
    }

    private func makeSUT(
        spots: [Spot],
        rules: [UUID: WindowRule]? = nil,
        derivation: any WindowDerivationServicing = StubDerivation(),
        forecast: MockForecastRepository = MockForecastRepository(),
        budget: TimeInterval = 6.0
    ) -> WindowsViewModel {
        let resolved = rules ?? Dictionary(
            uniqueKeysWithValues: spots.map { ($0.id, RulePresets.lastOfTheEbb()) }
        )
        return WindowsViewModel(
            spotRepository: MockSpotRepository(spots: spots),
            ruleRepository: MockRuleRepository(rules: resolved),
            windowRepository: MockWindowRepository(),
            derivation: derivation,
            forecast: forecast,
            entitlement: MockEntitlementService(entitlement: .pro),
            stationIndex: MockStationIndex(),
            clock: FixedClock(at: Self.epoch),
            fanOutBudget: budget
        )
    }

    // MARK: - Happy path

    @Test("Windows across spots are scored and ranked into one list")
    func scoresAndRanks() async {
        let a = spot("Alpha")
        let b = spot("Bravo")
        let sut = makeSUT(spots: [a, b])

        await sut.load()

        let ranked = try? #require(sut.state.value)
        #expect((ranked?.count ?? 0) > 0)
        // R-2.3.1: the list is globally ordered, not grouped per spot.
        let scores = ranked?.map(\.window.score) ?? []
        #expect(scores == scores.sorted(by: >))
        #expect(ranked?.allSatisfy { $0.window.status == .scored } == true)
    }

    /// AC1 EMPTY_STATE — spots exist, no window clears. The state must be
    /// `.empty`, not `.loaded([])`: they render different copy, and a bare empty
    /// list on a decision screen reads as a bug.
    @Test("Spots with no derivable windows land in .empty, never .loaded([])")
    func emptyWhenNothingDerives() async {
        let sut = makeSUT(spots: [spot("Alpha")], derivation: StubDerivation(windows: []))
        await sut.load()
        #expect(sut.state == .empty)
    }

    @Test("No spots at all is also .empty — the View picks the copy")
    func emptyWithNoSpots() async {
        let sut = makeSUT(spots: [])
        await sut.load()
        #expect(sut.state == .empty)
        #expect(sut.nearestMissSpotId == nil)
    }

    /// The line under each row is about THAT window. It used to quote the
    /// strongest gust of the whole forecast on every row, so a calm `.go`
    /// window was described with the gale three days later.
    @Test("Each row quotes the wind of its own window")
    func rationaleQuotesTheWindowsOwnWind() async throws {
        // StubDerivation opens windows at 6 h, 12 h and 18 h. Only the last is windy.
        let forecast = MockForecastRepository(
            samples: MockForecastRepository.calmDay().map { sample in
                guard sample.validAt >= Self.epoch.addingTimeInterval(18 * 3600) else { return sample }
                return ForecastSample(
                    id: sample.id, validAt: sample.validAt,
                    windSpeedMps: 15, windGustMps: 20, windFromDegrees: 180,
                    cloudAreaFractionPercent: 10, airTemperatureCelsius: 16,
                    expiresAt: sample.expiresAt, fetchedAt: sample.fetchedAt
                )
            }
        )
        let sut = makeSUT(spots: [spot("Alpha")], forecast: forecast)
        await sut.load()

        let rows = try #require(sut.state.value).map(\.window)
            .sorted { $0.startAt < $1.startAt }.map(\.rationale)
        try #require(rows.count == 3)
        #expect(rows[0].contains("gust 9 kt from NW"), "got \(rows[0])")
        #expect(rows[1].contains("gust 9 kt from NW"), "got \(rows[1])")
        #expect(rows[2].contains("gust 39 kt from S"), "got \(rows[2])")
    }

    // MARK: - AC2 / AC6 — partial and rejected forecast

    /// AC2 OFFLINE. Losing the wind must not lose the answer: every window still
    /// scores under R-2.2.3 at `.tideOnly`, capped at `.marginal`, and the
    /// rationale opens with the exact string AC2 names.
    @Test("A forecast outage degrades to tide-only scores, not to an error screen")
    func forecastOutageDegradesGracefully() async {
        let forecast = MockForecastRepository()
        await forecast.setError(.networkUnavailable)

        let sut = makeSUT(spots: [spot("Alpha")], forecast: forecast)
        await sut.load()

        let ranked = try? #require(sut.state.value)
        #expect((ranked?.isEmpty ?? true) == false, "the list still renders")
        #expect(ranked?.allSatisfy { $0.window.confidence == .tideOnly } == true)
        #expect(ranked?.allSatisfy { $0.window.verdict != .go } == true, "capped at .marginal")
        #expect(ranked?.allSatisfy { $0.window.score <= 50 } == true)
        #expect(
            ranked?.allSatisfy { $0.window.rationale.hasPrefix("Tide only") } == true,
            "AC2 names this exact opening"
        )
        #expect(sut.forecastBanner != nil, "and the user is told why")
    }

    /// AC6 ERROR_RECOVERY — a 403 is our own non-compliance, and it must surface
    /// as a banner over a working list rather than as a dead screen.
    @Test("A MET Norway 403 raises the banner without emptying the list")
    func forecastRejectionRaisesBanner() async {
        let forecast = MockForecastRepository()
        await forecast.setError(.forecastRejected(reason: "403"))

        let sut = makeSUT(spots: [spot("Alpha")], forecast: forecast)
        await sut.load()

        #expect(sut.forecastBanner == .forecastRejected(reason: "403"))
        #expect(sut.state.value?.isEmpty == false)
    }

    @Test("A store failure IS an error state — there is nothing to show")
    func storeFailureIsAnErrorState() async {
        let repository = MockSpotRepository()
        await repository.setError(.dataInvalidated(reason: "store"))
        let sut = WindowsViewModel(
            spotRepository: repository,
            ruleRepository: MockRuleRepository(),
            windowRepository: MockWindowRepository(),
            derivation: StubDerivation(),
            forecast: MockForecastRepository(),
            entitlement: MockEntitlementService(entitlement: .pro),
            stationIndex: MockStationIndex(),
            clock: FixedClock(at: Self.epoch)
        )

        await sut.load()
        #expect(sut.state == .error(.dataInvalidated(reason: "store")))
    }

    // MARK: - AC4 / R-2.4.1

    /// AC4 CONCURRENT: a second pull inside the first is DROPPED, not queued.
    /// Queuing runs the fan-out twice and decrements the R-2.5.1 limiter twice
    /// for one user intent.
    @Test("A refresh already in flight swallows the second gesture")
    func concurrentRefreshIsDropped() async {
        let forecast = MockForecastRepository()
        await forecast.setDelay(0.2)
        let sut = makeSUT(spots: [spot("Alpha")], forecast: forecast)

        async let first: Void = sut.refresh(manual: true)
        // Give the first refresh a chance to set isRefreshing before the second.
        try? await Task.sleep(nanoseconds: 30_000_000)
        await sut.refresh(manual: true)
        await first

        #expect(await forecast.samplesCallCount == 1, "exactly one fan-out ran")
    }

    /// A rule saved mid-refresh used to be dropped with the gestures, so the
    /// list kept scores worked out from the rule the user had just replaced.
    @Test("A change during a refresh is scored after it")
    func changeDuringRefreshIsNotDropped() async {
        let forecast = MockForecastRepository()
        await forecast.setDelay(0.2)
        let sut = makeSUT(spots: [spot("Alpha")], forecast: forecast)
        var saves = 0
        sut.onScoresSaved = { saves += 1 }

        async let first: Void = sut.refresh(manual: true)
        try? await Task.sleep(nanoseconds: 30_000_000)
        await sut.refresh(manual: false)
        await sut.refresh(manual: false)
        await first

        #expect(await forecast.samplesCallCount == 2, "one more, however many changes there were")
        #expect(saves == 2, "each saved set of scores is announced")
    }

    /// R-2.4.1: "On deadline, cancel outstanding tasks and score every spot with
    /// whatever data landed." A spot whose forecast never arrives is scored
    /// tide-only, not dropped and not waited on.
    @Test("The fan-out deadline returns whatever landed instead of hanging")
    func deadlineReturnsPartialResults() async {
        let forecast = MockForecastRepository()
        await forecast.setDelay(5.0)          // far beyond the budget below

        let sut = makeSUT(spots: [spot("Alpha")], forecast: forecast, budget: 0.15)

        let started = Date()
        await sut.load()
        let elapsed = Date().timeIntervalSince(started)

        #expect(elapsed < 2.0, "the deadline fired rather than waiting on the forecast")
        #expect(sut.state != .loading, "no spot is left loading after the deadline")
    }

    // MARK: - R-2.5.1 limiter

    @Test("A manual bypass is granted once per spot per 10 minutes")
    func manualBypassIsLimited() {
        let alpha = spot("Alpha")
        let sut = makeSUT(spots: [alpha])

        #expect(sut.recordManualBypass(for: [alpha])[alpha.id] == true)
        #expect(
            sut.recordManualBypass(for: [alpha])[alpha.id] == false,
            "a second pull inside the window serves cache"
        )
    }

    @Test("The limiter is per spot, not global")
    func limiterIsPerSpot() {
        let alpha = spot("Alpha")
        let bravo = spot("Bravo")
        let sut = makeSUT(spots: [alpha, bravo])

        _ = sut.recordManualBypass(for: [alpha])
        let second = sut.recordManualBypass(for: [alpha, bravo])
        #expect(second[alpha.id] == false)
        #expect(second[bravo.id] == true, "bravo has not been refreshed yet")
    }

    // MARK: - AC1 near-miss

    @Test("The near-miss spot is the highest-scoring window that did not clear")
    func nearestMissPicksTheHighestNonGo() {
        let missed = UUID()
        let cleared = UUID()

        func ranked(_ spotId: UUID, score: Int, verdict: Verdict) -> RankedWindow {
            RankedWindow(
                window: TideWindow(
                    id: UUID(), spotId: spotId,
                    startAt: Self.epoch, endAt: Self.epoch.addingTimeInterval(7200),
                    midHeightMeters: 1, score: score, verdict: verdict,
                    confidence: .full, status: .scored,
                    tideFactor: 1, windFactor: 1, conditionFactor: 1,
                    rationale: "", scoredAt: Self.epoch
                ),
                spotName: "S"
            )
        }

        let result = WindowsViewModel.nearestMiss(among: [
            ranked(cleared, score: 92, verdict: .go),
            ranked(missed, score: 68, verdict: .marginal),
            ranked(UUID(), score: 20, verdict: .skip),
        ])
        #expect(result == missed, "68 is the one worth loosening a rule for, not 20")
    }

    @Test("Nothing to loosen means no CTA target")
    func nearestMissIsNilWhenEverythingCleared() {
        #expect(WindowsViewModel.nearestMiss(among: []) == nil)
    }

    // MARK: - AC12 RTL

    /// AC12: the bearing is described in the localized compass vocabulary, never
    /// by an arrow glyph. A mirrored arrow under RTL points the wrong way — that
    /// is a wrong answer, not a layout artefact.
    @Test("Bearings map to compass points, wrapping correctly at 360")
    func compassPointsWrap() {
        #expect(WindowsViewModel.compass(0) == "N")
        #expect(WindowsViewModel.compass(45) == "NE")
        #expect(WindowsViewModel.compass(180) == "S")
        #expect(WindowsViewModel.compass(315) == "NW")
        #expect(WindowsViewModel.compass(359) == "N", "wraps, never indexes past the end")
        #expect(WindowsViewModel.compass(-45) == "NW", "a negative bearing is still a bearing")
    }
}

// MARK: - Stub

/// A derivation stub rather than a mock of the real service: these tests are
/// about scoring, ranking and the fan-out, and driving them through real
/// extremes would make every assertion depend on R-2.1.1's internals.
private struct StubDerivation: WindowDerivationServicing {
    var windows: [TideWindow]?

    func deriveWindows(
        for spot: Spot, rule: WindowRule, horizonDays: Int
    ) async throws -> [TideWindow] {
        if let windows { return windows.map { window in
            var copy = window
            copy.spotId = spot.id
            return copy
        } }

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
