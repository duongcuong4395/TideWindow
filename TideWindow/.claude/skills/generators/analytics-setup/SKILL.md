---
name: analytics-setup
description: >
  Set up a privacy-respecting, testable analytics layer (event logging,
  screen tracking, funnel events) behind a protocol so the backend (Firebase,
  TelemetryDeck, PostHog, or none) can be swapped without touching feature
  code. Use when the user asks to add analytics, track events, add crash
  reporting hooks, or measure feature usage. Added 2026-07 based on
  comparative audit vs. rshankras/claude-code-apple-skills
  (generators/analytics-setup).
---

# Analytics Setup Generator

## Principle: protocol-first (see `.claude/skills/core/protocol-first/`)
Never call a vendor SDK (Firebase, Mixpanel, TelemetryDeck...) directly from
feature code. Feature code depends on a protocol; one adapter file depends on
the vendor SDK. This keeps `App-Skeleton` swappable and testable, and makes it
trivial to add a second backend (e.g. TelemetryDeck for privacy-first EU
compliance + Firebase for the rest) later without touching Features/.

```swift
// Domain/Repositories/AnalyticsTracking.swift
protocol AnalyticsTracking: Sendable {
    func track(_ event: AnalyticsEvent)
    func screen(_ name: String)
    func identify(userID: String?) // nil = anonymize/logout
}

// Domain/Entities/AnalyticsEvent.swift
struct AnalyticsEvent: Sendable {
    let name: String
    let properties: [String: String]

    static func paywallShown(source: String) -> Self {
        .init(name: "paywall_shown", properties: ["source": source])
    }
    static func purchaseCompleted(tier: String) -> Self {
        .init(name: "purchase_completed", properties: ["tier": tier])
    }
    // Add one static factory per event — keeps event names/props out of Feature code,
    // makes every tracked event greppable and typo-proof at compile time.
}

// Core/Utilities/NoOpAnalytics.swift — default for DEBUG / previews / tests
struct NoOpAnalytics: AnalyticsTracking {
    func track(_ event: AnalyticsEvent) {
        #if DEBUG
        print("📊 [analytics] \(event.name) \(event.properties)")
        #endif
    }
    func screen(_ name: String) { }
    func identify(userID: String?) { }
}
```

```swift
// Data/Repositories/FirebaseAnalyticsAdapter.swift (only file that imports FirebaseAnalytics)
import FirebaseAnalytics

struct FirebaseAnalyticsAdapter: AnalyticsTracking {
    func track(_ event: AnalyticsEvent) {
        Analytics.logEvent(event.name, parameters: event.properties)
    }
    func screen(_ name: String) {
        Analytics.logEvent(AnalyticsEventScreenView, parameters: [
            AnalyticsParameterScreenName: name
        ])
    }
    func identify(userID: String?) {
        Analytics.setUserID(userID)
    }
}
```

## Wiring (dependency injection, no singletons)

```swift
// App/AppDependencies.swift
let analytics: AnalyticsTracking = {
    #if DEBUG
    return NoOpAnalytics()
    #else
    return FirebaseAnalyticsAdapter()
    #endif
}()
```

## Privacy checklist (App Store Review + App Privacy "nutrition label")

```
□ No PII (email, name, precise location) ever passed as an event property
□ ATT (App Tracking Transparency) prompt shown BEFORE any cross-app tracking
  SDK initializes — not before, not silently skipped
□ App Privacy details in App Store Connect match what's actually collected
  (cross-check with .claude/skills/release/asc-metadata-sync)
□ identify(userID:) called with nil on sign-out — don't leak identity across accounts
□ A NoOpAnalytics default so Previews/Tests never hit the network or a real SDK
```

## Screen tracking pattern

```swift
// UI/Modifiers/TrackedScreen.swift
struct TrackedScreenModifier: ViewModifier {
    let name: String
    @Environment(\.analytics) private var analytics
    func body(content: Content) -> some View {
        content.onAppear { analytics.screen(name) }
    }
}
extension View {
    func trackScreen(_ name: String) -> some View { modifier(TrackedScreenModifier(name: name)) }
}
```

## Notes
- Funnel/paywall events (see `paywall-generator`) should use this same
  `AnalyticsEvent` contract so `ios-monetization-ux` decisions can actually be
  measured, not just designed.
