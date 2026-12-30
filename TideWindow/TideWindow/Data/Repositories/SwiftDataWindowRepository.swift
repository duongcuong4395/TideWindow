//
//  SwiftDataWindowRepository.swift
//  TideWindow
//

import Foundation
import SwiftData

actor SwiftDataWindowRepository: ModelActor, WindowRepository {
    nonisolated let modelContainer: ModelContainer
    nonisolated let modelExecutor: any ModelExecutor

    init(modelContainer: ModelContainer) {
        self.modelContainer = modelContainer
        modelExecutor = BackgroundModelExecutor(modelContainer)
    }

    /// Matched on the DERIVED IDENTITY — spot plus start plus end — not on the
    /// UUID. R-2.1.1 recomputes windows from the extremes on every refresh and
    /// mints a fresh UUID each time, so matching on id would insert a duplicate
    /// row per refresh and orphan the previous one. Anything holding a window id
    /// across time — a deep link, an armed Live Activity, a `WindowOutcome` —
    /// would be pointing at a row nothing renders any more.
    ///
    /// The stored id and STATUS win: a window the user armed stays armed
    /// through a background refresh that re-derives it identically.
    @discardableResult
    func upsert(_ windows: [TideWindow], forSpot spotId: UUID) async throws -> [TideWindow] {
        let stored = try modelContext.fetch(
            FetchDescriptor<PersistedTideWindow>(
                predicate: #Predicate { $0.spotId == spotId }
            )
        )
        var byIdentity = Dictionary(
            stored.map { (Self.identity(spotId: $0.spotId, start: $0.startAt, end: $0.endAt), $0) },
            uniquingKeysWith: { first, _ in first }
        )

        var result: [TideWindow] = []
        var seen: Set<String> = []

        for window in windows {
            let key = Self.identity(spotId: spotId, start: window.startAt, end: window.endAt)
            seen.insert(key)

            if let existing = byIdentity[key] {
                // Keep the row's own id and status; take everything the
                // re-derivation actually recomputed.
                let preservedStatus = existing.statusRaw
                existing.apply(window)
                existing.statusRaw = preservedStatus
                existing.spotId = spotId
                result.append(existing.domain)
            } else {
                let created = PersistedTideWindow(domain: window)
                created.spotId = spotId
                modelContext.insert(created)
                byIdentity[key] = created
                result.append(created.domain)
            }
        }

        // A window that no longer derives has had its tide predictions change
        // underneath it. Terminal and committed rows are KEPT — an outcome or a
        // running Activity still references them (§9.2 `voided`).
        for (key, row) in byIdentity where seen.contains(key) == false {
            let status = WindowStatus(rawValue: row.statusRaw) ?? .derived
            switch status {
            case .derived, .scored, .expired:
                modelContext.delete(row)
            case .armed, .running:
                row.statusRaw = WindowStatus.voided.rawValue
            case .completed, .voided:
                break
            }
        }

        try modelContext.save()
        return result
    }

    func window(id: UUID) async throws -> TideWindow? {
        var descriptor = FetchDescriptor<PersistedTideWindow>(
            predicate: #Predicate { $0.id == id }
        )
        descriptor.fetchLimit = 1
        return try modelContext.fetch(descriptor).first?.domain
    }

    func windows(forSpot spotId: UUID) async throws -> [TideWindow] {
        try modelContext.fetch(
            FetchDescriptor<PersistedTideWindow>(
                predicate: #Predicate { $0.spotId == spotId },
                sortBy: [SortDescriptor(\.startAt)]
            )
        ).map(\.domain)
    }

    func armedWindow() async throws -> TideWindow? {
        let armed = WindowStatus.armed.rawValue
        let running = WindowStatus.running.rawValue
        var descriptor = FetchDescriptor<PersistedTideWindow>(
            predicate: #Predicate { $0.statusRaw == armed || $0.statusRaw == running }
        )
        descriptor.fetchLimit = 1
        return try modelContext.fetch(descriptor).first?.domain
    }

    func lastCompletedWindow() async throws -> TideWindow? {
        let completed = WindowStatus.completed.rawValue
        var descriptor = FetchDescriptor<PersistedTideWindow>(
            predicate: #Predicate { $0.statusRaw == completed },
            sortBy: [SortDescriptor(\.endAt, order: .reverse)]
        )
        descriptor.fetchLimit = 1
        return try modelContext.fetch(descriptor).first?.domain
    }

    func setStatus(_ status: WindowStatus, forWindow windowId: UUID) async throws {
        var descriptor = FetchDescriptor<PersistedTideWindow>(
            predicate: #Predicate { $0.id == windowId }
        )
        descriptor.fetchLimit = 1
        guard let row = try modelContext.fetch(descriptor).first else { return }
        if status == .armed { row.scoreAtArm = row.score }
        row.statusRaw = status.rawValue
        try modelContext.save()
    }

    /// R-4.2.2. Age alone is not a reason to purge — an armed window a week out
    /// is not stale — so only TERMINAL rows are eligible.
    func purgeTerminal(olderThan cutoff: Date) async throws {
        let terminal = Set([
            WindowStatus.completed.rawValue,
            WindowStatus.expired.rawValue,
            WindowStatus.voided.rawValue,
        ])
        let rows = try modelContext.fetch(
            FetchDescriptor<PersistedTideWindow>(
                predicate: #Predicate { $0.endAt < cutoff }
            )
        )
        for row in rows where terminal.contains(row.statusRaw) {
            modelContext.delete(row)
        }
        try modelContext.save()
    }

    /// Start and end to whole seconds: derivation arithmetic can differ in the
    /// sub-second bits between runs, and a key that changes on rounding noise
    /// would defeat the whole point of matching on identity.
    static func identity(spotId: UUID, start: Date, end: Date) -> String {
        "\(spotId.uuidString)|\(Int(start.timeIntervalSince1970.rounded()))|\(Int(end.timeIntervalSince1970.rounded()))"
    }
}
