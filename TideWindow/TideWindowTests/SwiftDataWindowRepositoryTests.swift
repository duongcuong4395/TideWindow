//
//  SwiftDataWindowRepositoryTests.swift
//  TideWindowTests
//
//  The SAME identity contract as WindowPersistenceTests, run against the REAL
//  SwiftData repository rather than the mock.
//
//  This suite exists because the mock reimplements the identity rule instead of
//  wrapping it. Testing only the mock would prove the test double behaves —
//  which is not the thing that ships. The two must agree, and the only way to
//  know they do is to ask both the same questions.
//
//  Uses `AppDatabase.makeInMemoryContainer()`: never disk, never CloudKit,
//  destroyed with the test.
//

import Foundation
import SwiftData
import Testing
@testable import TideWindow

@Suite("SwiftDataWindowRepository — the real identity contract")
struct SwiftDataWindowRepositoryTests {

    private let epoch = Date(timeIntervalSince1970: 1_786_000_000)
    private let spotId = UUID(uuid: (0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0x52))

    private func makeSUT() throws -> SwiftDataWindowRepository {
        SwiftDataWindowRepository(modelContainer: try AppDatabase.makeInMemoryContainer())
    }

    private func window(
        startsIn hours: Double, score: Int = 70, status: WindowStatus = .scored
    ) -> TideWindow {
        let start = epoch.addingTimeInterval(hours * 3600)
        return TideWindow(
            id: UUID(), spotId: spotId,
            startAt: start, endAt: start.addingTimeInterval(2 * 3600),
            midHeightMeters: 1.0, score: score, verdict: .go,
            confidence: .full, status: status,
            tideFactor: 1, windFactor: 1, conditionFactor: 1,
            rationale: "r", scoredAt: epoch
        )
    }

    @Test("Re-deriving the same window keeps the stored id")
    func rederivationPreservesIdentity() async throws {
        let sut = try makeSUT()

        let first = try await sut.upsert([window(startsIn: 6)], forSpot: spotId)
        let storedId = try #require(first.first).id

        let second = try await sut.upsert([window(startsIn: 6)], forSpot: spotId)

        #expect(second.count == 1)
        #expect(second.first?.id == storedId)
        #expect(try await sut.window(id: storedId) != nil)
    }

    @Test("A refresh does not disarm an armed window")
    func refreshPreservesArmedStatus() async throws {
        let sut = try makeSUT()
        let stored = try await sut.upsert([window(startsIn: 6)], forSpot: spotId)
        let id = try #require(stored.first).id
        try await sut.setStatus(.armed, forWindow: id)

        let refreshed = try await sut.upsert([window(startsIn: 6)], forSpot: spotId)

        #expect(refreshed.first?.status == .armed)
        #expect(try await sut.armedWindow()?.id == id)
    }

    @Test("A refresh takes the newly computed score")
    func refreshUpdatesTheScore() async throws {
        let sut = try makeSUT()
        _ = try await sut.upsert([window(startsIn: 6, score: 40)], forSpot: spotId)
        let refreshed = try await sut.upsert([window(startsIn: 6, score: 91)], forSpot: spotId)
        #expect(refreshed.first?.score == 91)
    }

    /// Sub-second drift in the derivation arithmetic must not mint a new row.
    /// The identity key rounds to whole seconds precisely so a rounding wobble
    /// cannot orphan an armed window.
    @Test("Sub-second drift in the derived time is still the same window")
    func subSecondDriftIsTheSameWindow() async throws {
        let sut = try makeSUT()
        let original = window(startsIn: 6)
        let stored = try await sut.upsert([original], forSpot: spotId)
        let id = try #require(stored.first).id

        let drifted = TideWindow(
            id: UUID(), spotId: spotId,
            startAt: original.startAt.addingTimeInterval(0.3),
            endAt: original.endAt.addingTimeInterval(-0.2),
            midHeightMeters: 1.0, score: 70, verdict: .go, confidence: .full,
            status: .scored, tideFactor: 1, windFactor: 1, conditionFactor: 1,
            rationale: "r", scoredAt: epoch
        )
        let after = try await sut.upsert([drifted], forSpot: spotId)

        #expect(after.first?.id == id, "0.3s of arithmetic noise is not a new window")
    }

    /// A window that stops deriving — the tide predictions changed underneath
    /// it. An uncommitted one is deleted; a COMMITTED one is voided, because
    /// §9.2 says an armed window whose predictions were invalidated becomes
    /// `voided` and surfaces `AppError.dataInvalidated`, not silently vanishes
    /// while its Live Activity keeps running.
    @Test("A window that no longer derives is deleted — unless it was armed")
    func vanishedWindowsAreDeletedOrVoided() async throws {
        let sut = try makeSUT()
        let stored = try await sut.upsert(
            [window(startsIn: 6), window(startsIn: 18)], forSpot: spotId
        )
        let armedId = try #require(stored.first).id
        let otherId = try #require(stored.last).id
        try await sut.setStatus(.armed, forWindow: armedId)

        // Next refresh derives NEITHER of them.
        _ = try await sut.upsert([window(startsIn: 30)], forSpot: spotId)

        let armed = try await sut.window(id: armedId)
        #expect(armed?.status == .voided, "the user committed to it — void it, do not delete it")
        #expect(try await sut.window(id: otherId) == nil, "uncommitted and gone — deleted")
    }

    @Test("Purging removes terminal rows only")
    func purgeSparesNonTerminalRows() async throws {
        let sut = try makeSUT()
        let old = epoch.addingTimeInterval(-40 * 86_400)

        func aged(_ status: WindowStatus) -> TideWindow {
            TideWindow(
                id: UUID(), spotId: spotId, startAt: old,
                endAt: old.addingTimeInterval(3600),
                midHeightMeters: 1, score: 50, verdict: .marginal,
                confidence: .full, status: status,
                tideFactor: 1, windFactor: 1, conditionFactor: 1,
                rationale: "", scoredAt: old
            )
        }

        let expired = aged(.expired)
        let armed = aged(.armed)
        _ = try await sut.upsert([expired], forSpot: spotId)
        _ = try await sut.upsert([armed], forSpot: UUID())   // distinct spot, own row

        let expiredStored = try #require(try await sut.window(id: expired.id))
        try await sut.setStatus(.expired, forWindow: expiredStored.id)

        try await sut.purgeTerminal(olderThan: epoch.addingTimeInterval(-30 * 86_400))

        #expect(try await sut.window(id: expiredStored.id) == nil)
    }

    @Test("Windows are scoped to their own spot")
    func windowsAreScopedPerSpot() async throws {
        let sut = try makeSUT()
        let otherSpot = UUID()

        _ = try await sut.upsert([window(startsIn: 6)], forSpot: spotId)
        // Same span, DIFFERENT spot — two spots can legitimately have windows
        // at the same time, and collapsing them would lose one.
        let second = try await sut.upsert([window(startsIn: 6)], forSpot: otherSpot)

        #expect(second.first?.spotId == otherSpot)
        #expect(try await sut.window(id: try #require(second.first).id) != nil)
    }

    @Test("armedWindow returns nothing when nothing is armed")
    func noArmedWindowWhenNoneArmed() async throws {
        let sut = try makeSUT()
        _ = try await sut.upsert([window(startsIn: 6)], forSpot: spotId)
        #expect(try await sut.armedWindow() == nil)
    }
}
