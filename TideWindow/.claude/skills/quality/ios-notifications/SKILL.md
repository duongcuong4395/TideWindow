---
name: ios-notifications
description: >
  iOS Push Notifications (APNs), rich notifications, notification grouping,
  notification extensions, and in-app notification handling. Use when implementing
  remote push notifications, local notifications, notification actions, 
  notification service extensions, or notification content extensions.
---

# iOS Notifications Expert — APNs + Local + Rich

## Architecture Decision Matrix

| Need | Solution |
|---|---|
| Simple text push | APNs + UNUserNotificationCenter |
| Images/video in push | Notification Service Extension |
| Custom UI for notification | Notification Content Extension |
| Scheduled local reminders | UNCalendarNotificationTrigger |
| Geofence notifications | UNLocationNotificationTrigger |
| Group related notifications | Notification Thread ID + Summary |
| Time-sensitive delivery | `interruptionLevel: .timeSensitive` |
| Critical alerts (medical/safety) | `.critical` + Apple entitlement |

## Core Setup

```swift
// AppDelegate / App init
import UserNotifications

class AppDelegate: NSObject, UIApplicationDelegate {
    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        UNUserNotificationCenter.current().delegate = self
        return true
    }

    func application(_ application: UIApplication,
                     didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data) {
        let token = deviceToken.map { String(format: "%02.2hhx", $0) }.joined()
        // Send token to your server — store securely
        Task { await NotificationService.shared.registerDevice(token: token) }
    }
}

extension AppDelegate: UNUserNotificationCenterDelegate {
    // Called when notification received while app in foreground
    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                 willPresent notification: UNNotification) async
    -> UNNotificationPresentationOptions {
        return [.banner, .badge, .sound, .list]
    }

    // Called when user taps notification
    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                 didReceive response: UNNotificationResponse) async {
        let userInfo = response.notification.request.content.userInfo
        await handleNotificationTap(userInfo: userInfo, actionId: response.actionIdentifier)
    }
}
```

## Permission Request (User-Friendly)
```swift
@Observable @MainActor
final class NotificationPermissionViewModel {
    var status: UNAuthorizationStatus = .notDetermined

    func requestPermission() async {
        do {
            let granted = try await UNUserNotificationCenter.current().requestAuthorization(
                options: [.alert, .badge, .sound, .providesAppNotificationSettings]
            )
            if granted {
                await MainActor.run { UIApplication.shared.registerForRemoteNotifications() }
            }
            await checkStatus()
        } catch {
            // Authorization request failed
        }
    }

    func checkStatus() async {
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        status = settings.authorizationStatus
    }
}
```

## Rich Notifications (Images/Video)

### Notification Service Extension
```swift
// File: NotificationServiceExtension/NotificationService.swift
class NotificationService: UNNotificationServiceExtension {
    var contentHandler: ((UNNotificationContent) -> Void)?
    var bestAttemptContent: UNMutableNotificationContent?

    override func didReceive(_ request: UNNotificationRequest,
                              withContentHandler contentHandler: @escaping (UNNotificationContent) -> Void) {
        self.contentHandler = contentHandler
        bestAttemptContent = (request.content.mutableCopy() as? UNMutableNotificationContent)

        guard let content = bestAttemptContent,
              let urlString = content.userInfo["image-url"] as? String,
              let url = URL(string: urlString) else {
            contentHandler(request.content); return
        }

        downloadAndAttach(url: url, to: content, completion: contentHandler)
    }

    private func downloadAndAttach(url: URL, to content: UNMutableNotificationContent,
                                    completion: @escaping (UNNotificationContent) -> Void) {
        URLSession.shared.downloadTask(with: url) { tempURL, _, error in
            defer { completion(content) }
            guard let tempURL, error == nil else { return }
            let ext = url.pathExtension.isEmpty ? "jpg" : url.pathExtension
            let dest = tempURL.deletingLastPathComponent().appendingPathComponent("attachment.\(ext)")
            try? FileManager.default.moveItem(at: tempURL, to: dest)
            if let attachment = try? UNNotificationAttachment(identifier: "image", url: dest) {
                content.attachments = [attachment]
            }
        }.resume()
    }

    override func serviceExtensionTimeWillExpire() {
        if let handler = contentHandler, let content = bestAttemptContent {
            handler(content)  // Deliver best attempt before timeout
        }
    }
}
```

## Notification Grouping
```swift
// Group related notifications by thread
let content = UNMutableNotificationContent()
content.title = "New message from Alice"
content.body = "Hey, are you free tonight?"
content.threadIdentifier = "messages-alice"  // Groups in Notification Center
content.summaryArgument = "Alice"            // "X more from Alice"

// Custom interruption level
content.interruptionLevel = .timeSensitive  // Breaks Focus modes (requires entitlement)
```

## Notification Actions (Interactive)
```swift
// Register categories on app start
func registerNotificationCategories() {
    let acceptAction = UNNotificationAction(
        identifier: "ACCEPT_ACTION",
        title: "Accept",
        options: .foreground
    )
    let declineAction = UNNotificationAction(
        identifier: "DECLINE_ACTION",
        title: "Decline",
        options: .destructive
    )
    let replyAction = UNTextInputNotificationAction(
        identifier: "REPLY_ACTION",
        title: "Reply",
        options: [],
        textInputButtonTitle: "Send",
        textInputPlaceholder: "Type a message..."
    )

    let category = UNNotificationCategory(
        identifier: "MESSAGE_CATEGORY",
        actions: [replyAction, acceptAction, declineAction],
        intentIdentifiers: [],
        options: .customDismissAction
    )
    UNUserNotificationCenter.current().setNotificationCategories([category])
}

// APNs payload must include: "category": "MESSAGE_CATEGORY"
```

## APNs Payload Best Practices
```json
{
  "aps": {
    "alert": {
      "title": "New Order",
      "subtitle": "From Alice Restaurant",
      "body": "Your order is being prepared"
    },
    "badge": 1,
    "sound": "default",
    "thread-id": "orders",
    "category": "ORDER_CATEGORY",
    "interruption-level": "time-sensitive",
    "relevance-score": 0.8
  },
  "order-id": "12345",
  "image-url": "https://cdn.example.com/food.jpg"
}
```

## Security Rules
```swift
// ❌ NEVER log push tokens
// ❌ NEVER store tokens in UserDefaults — use Keychain
// ❌ NEVER include sensitive data in notification payload
// ✅ Validate notification source server-side
// ✅ Rotate tokens when user logs out
// ✅ Use UNNotificationServiceExtension to fetch sensitive content JIT
```

## APNs Registration
Merged from the former `advanced/ios-notifications` (duplicate skill name,
consolidated 2026-07-05 — see root `CHANGELOG.md` v24.6 entry).
```swift
func application(_ application: UIApplication,
    didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data) {
    let token = deviceToken.map { String(format: "%02.2hhx", $0) }.joined()
    Task { await NotificationService.shared.registerToken(token) }
}

func application(_ application: UIApplication,
    didFailToRegisterForRemoteNotificationsWithError error: Error) {
    Logger.notifications.error("APNs registration failed: \(error.localizedDescription, privacy: .public)")
}
```

## Silent Push — Background Refresh
```swift
// Info.plist: UIBackgroundModes = [remote-notification, fetch]
// APNs payload: { "aps": { "content-available": 1 }, "data": {...} }

func application(_ application: UIApplication,
    didReceiveRemoteNotification userInfo: [AnyHashable: Any],
    fetchCompletionHandler completionHandler: @escaping (UIBackgroundFetchResult) -> Bool) {
    Task {
        do {
            try await BackgroundSyncService.shared.sync()
            completionHandler(.newData)
        } catch {
            completionHandler(.failed)
        }
    }
}
```

## Deep Linking from Notifications
```swift
func userNotificationCenter(
    _ center: UNUserNotificationCenter,
    didReceive response: UNNotificationResponse
) async {
    let userInfo = response.notification.request.content.userInfo
    if let deeplinkString = userInfo["deeplink"] as? String,
       let url = URL(string: deeplinkString) {
        await UIApplication.shared.open(url)
    }
}
```

## Testing Checklist
```
□ Permission request shows at appropriate moment (not on first launch)
□ Settings deep-link works: openURL("app-settings:")
□ Rich notifications load images on real device (not just simulator)
□ Notification actions handled in background + foreground
□ Badge count resets when app opens
□ Notifications delivered during Focus modes (if timeSensitive)
□ Notification grouping works correctly in Notification Center
□ Token properly sent to server and stored in Keychain
□ Token refreshed on app reinstall / OS upgrade
```
