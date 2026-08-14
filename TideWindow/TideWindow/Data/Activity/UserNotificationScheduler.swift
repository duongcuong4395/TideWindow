//
//  UserNotificationScheduler.swift
//  TideWindow
//
//  R-3.2.1. The ONLY notification this app can construct.
//
//  There is deliberately no general `schedule(_:)` here and no second category.
//  §7.2 classes any additional notification type as a P0 defect rather than a
//  feature request, and AP-06 gives the reason: the user is being asked to trust
//  an alert enough to drive 40 minutes on it, and one unrequested notification
//  permanently reclassifies this app's alerts as noise.
//

import Foundation
import UserNotifications

/// The single permitted category. §21 also forbids PII in the payload, so the
/// body carries a spot NAME and nothing about where that spot is.
enum NotificationCategory {
    static let windowLead = "WINDOW_LEAD"
    /// One identifier, reused. Scheduling REPLACES rather than adds, which is
    /// what makes R-3.2.1's post-condition — at most one pending request, ever —
    /// true by construction instead of by discipline.
    static let leadRequestIdentifier = "window-lead"
}

actor UserNotificationScheduler: NotificationScheduling {

    private let center: UNUserNotificationCenter

    init(center: UNUserNotificationCenter = .current()) {
        self.center = center
    }

    /// AC5: called ONLY from inside the arm flow, after the pre-prompt sheet,
    /// and never at launch. A denial is not an error — the window still arms.
    func requestAuthorization() async -> Bool {
        do {
            return try await center.requestAuthorization(options: [.alert, .sound])
        } catch {
            AppLogger.ui.error("Notification authorization failed")
            return false
        }
    }

    var isAuthorized: Bool {
        get async {
            let settings = await center.notificationSettings()
            switch settings.authorizationStatus {
            case .authorized, .provisional, .ephemeral: return true
            case .denied, .notDetermined: return false
            @unknown default: return false
            }
        }
    }

    func scheduleLeadOnly(_ notification: LeadNotification, fireAt: Date) async throws {
        // A lead time already in the past cannot fire, and scheduling it would
        // leave a pending request that never resolves.
        guard fireAt > Date() else {
            await cancelLead()
            return
        }

        let content = UNMutableNotificationContent()
        content.title = notification.title
        content.body = notification.body
        content.categoryIdentifier = NotificationCategory.windowLead
        content.sound = .default
        // AC4: carried so the tap can deep-link to the window (§17.3). Both ids
        // are opaque; §21 forbids PII here and the coordinate never appears.
        content.userInfo = [
            Self.windowIdKey: notification.windowId.uuidString,
            Self.spotIdKey: notification.spotId.uuidString,
        ]

        let interval = max(1, fireAt.timeIntervalSinceNow)
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: interval, repeats: false)

        // REPLACE, not add. Same identifier every time.
        await cancelLead()
        try await center.add(
            UNNotificationRequest(
                identifier: NotificationCategory.leadRequestIdentifier,
                content: content,
                trigger: trigger
            )
        )
    }

    func cancelLead() async {
        center.removePendingNotificationRequests(
            withIdentifiers: [NotificationCategory.leadRequestIdentifier]
        )
    }

    static let windowIdKey = "windowId"
    static let spotIdKey = "spotId"

    func pendingRequestCount() async -> Int {
        await center.pendingNotificationRequests().count
    }
}
