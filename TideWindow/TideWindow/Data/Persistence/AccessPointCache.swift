//
//  AccessPointCache.swift
//  TideWindow
//
//  What OpenStreetMap answered for each spot, saved on the device (R-4.2.2).
//  Kept beside the tide tables, for the reasons given there.
//

import Foundation
import SwiftData

/// One row per spot, replaced whole. When deleting a spot becomes possible,
/// its row has to go with it: the coordinates are the spot's own (§20.2).
@Model
final class PersistedAccessPoints {
    @Attribute(.unique) var spotId: UUID
    var latitude: Double
    var longitude: Double
    var fetchedAt: Date
    /// JSON-encoded `[AccessPoint]`. Empty when nothing is mapped there.
    var points: Data

    init(spotId: UUID, latitude: Double, longitude: Double, fetchedAt: Date, points: Data) {
        self.spotId = spotId
        self.latitude = latitude
        self.longitude = longitude
        self.fetchedAt = fetchedAt
        self.points = points
    }
}

struct SavedAccessPoints: Sendable {
    let fetchedAt: Date
    let points: [AccessPoint]
}

actor AccessPointCache: ModelActor {
    nonisolated let modelContainer: ModelContainer
    nonisolated let modelExecutor: any ModelExecutor

    init(modelContainer: ModelContainer) {
        self.modelContainer = modelContainer
        modelExecutor = BackgroundModelExecutor(modelContainer)
    }

    /// Nil when nothing is saved, or when the spot has moved since.
    func points(for spot: Spot) throws -> SavedAccessPoints? {
        guard let row = try row(spotId: spot.id),
              row.latitude == spot.latitude, row.longitude == spot.longitude
        else { return nil }
        return SavedAccessPoints(
            fetchedAt: row.fetchedAt,
            points: try JSONDecoder().decode([AccessPoint].self, from: row.points)
        )
    }

    func save(_ points: [AccessPoint], for spot: Spot, fetchedAt: Date) throws {
        let data = try JSONEncoder().encode(points)
        if let row = try row(spotId: spot.id) {
            row.latitude = spot.latitude
            row.longitude = spot.longitude
            row.fetchedAt = fetchedAt
            row.points = data
        } else {
            modelContext.insert(PersistedAccessPoints(
                spotId: spot.id, latitude: spot.latitude, longitude: spot.longitude,
                fetchedAt: fetchedAt, points: data
            ))
        }
        try modelContext.save()
    }

    private func row(spotId: UUID) throws -> PersistedAccessPoints? {
        var descriptor = FetchDescriptor<PersistedAccessPoints>(
            predicate: #Predicate { $0.spotId == spotId }
        )
        descriptor.fetchLimit = 1
        return try modelContext.fetch(descriptor).first
    }
}
