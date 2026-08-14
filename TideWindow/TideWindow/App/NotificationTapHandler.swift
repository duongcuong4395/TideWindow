//
//  NotificationTapHandler.swift
//  TideWindow
//
//  E03-F03 AC4 — "tapping routes to `.spotDetail(spotId:focusWindow:)`".
//
//  The tap is converted into `tidewindow://window/{uuid}` and fed through the
//  SAME `DeepLink` path the widget and the Live Activity already use, rather
//  than navigating directly.
//
//  That matters for one specific reason: `DeepLink` returns
//  `.needsWindowLookup` for a window URL, because resolving a WINDOW id to the
//  SPOT that owns it needs the store. A handler that navigated on its own would
//  have to repeat that lookup — and the first version of this app's deep-link
//  code got exactly that wrong, putting a window's UUID in the `spotId` slot
//  and producing a dead link observable only in production.
//

import Foundation
import UserNotifications

/// Extracted from the delegate so AC4 is testable without a
/// `UNNotificationResponse`, which cannot be constructed outside the system.
enum NotificationTapHandler {

    /// - Returns: the URL to hand to `DeepLink`, or nil if the payload is not
    ///   one of ours.
    ///
    /// Takes the id as a String rather than the whole `userInfo`: that
    /// dictionary is `[AnyHashable: Any]` and cannot cross an isolation
    /// boundary under complete concurrency checking.
    static func url(windowIdString raw: String) -> URL? {
        guard let windowId = UUID(uuidString: raw) else { return nil }
        return URL(string: "tidewindow://window/\(windowId.uuidString)")
    }

    /// A stale notification names a window that has since been purged
    /// (R-4.2.2's 30-day sweep) or voided. `DeepLink` already answers that with
    /// `ifMissing`, so the tap lands somewhere real instead of a dead end.
    static func resolution(
        windowIdString raw: String,
        hasCompletedOnboarding: Bool
    ) -> DeepLink.Resolution? {
        guard let url = url(windowIdString: raw) else { return nil }
        return DeepLink.resolve(url, hasCompletedOnboarding: hasCompletedOnboarding)
    }
}

/// Bridges `UNUserNotificationCenter` into the app's own routing.
///
/// `@MainActor` because it hands the resolution to the router, which is
/// `@MainActor` — and `userNotificationCenter(_:didReceive:)` is called on an
/// arbitrary queue.
@MainActor
final class NotificationDelegate: NSObject, UNUserNotificationCenterDelegate {

    /// Set by the app on launch. A closure rather than a router reference so
    /// this file does not need to know how navigation works.
    var onResolution: ((DeepLink.Resolution) -> Void)?

    /// Whether onboarding is complete, read at tap time — a notification can
    /// arrive before it is.
    var hasCompletedOnboarding: () -> Bool = { true }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse
    ) async {
        // The id is extracted to a `Sendable` String on THIS side of the actor
        // hop. `userInfo` is `[AnyHashable: Any]`, which cannot cross an
        // isolation boundary under complete concurrency checking — and the only
        // value we need out of it is a UUID string.
        let raw = response.notification.request.content
            .userInfo[UserNotificationScheduler.windowIdKey] as? String

        await MainActor.run {
            guard let raw,
                  let resolution = NotificationTapHandler.resolution(
                      windowIdString: raw,
                      hasCompletedOnboarding: self.hasCompletedOnboarding()
                  )
            else { return }
            self.onResolution?(resolution)
        }
    }

    /// A lead notification that fires while the app is OPEN still shows. The
    /// user armed this window specifically to be told when to leave, and
    /// suppressing it because they happen to be looking at a different screen
    /// is the app deciding it knows better.
    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .sound]
    }
}
