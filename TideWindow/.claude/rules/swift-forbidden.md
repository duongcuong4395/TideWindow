---
paths:
  - "**/*.swift"
---
# Swift Forbidden Patterns — APPLY TO EVERY FILE
# ⚠️ These patterns are STRICTLY FORBIDDEN. If found → STOP and fix before continuing.

## ❌ SwiftUI API — FORBIDDEN

```swift
!force_unwrap                            // use guard let / if let / ??
DispatchQueue.main.async { }             // use await MainActor.run { }
DispatchQueue.main.asyncAfter(...)       // use Task.sleep(nanoseconds:)
@ObservableObject / @Published           // use @Observable + @State
@StateObject / @ObservedObject           // use @State (for @Observable)
NavigationView                           // use NavigationStack(path:)
foregroundColor()                        // use foregroundStyle()
cornerRadius()                           // use .clipShape(.rect(cornerRadius:))
AnyView { ... }                          // use @ViewBuilder func / Group
UIScreen.main.bounds                     // use containerRelativeFrame()
NSLocalizedString("key", comment: "")   // use String(localized:) with .xcstrings
"Hardcoded English text" in View bodies  // use String(localized:) keys
```

## ❌ Architecture — FORBIDDEN

```swift
class ViewModel { var service = ConcreteService() }  // no concrete deps
struct BigView { var body: some View { ... } }        // body > 150 lines FORBIDDEN
AppDependencies.shared inside any View                // use @Environment(AppDependencies.self)
Business logic in ViewModel (should be UseCase)       // extract to UseCase layer
ViewModel directly accessing SwiftData/Core Data       // must go through Repository
```

## ❌ Security — FORBIDDEN

```swift
UserDefaults.standard.set(token, ...)   // FORBIDDEN — use Keychain
print("Token: \(token)")               // FORBIDDEN — PII in logs
let apiKey = "sk-abc123"                // FORBIDDEN — hardcoded secrets
logger.info("User: \(email)")          // FORBIDDEN — no privacy label
```

## ❌ Performance — FORBIDDEN

```swift
var body: some View { let x = heavyComputation() }   // heavy work in body
NSCache<K,V>() // without countLimit/totalCostLimit  // unbounded cache FORBIDDEN
URLSession.shared // for auth requests                // use URLSession(configuration: .ephemeral)
```

## ❌ Localization — FORBIDDEN

```swift
NSLocalizedString("key", comment: "")   // old pattern — use String(localized:)
Text("Home")                            // hardcoded string — FORBIDDEN
Button("Save") { }                      // hardcoded string — use String(localized:)
```
