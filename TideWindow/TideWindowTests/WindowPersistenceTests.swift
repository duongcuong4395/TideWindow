//
//  WindowPersistenceTests.swift
//  TideWindowTests
//
//  Window identity across refreshes, and E02-F02 AC11 DEEP_LINK.
//
//  R-2.1.1 re-derives windows from the tide extremes on every refresh and mints
//  a fresh UUID each time. Everything that holds a window id across time — a
//  widget deep link, a running Live Activity, a `WindowOutcome` — depends on the
//  repository reconciling those derivations onto ONE row. These tests are that
//  contract.
//

import Foundation
import Testing
@testable import TideWindow

@Suite("Window identity and AC11 deep links")
struct WindowPersistenceTests {

    private let epoch = Date(timeIntervalSince1970: 1_786_000_000)
    private let spotId = UUID(uuid: (0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0x51))

    private func window(
        startsIn hours: Double, id: UUID = UUID(),
        score: Int = 70, status: WindowStatus = .scored
    ) -> TideWindow {
        let start = epoch.addingTimeInterval(hours * 3600)
        return TideWindow(
            id: id, spotId: spotId,
            startAt: start, endAt: start.addingTimeInterval(2 * 3600),
            midHeightMeters: 1.0, score: score, verdict: .go,
            confidence: .full, status: status,
            tideFactor: 1, windFactor: 1, conditionFactor: 1,
            rationale: "r", scoredAt: epoch
        )
    }

    // MARK: - Identity across re-derivation

    /// The core contract. A refresh re-derives the same window with a NEW UUID;
    /// the repository must recognise it as the same window and keep the stored
    /// id — otherwise every refresh orphans whatever was pointing at it.
    @Test("Re-deriving the same window keeps the stored id")
    func rederivationPreservesIdentity() async throws {
        let repository = MockWindowRepository()

        let first = try await repository.upsert([window(startsIn: 6)], forSpot: spotId)
        let storedId = try #require(first.first).id

        // Same span, different UUID — exactly what R-2.1.1 produces next refresh.
        let second = try await repository.upsert([window(startsIn: 6)], forSpot: spotId)

        #expect(second.first?.id == storedId, "a new UUID must not create a second row")
        #expect(await repository.windows.count == 1)
    }

    /// The reason this matters most: an armed window survives the background
    /// refresh that re-derives it. Without the status preservation, a refresh
    /// silently disarms the user's committed window while its Live Activity
    /// keeps running on the Lock Screen.
    @Test("A refresh does not disarm an armed window")
    func refreshPreservesArmedStatus() async throws {
        let repository = MockWindowRepository()
        let stored = try await repository.upsert([window(startsIn: 6)], forSpot: spotId)
        let id = try #require(stored.first).id
        try await repository.setStatus(.armed, forWindow: id)

        // The re-derivation says `.scored`, as scoring always does.
        let refreshed = try await repository.upsert([window(startsIn: 6)], forSpot: spotId)

        #expect(refreshed.first?.status == .armed, "the user's commitment outranks a re-score")
        #expect(try await repository.armedWindow()?.id == id)
    }

    /// The re-derivation IS authoritative about everything it computes. Only
    /// identity and status are preserved — a stale score would be worse than a
    /// lost one.
    @Test("A refresh does take the newly computed score")
    func refreshUpdatesTheScore() async throws {
        let repository = MockWindowRepository()
        _ = try await repository.upsert([window(startsIn: 6, score: 40)], forSpot: spotId)
        let refreshed = try await repository.upsert([window(startsIn: 6, score: 91)], forSpot: spotId)

        #expect(refreshed.first?.score == 91)
    }

    @Test("A genuinely different window is a different row")
    func differentSpansAreDifferentWindows() async throws {
        let repository = MockWindowRepository()
        _ = try await repository.upsert(
            [window(startsIn: 6), window(startsIn: 18)], forSpot: spotId
        )
        #expect(await repository.windows.count == 2)
    }

    /// R-4.2.2. Age alone is not a reason to purge: an armed window a week out
    /// is not stale, and deleting it would end a Live Activity the user is
    /// relying on.
    @Test("Purging removes terminal rows only")
    func purgeSparesNonTerminalRows() async throws {
        let old = epoch.addingTimeInterval(-40 * 86_400)
        let expired = TideWindow(
            id: UUID(), spotId: spotId, startAt: old, endAt: old.addingTimeInterval(3600),
            midHeightMeters: 1, score: 50, verdict: .marginal, confidence: .full,
            status: .expired, tideFactor: 1, windFactor: 1, conditionFactor: 1,
            rationale: "", scoredAt: old
        )
        var armedOld = expired
        armedOld = TideWindow(
            id: UUID(), spotId: spotId, startAt: old, endAt: old.addingTimeInterval(3600),
            midHeightMeters: 1, score: 50, verdict: .marginal, confidence: .full,
            status: .armed, tideFactor: 1, windFactor: 1, conditionFactor: 1,
            rationale: "", scoredAt: old
        )

        let repository = MockWindowRepository(windows: [expired, armedOld])
        try await repository.purgeTerminal(olderThan: epoch.addingTimeInterval(-30 * 86_400))

        #expect(await repository.windows[expired.id] == nil, "terminal and old — purged")
        #expect(await repository.windows[armedOld.id] != nil, "armed — never purged by age")
    }

    // MARK: - AC11 DEEP_LINK

    /// "When `tidewindow://window/{uuid}` is opened from a widget, the app
    /// foregrounds directly to `.spotDetail(spotId:focusWindow:)`."
    ///
    /// The spotId must be the SPOT's, not the window's. Passing the window's
    /// UUID here was the original defect, and a test asserted it.
    @Test("A live window resolves to its OWN spot, not to its own id")
    func liveWindowResolvesToItsSpot() async throws {
        let live = window(startsIn: 6)
        let repository = MockWindowRepository(windows: [live])

        let landing = await WindowLinkResolver.resolve(
            windowId: live.id, ifMissing: .windows,
            repository: repository, now: epoch
        )

        #expect(landing.route == .spotDetail(spotId: spotId, focusWindow: live.id))
        #expect(landing.route != .spotDetail(spotId: live.id, focusWindow: live.id))
        #expect(landing.windowHasPassed == false)
    }

    /// "…and if the window has already expired the app opens Spot Detail
    /// scrolled to the next window with a `.footnote` 'That window has passed'."
    ///
    /// The flag is the point: landing the user on a different window than the
    /// one they tapped, with nothing to say so, would be worse than the dead
    /// link it replaced.
    @Test("An expired window still lands on its spot and reports that it passed")
    func expiredWindowReportsItPassed() async throws {
        let past = window(startsIn: -10)
        let repository = MockWindowRepository(windows: [past])

        let landing = await WindowLinkResolver.resolve(
            windowId: past.id, ifMissing: .windows,
            repository: repository, now: epoch
        )

        #expect(landing.route == .spotDetail(spotId: spotId, focusWindow: past.id))
        #expect(landing.windowHasPassed == true)
    }

    /// A widget outliving the window it was built from. §17.3: an unresolvable
    /// link goes to a sensible root rather than dead-ending the app.
    @Test("A stale widget link falls back rather than dead-ending")
    func unknownWindowFallsBack() async {
        let repository = MockWindowRepository()

        let landing = await WindowLinkResolver.resolve(
            windowId: UUID(), ifMissing: .windows,
            repository: repository, now: epoch
        )

        #expect(landing.route == .windows)
        #expect(landing.windowHasPassed == false, "it is not 'passed', it is gone")
    }

    /// A boundary the countdown depends on: at exactly `endAt` the window is
    /// over, not still running.
    @Test("A window is passed at exactly endAt, not a second later")
    func endAtIsInclusive() async throws {
        let live = window(startsIn: 0)          // ends at epoch + 2 h
        let repository = MockWindowRepository(windows: [live])

        let atEnd = await WindowLinkResolver.resolve(
            windowId: live.id, ifMissing: .windows,
            repository: repository, now: live.endAt
        )
        let justBefore = await WindowLinkResolver.resolve(
            windowId: live.id, ifMissing: .windows,
            repository: repository, now: live.endAt.addingTimeInterval(-1)
        )

        #expect(atEnd.windowHasPassed == true)
        #expect(justBefore.windowHasPassed == false)
    }
}
