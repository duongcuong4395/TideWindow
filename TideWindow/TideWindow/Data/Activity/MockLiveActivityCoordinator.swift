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

    /// ONE interleaved log, not two separate ones.
    ///
    /// AC4 is an ORDERING requirement — "A's Activity is ended `.immediate`
    /// **before** B's is requested" — and separate `started`/`ended` arrays
    /// cannot express it. With two logs, `start(B); end(A)` produces exactly the
    /// same final arrays and the same running set as the correct order, so an
    /// assertion built on them passes for the sequence that puts two countdowns
    /// on the Lock Screen at once. That was a real hole in the first version of
    /// these tests.
    enum Event: Equatable {
        case started(UUID)
        case ended(UUID, immediately: Bool)
    }

    private(set) var events: [Event] = []

    private(set) var started: [(
        windowId: UUID, spotName: String, activity: ActivityWindow,
        scoreAtArm: Int, datum: String
    )] = []
    private(set) var ended: [(windowId: UUID, immediately: Bool)] = []
    private(set) var running: [UUID] = []

    private var enabled: Bool
    private var errorToThrow: AppError?

    init(enabled: Bool = true, running: [UUID] = [], canSchedule: Bool = true) {
        self.enabled = enabled
        self.canSchedule = canSchedule
        self.running = running
    }

    var areActivitiesEnabled: Bool { enabled }

    func setEnabled(_ value: Bool) { enabled = value }
    func setError(_ error: AppError?) { errorToThrow = error }

    func start(
        windowId: UUID, spotName: String, activity: ActivityWindow,
        scoreAtArm: Int, datum: String,
        conditions: TideWindowActivityAttributes.ContentState, later: LaterStart?
    ) async throws {
        if let errorToThrow { throw errorToThrow }
        started.append((windowId, spotName, activity, scoreAtArm, datum))
        events.append(.started(windowId))
        running.removeAll { $0 == windowId }
        running.append(windowId)
        shown[windowId] = conditions
        startTimes[windowId] = later?.at ?? .distantPast
        scheduled[windowId] = later
    }

    nonisolated let canSchedule: Bool
    /// Those still waiting to start.
    private(set) var scheduled: [UUID: LaterStart] = [:]
    private var startTimes: [UUID: Date] = [:]

    func isScheduled(windowId: UUID) async -> Bool { scheduled[windowId] != nil }

    func wasShown(windowId: UUID, now: Date) async -> Bool {
        startTimes[windowId].map { $0 <= now } ?? false
    }

    /// The start time arrives.
    func beginScheduled() { scheduled = [:] }
    /// The user swipes it off the Lock Screen: no `end` from the app.
    func swipeAway(_ windowId: UUID) { running.removeAll { $0 == windowId } }

    /// What each Activity shows. One given to `init(running:)` shows nothing yet.
    private(set) var shown: [UUID: TideWindowActivityAttributes.ContentState] = [:]

    func conditions(windowId: UUID) async -> TideWindowActivityAttributes.ContentState? {
        running.contains(windowId) ? shown[windowId] ?? .init() : nil
    }

    func update(windowId: UUID, conditions: TideWindowActivityAttributes.ContentState) async {
        guard running.contains(windowId), scheduled[windowId] == nil else { return }
        shown[windowId] = conditions
    }

    func end(windowId: UUID, immediately: Bool) async {
        ended.append((windowId, immediately))
        events.append(.ended(windowId, immediately: immediately))
        running.removeAll { $0 == windowId }
        scheduled[windowId] = nil
    }

    func runningActivityWindowIds() async -> [UUID] { running }
}
