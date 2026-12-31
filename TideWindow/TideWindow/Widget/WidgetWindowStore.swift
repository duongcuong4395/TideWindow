//
//  WidgetWindowStore.swift
//  TideWindow
//
//  E03-F02 §24.2 — the App Group read side. In the APP target and compiled into
//  the extension, so that what it leaves out can be tested.
//
//  "No network at render time" (AC1) is not a performance nicety: a widget
//  timeline is built by the system at moments the app does not control and may
//  not be running for. Everything here comes off disk.
//

import Foundation
import SwiftData

/// The timeline's data, behind a protocol so `WindowTimeline` can be tested
/// without a store and so the provider has something to inject in previews.
protocol WidgetWindowSource: Sendable {
    /// Returns every candidate window with the spot name and time zone the
    /// ranking needs, plus whether the user has any spots at all (AC2).
    func load() throws -> (windows: [RankedWindow], hasSpots: Bool)
}

struct SharedStoreWindowSource: WidgetWindowSource {

    func load() throws -> (windows: [RankedWindow], hasSpots: Bool) {
        guard let container = try Self.container() else {
            // The App Group is unreachable. Reporting "no spots" here would
            // render AC2's "Add a spot" to a user who has ten — telling them to
            // fix a problem they do not have, while hiding the one they do.
            throw WidgetStoreError.sharedStoreUnavailable
        }
        return try Self.read(ModelContext(container))
    }

    static func read(_ context: ModelContext) throws -> (windows: [RankedWindow], hasSpots: Bool) {
        let spots = try context.fetch(FetchDescriptor<PersistedSpot>())
        let active = spots.filter { $0.statusRaw == SpotStatus.active.rawValue }
        guard active.isEmpty == false else { return ([], false) }

        let persisted = try context.fetch(FetchDescriptor<PersistedTideWindow>())
        let spotsById = Dictionary(active.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })

        let windows: [RankedWindow] = persisted.compactMap { row -> RankedWindow? in
            // Scored before the spot was last edited: these may be another
            // station's tides. The Windows list leaves them out as well.
            guard let spot = spotsById[row.spotId], row.scoredAt >= spot.updatedAt else { return nil }
            // R-2.3.1's day grouping is in the SPOT'S STATION zone. A spot with
            // no bound station has no zone to group by, and GMT is the ranking
            // type's own documented default rather than the device's — the
            // device's zone would file a Maine window under a California day.
            let zone = spot.station?.timeZoneIdentifier ?? "GMT"
            return RankedWindow(
                window: row.domain, spotName: spot.name, timeZoneIdentifier: zone
            )
        }
        return (windows, true)
    }

    /// Read-only, and CloudKit is OFF.
    ///
    /// An extension is memory-capped and woken on the system's schedule; giving
    /// it a syncing container would have it negotiating with CloudKit during a
    /// timeline build it has milliseconds for. The app is the writer — the
    /// widget only ever reads what the app has already committed.
    static func container() throws -> ModelContainer? {
        guard let url = AppDatabase.appGroupURL else { return nil }
        let configuration = ModelConfiguration(
            schema: AppDatabase.schema,
            url: url.appending(path: "TideWindow.store"),
            allowsSave: false,
            cloudKitDatabase: .none
        )
        return try ModelContainer(for: AppDatabase.schema, configurations: [configuration])
    }
}

enum WidgetStoreError: Error {
    case sharedStoreUnavailable
}
