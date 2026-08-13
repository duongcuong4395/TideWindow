//
//  MockLiveActivityCoordinator.swift
//  TideWindow
//
//  Created alongside the implementation, same commit (Phase 4 Data-layer rule).
//
//  This mock is not a convenience — it is the ONLY way the arm flow is testable.
//  ActivityKit is unavailable in a unit test process, so every assertion about
//  R-3.1.1's post-condition ("exactly one Activity exists") would otherwise be
//  INCONCLUSIVE forever.
//

import Foundation

actor MockLiveActivityCoordinator: LiveActivityCoordinating {
    private(set) var started: [(windowId: UUID, spotName: String, activity: ActivityWindow)] = []
    private(set) var ended: [(windowId: UUID, immediately: Bool)] = []
    private(set) var running: [UUID] = []

    private var enabled: Bool
    private var errorToThrow: AppError?

    init(enabled: Bool = true, running: [UUID] = []) {
        self.enabled = enabled
        self.running = running
    }

    var areActivitiesEnabled: Bool { enabled }

    func setEnabled(_ value: Bool) { enabled = value }
    func setError(_ error: AppError?) { errorToThrow = error }

    func start(windowId: UUID, spotName: String, activity: ActivityWindow) async throws {
        if let errorToThrow { throw errorToThrow }
        started.append((windowId, spotName, activity))
        running.append(windowId)
    }

    func end(windowId: UUID, immediately: Bool) async {
        ended.append((windowId, immediately))
        running.removeAll { $0 == windowId }
    }

    func runningActivityWindowIds() async -> [UUID] { running }
}
