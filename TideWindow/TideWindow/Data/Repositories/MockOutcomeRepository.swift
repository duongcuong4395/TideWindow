//
//  MockOutcomeRepository.swift
//  TideWindow
//
//  Created alongside the implementation, same commit (Phase 4 Data-layer rule).
//

import Foundation

actor MockOutcomeRepository: OutcomeRepository {
    private(set) var saved: [WindowOutcome] = []
    private(set) var dismissed: Set<UUID> = []
    var errorToThrow: AppError?

    init(saved: [WindowOutcome] = [], dismissed: Set<UUID> = []) {
        self.saved = saved
        self.dismissed = dismissed
    }

    func setError(_ error: AppError?) {
        errorToThrow = error
    }

    func hasResponded(windowId: UUID) async -> Bool {
        dismissed.contains(windowId) || saved.contains { $0.windowId == windowId }
    }

    func markDismissed(windowId: UUID) async throws {
        if let errorToThrow { throw errorToThrow }
        dismissed.insert(windowId)
    }

    func save(_ outcome: WindowOutcome) async throws {
        if let errorToThrow { throw errorToThrow }
        dismissed.remove(outcome.windowId)
        saved.removeAll { $0.windowId == outcome.windowId }
        saved.append(outcome)
    }

    func outcomes() async throws -> [WindowOutcome] {
        if let errorToThrow { throw errorToThrow }
        return saved
    }
}
