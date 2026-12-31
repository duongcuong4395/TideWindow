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

    /// Brings the saved copies of stations up to the bundled index, which an
    /// app update can correct. The app reads stations from the index, but the
    /// widget has only these copies. True when any of them changed.
    func updateStations(from index: any StationIndex) async -> Bool {
        do {
            var current: [Station] = []
            for saved in try modelContext.fetch(FetchDescriptor<PersistedStation>()).map(\.domain) {
                if let station = try? await index.station(id: saved.id), station != saved { current.append(station) }
            }
            for station in current { try persistedStation(id: station.id)?.apply(station) }
            try modelContext.save()
            return current.isEmpty == false
        } catch {
            AppLogger.data.error("Saved stations could not be brought up to date")
            return false
        }
    }

    /// Upserts the station a spot binds to, so `save` can attach it.
    private func upsertStation(_ station: Station) throws -> PersistedStation {
        if let existing = try persistedStation(id: station.id) {
            existing.apply(station)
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
