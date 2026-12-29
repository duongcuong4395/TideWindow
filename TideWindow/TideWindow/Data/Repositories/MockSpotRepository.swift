//
//  MockSpotRepository.swift
//  TideWindow
//
//  In-memory `SpotRepository`, and a `MockEntitlementService` alongside it.
//
//  `SwiftDataSpotRepository` is NOT here yet: it needs the `@Model` persistence
//  layer and a `ModelContainer`, which is its own unit of work. This mock is
//  what F-001's ViewModel and tests bind to; the Phase 4 Data-layer gate
//  (protocol count == impl count == mock count) is satisfied for the real
//  implementation when that layer lands, and CHECKPOINT.md records it as
//  outstanding rather than implying it exists.
//

import Foundation

actor MockSpotRepository: SpotRepository {
    private(set) var spots: [Spot]

    /// Counts writes so E01-F01 AC4 can assert that a double-tap produces
    /// exactly ONE row, not merely that the list looks right afterwards.
    private(set) var saveCallCount = 0
    var errorToThrow: AppError?

    /// Actors cannot have their state mutated from outside, so failure
    /// injection needs an isolated setter rather than a bare `var`.
    func setError(_ error: AppError?) {
        errorToThrow = error
    }

    init(spots: [Spot] = []) {
        self.spots = spots
    }

    func fetchAll() async throws -> [Spot] {
        if let errorToThrow { throw errorToThrow }
        return spots
    }

    func fetch(id: UUID) async throws -> Spot {
        if let errorToThrow { throw errorToThrow }
        guard let match = spots.first(where: { $0.id == id }) else {
            throw AppError.validationFailed(field: "spot.id", reason: "not found")
        }
        return match
    }

    private(set) var savedStations: [String: Station] = [:]

    func save(_ spot: Spot, station: Station?) async throws {
        if let errorToThrow { throw errorToThrow }
        saveCallCount += 1
        if let station { savedStations[station.id] = station }
        if let index = spots.firstIndex(where: { $0.id == spot.id }) {
            spots[index] = spot
        } else {
            spots.append(spot)
        }
    }

    func delete(id: UUID) async throws {
        if let errorToThrow { throw errorToThrow }
        spots.removeAll { $0.id == id }
    }

    /// R-4.1.3: archive, never delete. A downgrade must destroy no user data.
    func archive(id: UUID) async throws {
        if let errorToThrow { throw errorToThrow }
        guard let index = spots.firstIndex(where: { $0.id == id }) else { return }
        spots[index].status = .archived
    }

    func restore(id: UUID) async throws {
        if let errorToThrow { throw errorToThrow }
        guard let index = spots.firstIndex(where: { $0.id == id && $0.status == .archived }) else { return }
        spots[index].status = .active
    }
}

struct MockEntitlementService: EntitlementService {
    var entitlement: Entitlement = .free

    func current() async -> Entitlement { entitlement }
}
