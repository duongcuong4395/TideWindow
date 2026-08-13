//
//  MockNotificationScheduler.swift
//  TideWindow
//
//  Created alongside the implementation, same commit (Phase 4 Data-layer rule).
//

import Foundation

actor MockNotificationScheduler: NotificationScheduling {
    private(set) var scheduled: [(windowId: UUID, spotName: String, fireAt: Date)] = []
    private(set) var cancelCount = 0
    private(set) var authorizationRequestCount = 0

    private var authorized: Bool
    private var grantOnRequest: Bool
    private var errorToThrow: AppError?

    init(authorized: Bool = false, grantOnRequest: Bool = true) {
        self.authorized = authorized
        self.grantOnRequest = grantOnRequest
    }

    var isAuthorized: Bool { authorized }

    func setGrantOnRequest(_ value: Bool) { grantOnRequest = value }
    func setError(_ error: AppError?) { errorToThrow = error }

    func requestAuthorization() async -> Bool {
        authorizationRequestCount += 1
        authorized = grantOnRequest
        return authorized
    }

    /// Mirrors the real scheduler's post-condition: scheduling REPLACES, so the
    /// pending count can never exceed 1 (R-3.2.1).
    func scheduleLeadOnly(windowId: UUID, spotName: String, fireAt: Date) async throws {
        if let errorToThrow { throw errorToThrow }
        scheduled = [(windowId, spotName, fireAt)]
    }

    func cancelLead() async {
        cancelCount += 1
        scheduled = []
    }

    func pendingRequestCount() async -> Int { scheduled.count }
}
