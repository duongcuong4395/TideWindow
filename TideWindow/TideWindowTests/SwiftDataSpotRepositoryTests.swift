//
//  SwiftDataSpotRepositoryTests.swift
//  TideWindowTests
//
//  Persistence round-trips, against a real in-memory ModelContainer rather than
//  a mock. A mock cannot catch a mapping bug, a missing relationship, or a
//  predicate that does not compile into a query — which is exactly the class of
//  bug that makes a spot come back unbound.
//

import Foundation
import SwiftData
import Testing
@testable import TideWindow

@Suite("SwiftDataSpotRepository")
struct SwiftDataSpotRepositoryTests {

    private func makeSUT() throws -> SwiftDataSpotRepository {
        let container = try AppDatabase.makeInMemoryContainer()
        return SwiftDataSpotRepository(modelContainer: container)
    }

    private func makeSpot(name: String = "Cove B", status: SpotStatus = .active) -> Spot {
        Spot(
            id: UUID(), name: name,
            latitude: 37.819912345, longitude: -122.478356789,
            status: status,
            createdAt: Date(timeIntervalSince1970: 1_786_000_000),
            updatedAt: Date(timeIntervalSince1970: 1_786_000_000),
            sortIndex: 0, stationId: "9414290"
        )
    }

    private var station: Station {
        MockStationIndex.sanFranciscoApproaches[0]
    }

    /// The bug this test exists for: stations come from the BUNDLED index, not
    /// the store, so a save that only writes the spot persists it bound and
    /// reads it back unbound — destroying every prediction that follows, with no
    /// error anywhere.
    @Test("A saved spot round-trips WITH its station binding intact")
    func saveRoundTripsWithBinding() async throws {
        let sut = try makeSUT()
        let spot = makeSpot()

        try await sut.save(spot, station: station)
        let loaded = try await sut.fetch(id: spot.id)

        #expect(loaded.id == spot.id)
        #expect(loaded.name == "Cove B")
        #expect(loaded.status == .active)
        #expect(loaded.stationId == "9414290", "the binding must survive the round trip")
        // R-1.1.2: full precision persists; the 4 dp pair is derived, never stored
        // as the only copy.
        #expect(loaded.latitude == 37.819912345)
        #expect(loaded.forecastLatitude == 37.8199)
    }

    @Test("Saving the same id twice updates rather than duplicating")
    func saveIsUpsert() async throws {
        let sut = try makeSUT()
        var spot = makeSpot()

        try await sut.save(spot, station: station)
        spot.name = "Renamed"
        try await sut.save(spot, station: station)

        let all = try await sut.fetchAll()
        #expect(all.count == 1)
        #expect(all[0].name == "Renamed")
    }

    /// Two spots binding to the SAME station must not insert it twice —
    /// `PersistedStation.id` is `@Attribute(.unique)`, so a duplicate insert is
    /// a store-level failure, not a cosmetic one.
    @Test("Two spots sharing a station do not duplicate the station row")
    func stationIsUpserted() async throws {
        let sut = try makeSUT()

        try await sut.save(makeSpot(name: "First"), station: station)
        try await sut.save(makeSpot(name: "Second"), station: station)

        let all = try await sut.fetchAll()
        #expect(all.count == 2)
        #expect(all.allSatisfy { $0.stationId == "9414290" })
    }

    /// R-4.1.3 — the rule that makes a downgrade safe. Archiving must change
    /// status and PRESERVE the row; a delete here would destroy user-authored
    /// data on a lapsed subscription.
    @Test("Archive preserves the row and only changes status")
    func archivePreservesData() async throws {
        let sut = try makeSUT()
        let spot = makeSpot()
        try await sut.save(spot, station: station)

        try await sut.archive(id: spot.id)

        let all = try await sut.fetchAll()
        #expect(all.count == 1, "archive must NOT delete")
        #expect(all[0].status == .archived)
        #expect(all[0].name == "Cove B")
        #expect(all[0].stationId == "9414290", "the binding survives archiving too")
    }

    @Test("Restore undoes an archive, station and all")
    func restoreUndoesArchive() async throws {
        let sut = try makeSUT()
        let spot = makeSpot()
        try await sut.save(spot, station: station)
        try await sut.archive(id: spot.id)

        try await sut.restore(id: spot.id)

        let restored = try await sut.fetch(id: spot.id)
        #expect(restored.status == .active)
        #expect(restored.stationId == "9414290")
    }

    @Test("Delete removes the row")
    func deleteRemoves() async throws {
        let sut = try makeSUT()
        let spot = makeSpot()
        try await sut.save(spot, station: station)

        try await sut.delete(id: spot.id)

        let all = try await sut.fetchAll()
        #expect(all.isEmpty)
    }

    @Test("Fetching an unknown id throws instead of returning a placeholder")
    func fetchUnknownThrows() async throws {
        let sut = try makeSUT()

        await #expect(throws: AppError.self) {
            _ = try await sut.fetch(id: UUID())
        }
    }

    @Test("Deleting an absent spot is a no-op, not an error")
    func deleteAbsentIsSilent() async throws {
        let sut = try makeSUT()
        try await sut.delete(id: UUID())
        let all = try await sut.fetchAll()
        #expect(all.isEmpty)
    }

    @Test("fetchAll orders by sortIndex then creation")
    func fetchAllIsOrdered() async throws {
        let sut = try makeSUT()
        var first = makeSpot(name: "B"); first.sortIndex = 1
        var second = makeSpot(name: "A"); second.sortIndex = 0

        try await sut.save(first, station: station)
        try await sut.save(second, station: station)

        let all = try await sut.fetchAll()
        #expect(all.map(\.name) == ["A", "B"])
    }
}
