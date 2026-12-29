//
//  SwiftDataSpotRepository.swift
//  TideWindow
//
//  The real `SpotRepository`. Completes the Phase 4 Data-layer gate for spots —
//  until this existed the app bound to `MockSpotRepository` and nothing survived
//  a launch.
//
//  `BackgroundModelExecutor` gives it its own ModelContext on its own queue, so SwiftData
//  work never runs on the main actor and the repository stays callable from the
//  `TaskGroup` fan-out in R-2.4.1.
//

import Foundation
import SwiftData

actor SwiftDataSpotRepository: ModelActor, SpotRepository {
    nonisolated let modelContainer: ModelContainer
    nonisolated let modelExecutor: any ModelExecutor

    init(modelContainer: ModelContainer) {
        self.modelContainer = modelContainer
        modelExecutor = BackgroundModelExecutor(modelContainer)
    }

    func fetchAll() async throws -> [Spot] {
        let descriptor = FetchDescriptor<PersistedSpot>(
            sortBy: [SortDescriptor(\.sortIndex), SortDescriptor(\.createdAt)]
        )
        return try modelContext.fetch(descriptor).map(\.domain)
    }

    func fetch(id: UUID) async throws -> Spot {
        guard let persisted = try persistedSpot(id: id) else {
            throw AppError.validationFailed(field: "spot.id", reason: "not found")
        }
        return persisted.domain
    }

    func save(_ spot: Spot, station: Station?) async throws {
        // Stations originate in the BUNDLED index, not in the store, so the
        // binding has to be materialised here. Looking it up by id alone would
        // find nothing and persist a bound spot as unbound.
        let persistedStation = try station.map { try upsertStation($0) }

        if let existing = try persistedSpot(id: spot.id) {
            existing.apply(spot)
            existing.station = persistedStation
        } else {
            modelContext.insert(PersistedSpot(domain: spot, station: persistedStation))
        }

        try modelContext.save()
    }

    func delete(id: UUID) async throws {
        guard let persisted = try persistedSpot(id: id) else { return }
        modelContext.delete(persisted)
        try modelContext.save()
    }

    /// R-4.1.3: a downgrade ARCHIVES and never deletes. Zero user-authored data
    /// is destroyed by losing a subscription; re-subscribing restores access
    /// with nothing to re-enter.
    func archive(id: UUID) async throws {
        guard let persisted = try persistedSpot(id: id) else { return }
        persisted.statusRaw = SpotStatus.archived.rawValue
        persisted.updatedAt = Date()
        try modelContext.save()
    }

    func restore(id: UUID) async throws {
        guard let persisted = try persistedSpot(id: id),
              persisted.statusRaw == SpotStatus.archived.rawValue
        else { return }
        persisted.statusRaw = SpotStatus.active.rawValue
        persisted.updatedAt = Date()
        try modelContext.save()
    }

    /// Upserts the station a spot binds to, so `save` can attach it. The station
    /// index is a read-only bundled snapshot, so this is the only place station
    /// rows are written.
    private func upsertStation(_ station: Station) throws -> PersistedStation {
        if let existing = try persistedStation(id: station.id) {
            return existing
        }
        let created = PersistedStation(domain: station)
        modelContext.insert(created)
        return created
    }

    // MARK: - Lookups

    private func persistedSpot(id: UUID) throws -> PersistedSpot? {
        var descriptor = FetchDescriptor<PersistedSpot>(
            predicate: #Predicate { $0.id == id }
        )
        descriptor.fetchLimit = 1
        return try modelContext.fetch(descriptor).first
    }

    private func persistedStation(id: String) throws -> PersistedStation? {
        var descriptor = FetchDescriptor<PersistedStation>(
            predicate: #Predicate { $0.id == id }
        )
        descriptor.fetchLimit = 1
        return try modelContext.fetch(descriptor).first
    }
}
