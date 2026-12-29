//
//  SwiftDataOutcomeRepository.swift
//  TideWindow
//

import Foundation
import SwiftData

actor SwiftDataOutcomeRepository: ModelActor, OutcomeRepository {
    nonisolated let modelContainer: ModelContainer
    nonisolated let modelExecutor: any ModelExecutor

    init(modelContainer: ModelContainer) {
        self.modelContainer = modelContainer
        modelExecutor = BackgroundModelExecutor(modelContainer)
    }

    /// AC9: a dismissal counts. The question is "has this window been asked
    /// about", not "does an answer exist" — otherwise the prompt reappears on
    /// every foreground for a window the user already declined to rate, which
    /// is the nagging the AC exists to prevent.
    func hasResponded(windowId: UUID) async -> Bool {
        (try? existing(windowId: windowId)) .flatMap { $0 } != nil
    }

    func markDismissed(windowId: UUID) async throws {
        guard try existing(windowId: windowId) == nil else { return }
        modelContext.insert(
            PersistedWindowOutcome(
                id: UUID(), windowId: windowId, respondedAt: Date(),
                attended: false, assessmentRaw: nil, scoreAtArm: 0,
                wasDismissed: true
            )
        )
        try modelContext.save()
    }

    func save(_ outcome: WindowOutcome) async throws {
        // An answer SUPERSEDES a dismissal: the user can dismiss, reopen from
        // the window and then answer. Keeping both would double-count the
        // window in the North Star numerator.
        if let dismissal = try existing(windowId: outcome.windowId), dismissal.wasDismissed {
            modelContext.delete(dismissal)
        }
        modelContext.insert(PersistedWindowOutcome(domain: outcome))
        try modelContext.save()
    }

    /// Dismissals are excluded: they are bookkeeping about what was ASKED, not
    /// outcomes the user reported. Returning them would put `attended: false`
    /// rows the user never stated into the calibration set behind RK-14.
    func outcomes() async throws -> [WindowOutcome] {
        try modelContext
            .fetch(FetchDescriptor<PersistedWindowOutcome>())
            .filter { $0.wasDismissed == false }
            .map(\.domain)
    }

    private func existing(windowId: UUID) throws -> PersistedWindowOutcome? {
        var descriptor = FetchDescriptor<PersistedWindowOutcome>(
            predicate: #Predicate { $0.windowId == windowId }
        )
        descriptor.fetchLimit = 1
        return try modelContext.fetch(descriptor).first
    }
}
