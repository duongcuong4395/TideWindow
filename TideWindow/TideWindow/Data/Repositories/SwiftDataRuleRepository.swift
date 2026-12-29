//
//  SwiftDataRuleRepository.swift
//  TideWindow
//
//  The real `RuleRepository`. A model actor for the same reason as
//  SwiftDataSpotRepository: the R-2.4.1 fan-out calls this from a TaskGroup, so
//  store work must not run on the main actor.
//

import Foundation
import SwiftData

actor SwiftDataRuleRepository: ModelActor, RuleRepository {
    nonisolated let modelContainer: ModelContainer
    nonisolated let modelExecutor: any ModelExecutor

    init(modelContainer: ModelContainer) {
        self.modelContainer = modelContainer
        modelExecutor = BackgroundModelExecutor(modelContainer)
    }

    func rule(forSpot spotId: UUID) async throws -> WindowRule? {
        try persistedRule(forSpot: spotId)?.domain
    }

    /// One fetch, not one per spot. At 9 spots the difference is invisible; at
    /// the Pro tier's unlimited spots, N round-trips inside a 6 s deadline is
    /// the budget spent on the store instead of on the two APIs.
    func allRules() async throws -> [UUID: WindowRule] {
        let rules = try modelContext.fetch(FetchDescriptor<PersistedRule>())
        return Dictionary(rules.map { ($0.spotId, $0.domain) }) { first, _ in
            // A spot with two rules is a bug, not a feature. Keeping the first
            // is arbitrary but deterministic — the alternative, crashing on a
            // duplicate, would take the whole ranked list down.
            first
        }
    }

    func save(_ rule: WindowRule, forSpot spotId: UUID) async throws {
        // Replace rather than accumulate: a spot has exactly one rule, so
        // re-saving must not leave the previous one orphaned in the store where
        // `allRules()` could pick it instead.
        if let existing = try persistedRule(forSpot: spotId) {
            modelContext.delete(existing)
        }
        modelContext.insert(PersistedRule(domain: rule, spotId: spotId))
        try modelContext.save()
    }

    func delete(forSpot spotId: UUID) async throws {
        guard let existing = try persistedRule(forSpot: spotId) else { return }
        modelContext.delete(existing)
        try modelContext.save()
    }

    private func persistedRule(forSpot spotId: UUID) throws -> PersistedRule? {
        var descriptor = FetchDescriptor<PersistedRule>(
            predicate: #Predicate { $0.spotId == spotId }
        )
        descriptor.fetchLimit = 1
        return try modelContext.fetch(descriptor).first
    }
}
