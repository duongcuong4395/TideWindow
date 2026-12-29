//
//  TidePredictionCache.swift
//  TideWindow
//
//  NOAA's published tide tables, saved on the device (R-2.4.1, §20.5).
//
//  Its own store, not a table in the main one. This is public data that can be
//  downloaded again: it does not belong in the user's iCloud, and a damaged
//  cache must not be able to take their spots down with it.
//

import Foundation
import SwiftData

/// One station's table. One row per station, because a table is always
/// replaced whole.
@Model
final class PersistedTidePredictions {
    @Attribute(.unique) var stationId: String
    var coversFrom: Date
    var coversTo: Date
    var fetchedAt: Date
    /// JSON-encoded `[TideExtreme]`.
    var extremes: Data

    init(stationId: String, coversFrom: Date, coversTo: Date, fetchedAt: Date, extremes: Data) {
        self.stationId = stationId
        self.coversFrom = coversFrom
        self.coversTo = coversTo
        self.fetchedAt = fetchedAt
        self.extremes = extremes
    }
}

struct SavedTidePredictions: Sendable {
    let coverage: DateInterval
    let fetchedAt: Date
    let extremes: [TideExtreme]
}

actor TidePredictionCache: ModelActor {
    nonisolated let modelContainer: ModelContainer
    nonisolated let modelExecutor: any ModelExecutor

    init(modelContainer: ModelContainer) {
        self.modelContainer = modelContainer
        modelExecutor = BackgroundModelExecutor(modelContainer)
    }

    /// Tables that ended this long ago belong to stations no spot uses (R-4.2.2).
    static let retention: TimeInterval = 7 * 86_400

    /// Shared with `AccessPointCache`: every store opened adds to launch time.
    static func makeContainer(inMemory: Bool = false) throws -> ModelContainer {
        let schema = Schema([PersistedTidePredictions.self, PersistedAccessPoints.self])
        // Named, or it would open the same default file as the main store.
        let configuration = ModelConfiguration(
            "TideCache", schema: schema,
            isStoredInMemoryOnly: inMemory, cloudKitDatabase: .none
        )
        return try ModelContainer(for: schema, configurations: [configuration])
    }

    func predictions(stationId: String) throws -> SavedTidePredictions? {
        guard let row = try row(stationId: stationId) else { return nil }
        return SavedTidePredictions(
            coverage: DateInterval(start: row.coversFrom, end: row.coversTo),
            fetchedAt: row.fetchedAt,
            extremes: try JSONDecoder().decode([TideExtreme].self, from: row.extremes)
        )
    }

    func save(_ predictions: SavedTidePredictions, stationId: String) throws {
        let cutoff = predictions.fetchedAt.addingTimeInterval(-Self.retention)
        try modelContext.delete(
            model: PersistedTidePredictions.self, where: #Predicate { $0.coversTo < cutoff }
        )

        let data = try JSONEncoder().encode(predictions.extremes)
        if let row = try row(stationId: stationId) {
            row.coversFrom = predictions.coverage.start
            row.coversTo = predictions.coverage.end
            row.fetchedAt = predictions.fetchedAt
            row.extremes = data
        } else {
            modelContext.insert(PersistedTidePredictions(
                stationId: stationId,
                coversFrom: predictions.coverage.start, coversTo: predictions.coverage.end,
                fetchedAt: predictions.fetchedAt, extremes: data
            ))
        }
        try modelContext.save()
    }

    private func row(stationId: String) throws -> PersistedTidePredictions? {
        var descriptor = FetchDescriptor<PersistedTidePredictions>(
            predicate: #Predicate { $0.stationId == stationId }
        )
        descriptor.fetchLimit = 1
        return try modelContext.fetch(descriptor).first
    }
}
