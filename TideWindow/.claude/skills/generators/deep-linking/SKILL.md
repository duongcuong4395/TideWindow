---
name: deep-linking
description: >
  Generate Universal Links + custom URL scheme handling for iOS apps, with a
  NavigationPath-based router and an App Intents entry point for Siri/
  Shortcuts. Use when the user asks to add deep linking, universal links,
  "open this screen from a notification/widget/Siri", or App Intents.
  Added 2026-07 (v24.7) based on comparative audit vs.
  rshankras/claude-code-apple-skills (generators/deep-linking) — this
  framework had `quality/ios-notifications` covering the *notification* side
  of deep linking but no generator for the router that actually turns a URL
  into a navigation destination.
---

# Deep Linking Generator (Universal Links + NavigationPath + App Intents)

## When to use this vs. `ios-notifications`
- `quality/ios-notifications` → getting a URL string *out of* a push
  notification payload.
- **This skill** → turning that URL (or a widget tap, or a Siri Shortcut,
  or a plain Universal Link) *into* an actual screen the user lands on.
Notifications are one caller of this router, not the whole feature.

## Core architecture — a typed router, not string matching scattered everywhere

```swift
// Core/Navigation/DeepLink.swift
enum DeepLink: Hashable {
    case item(id: UUID)
    case category(String)
    case settings
    case paywall(source: String)

    init?(url: URL) {
        // Custom scheme: myapp://item/<uuid>  — also matches Universal Link
        // path: https://myapp.com/item/<uuid>
        let components = url.pathComponents.filter { $0 != "/" }
        switch components.first {
        case "item":
            guard components.count > 1, let id = UUID(uuidString: components[1]) else { return nil }
            self = .item(id: id)
        case "category":
            guard components.count > 1 else { return nil }
            self = .category(components[1])
        case "settings":
            self = .settings
        case "paywall":
            let source = URLComponents(url: url, resolvingAgainstBaseURL: true)?
                .queryItems?.first(where: { $0.name == "source" })?.value ?? "deeplink"
            self = .paywall(source: source)
        default:
            return nil
        }
    }
}
```

```swift
// Core/Navigation/DeepLinkRouter.swift
@Observable @MainActor
final class DeepLinkRouter {
    var path = NavigationPath()
    var presentedSheet: DeepLink?

    func handle(_ url: URL) {
        guard let link = DeepLink(url: url) else { return }
        switch link {
        case .item, .category:
            path.append(link)
        case .settings, .paywall:
            presentedSheet = link  // full-screen/sheet destinations, not pushed
        }
    }
}
```

```swift
// App entry point
struct MyApp: App {
    @State private var router = DeepLinkRouter()

    var body: some Scene {
        WindowGroup {
            NavigationStack(path: $router.path) {
                RootView()
                    .navigationDestination(for: DeepLink.self) { link in
                        switch link {
                        case .item(let id): ItemDetailView(id: id)
                        case .category(let name): CategoryView(name: name)
                        default: EmptyView()
                        }
                    }
            }
            .environment(router)
            .onOpenURL { router.handle($0) }
            .sheet(item: $router.presentedSheet) { link in
                switch link {
                case .settings: SettingsView()
                case .paywall(let source): PaywallView(source: source)
                default: EmptyView()
                }
            }
        }
    }
}
```

## Universal Links setup (required alongside the code above)
1. Associated Domains capability in Xcode → `applinks:myapp.com`
2. Host `/.well-known/apple-app-site-association` (no extension, `Content-Type: application/json`, served over HTTPS, no redirects):
```json
{
  "applinks": {
    "details": [{
      "appIDs": ["TEAMID.com.myapp.bundleid"],
      "components": [
        { "/": "/item/*", "comment": "Item detail deep link" },
        { "/": "/category/*", "comment": "Category deep link" }
      ]
    }]
  }
}
```
3. Custom URL scheme (`myapp://`) as a fallback for local testing and for
   contexts (widgets, some notification payloads) where a full HTTPS
   Universal Link is unnecessary overhead — both should resolve through the
   same `DeepLink(url:)` initializer above, don't maintain two parsers.

## App Intents entry point (Siri / Shortcuts / Spotlight)
```swift
import AppIntents

struct OpenItemIntent: AppIntent {
    static var title: LocalizedStringResource = "Open Item"
    @Parameter(title: "Item ID") var itemID: String

    @MainActor
    func perform() async throws -> some IntentResult {
        if let id = UUID(uuidString: itemID) {
            // Route through the same DeepLinkRouter singleton/environment
            AppEnvironment.shared.router.handle(URL(string: "myapp://item/\(id)")!)
        }
        return .result()
    }
}
```

## Testing
Unit-test `DeepLink(url:)` directly — it's a pure function, no simulator
needed. Cover: valid item/category/settings/paywall URLs, malformed UUIDs,
missing path components, both `https://` and `myapp://` schemes resolving to
the same case.

## Checklist
- [ ] Both custom scheme and Universal Link parse through one shared `DeepLink(url:)`, not duplicated logic
- [ ] Malformed/unknown URLs fail silently (return `nil`) rather than crashing on force-unwrap
- [ ] Deep links that should push (`item`, `category`) vs. present (`settings`, `paywall`) are visibly distinguished in the enum handling, not inferred implicitly
- [ ] `apple-app-site-association` file has no redirects and correct `Content-Type` (a common silent-failure cause)
- [ ] Paywall deep links carry a `source` so `analytics-setup`'s funnel tracking can attribute conversions correctly
