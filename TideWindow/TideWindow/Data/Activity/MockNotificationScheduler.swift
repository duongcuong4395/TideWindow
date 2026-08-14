//
//  MockNotificationScheduler.swift
//  TideWindow
//
//  Created alongside the implementation, same commit (Phase 4 Data-layer rule).
//

import Foundation

actor MockNotificationScheduler: NotificationScheduling {
    private(set) var scheduled: [(notification: LeadNotification, fireAt: Date)] = []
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
    func scheduleLeadOnly(_ notification: LeadNotification, fireAt: Date) async throws {
        if let errorToThrow { throw errorToThrow }
        // REPLACES. Mirrors the real scheduler, where a single reused
        // identifier makes R-3.2.1's "at most one pending request, ever" true
        // by construction. A mock that appended would let AC1 pass here and
        // fail on a device.
        scheduled = [(notification, fireAt)]
    }

    func cancelLead() async {
        cancelCount += 1
        scheduled = []
    }

    func pendingRequestCount() async -> Int { scheduled.count }
}
