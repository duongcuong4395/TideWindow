---
paths:
  - "**/*.swift"
---
# Swift Required Patterns v24.8-OPTIMAL — APPLY TO EVERY SWIFT FILE

## Pattern 1: Protocol-First Architecture (MANDATORY — all services/repos)
```swift
protocol UserRepository {
    func fetchUser(id: UUID) async throws -> User
    func saveUser(_ user: User) async throws
}
final class UserRepositoryImpl: UserRepository { /* SwiftData impl */ }
final class MockUserRepository: UserRepository {
    var stubbedUser: User?
    func fetchUser(id: UUID) async throws -> User {
        guard let user = stubbedUser else { throw AppError.notFound }
        return user
    }
    func saveUser(_ user: User) async throws { }
}
```

## Pattern 2: Generic ViewState<T> (MANDATORY — all async screens)
```swift
enum ViewState<T: Equatable>: Equatable {
    case idle, loading, loaded(T), empty, error(AppError)
}
@Observable @MainActor
final class SomeViewModel {
    var state: ViewState<[Item]> = .idle
    private let repository: any ItemRepository
    init(repository: any ItemRepository) { self.repository = repository }
    func load(forceRefresh: Bool = false) async {
        guard forceRefresh || state == .idle || state == .empty
            || state == .error(.networkUnavailable) else { return }
        state = .loading
        do {
            let items = try await repository.fetchAll()
            state = items.isEmpty ? .empty : .loaded(items)
        } catch { state = .error(AppError(from: error)) }
    }
    func retry() async { state = .idle; await load() }
}
```

## Pattern 3: Typed Navigation — AppRoute (MANDATORY)
```swift
enum AppRoute: Hashable {
    case home
    case detail(id: UUID)
    case settings
    case onboarding(step: OnboardingStep)
}
// Use: NavigationStack(path: $router.path)
//      .navigationDestination(for: AppRoute.self)
```

## Pattern 4: Typed AppError (MANDATORY)
```swift
enum AppError: LocalizedError, Equatable {
    case networkUnavailable, requestTimeout, serverError(Int)
    case notFound, unauthorized
    case validationFailed(field: String, reason: String)
    case unknown(String)
    var errorDescription: String? { /* String(localized:) keys */ }
    var isRetryable: Bool { /* network = true, validation = false */ }
    init(from error: Error) { /* map NSError codes */ }
}
```

## Pattern 5: AppMotion — Animation Tokens (MANDATORY, GENERATED)

**Do not write this file by hand.** `UI/Theme/AppMotion.swift` is generated from
the PRD's Motion Language System (`SPRING TOKEN LIBRARY` / `DURATION TOKEN
LIBRARY` / `NAMED PRESETS`), which is what PRD motion rule **H-01** means by
"AppMotion.swift = single source of truth".

```bash
bash scripts/gen-motion-tokens.sh --prd <PRD.md> --out [AppName]/UI/Theme/AppMotion.swift
bash scripts/gen-motion-tokens.sh --prd <PRD.md> --check [AppName]/UI/Theme/AppMotion.swift   # CI
```

> **v26.1 (F-05).** Until v26.1 this Pattern hardcoded an `enum AppAnimation`
> with its own spring numbers, `ui/emotion-design/SKILL.md` hardcoded a second
> set, and `docs/workflow/PHASE_3.md` TASK_3.4 specified a third set of plain
> durations. **Four of the five spring tokens that map onto the PRD
> contradicted it** (`cardTap` 0.4/0.7 vs PRD `card` 0.35/0.80; `appear`
> 0.5/0.8 vs `navigation` 0.4/0.86; `modalSlide` 0.45/0.85 vs `modal` 0.5/0.88;
> `success` 0.6/0.5 vs 0.4/0.5), the PRD's `list` spring had no equivalent at
> all, and `AppDuration` existed nowhere. Deriving contract values by hand is
> how they drifted, so they are no longer derived by hand.

What the generator emits, and therefore what you may reference:

| Enum | Members |
|---|---|
| `AppSpring` | `navigation` `card` `button` `list` `modal` `success` |
| `AppDuration` | `instant` `fast` `standard` `deliberate` `skeleton` (`TimeInterval`) |
| `AppMotion` | `screenEnter` `screenExit` `listItemAppear` `buttonPress` `successBounce` `skeletonShimmer` `errorShake` `confettiBurst`, plus `staggerInterval` / `staggerCap` (H-05) and `respecting(_:reduceMotion:)` (H-04) |

**H-04 — reduce motion.** Use `AppMotion.respecting(_:reduceMotion:)` with the
value from `@Environment(\.accessibilityReduceMotion)`. Do **not** read
`UIAccessibility.isReduceMotionEnabled`: it is a UIKit global that SwiftUI does
not observe, so a View reading it will not re-render when the user changes the
setting — the accessibility affordance silently does nothing until the next
redraw for some unrelated reason.

## Pattern 6: HapticFeedback Utility (MANDATORY)
```swift
// File: UI/Components/Feedback/HapticFeedback.swift
struct HapticFeedback {
    static func impact(_ style: UIImpactFeedbackGenerator.FeedbackStyle = .light) {
        UIImpactFeedbackGenerator(style: style).impactOccurred()
    }
    static func notification(_ type: UINotificationFeedbackGenerator.FeedbackType) {
        UINotificationFeedbackGenerator().notificationOccurred(type)
    }
    static func selection() { UISelectionFeedbackGenerator().selectionChanged() }
}
```

## Pattern 7: PrimaryButtonStyle with Spring + Haptic (MANDATORY)
```swift
struct PrimaryButtonStyle: ButtonStyle {
    var isLoading: Bool = false
    // H-04: ButtonStyle has no View body of its own to read the environment
    // from, so the reduce-motion flag is passed in by the calling View.
    var reduceMotion: Bool = false
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline).foregroundStyle(.white)
            .frame(maxWidth: .infinity).padding(.vertical, 16)
            .background(RoundedRectangle(cornerRadius: AppTheme.radius.button)
                .fill(configuration.isPressed ? Color.accentColor.opacity(0.85) : Color.accentColor))
            .scaleEffect(configuration.isPressed ? 0.97 : 1.0)
            .animation(AppMotion.respecting(AppMotion.buttonPress, reduceMotion: reduceMotion),
                        value: configuration.isPressed)
            .overlay { if isLoading { ProgressView().tint(.white) } }
            .onChange(of: configuration.isPressed) { _, pressed in
                if pressed { HapticFeedback.impact(.light) }
            }
    }
}
```

## Pattern 8: SkeletonView — Shimmer (MANDATORY — NEVER bare ProgressView)
```swift
struct SkeletonView: View {
    @State private var phase: CGFloat = 0
    @State private var isAnimating = false
    var cornerRadius: CGFloat = 8
    var body: some View {
        RoundedRectangle(cornerRadius: cornerRadius)
            .fill(LinearGradient(stops: [
                .init(color: Color(.systemGray5), location: phase - 0.3),
                .init(color: Color(.systemGray6), location: phase),
                .init(color: Color(.systemGray5), location: phase + 0.3),
            ], startPoint: .leading, endPoint: .trailing))
            .onAppear {
                guard !isAnimating else { return }
                isAnimating = true
                withAnimation(AppMotion.skeletonShimmer) { phase = 1.3 }   // PRD: 1.60s linear loop
            }
            .onDisappear { isAnimating = false; phase = 0 } // MANDATORY: cancel animation
    }
}
```

## Pattern 9: EmptyStateView (MANDATORY — all list screens)
```swift
struct EmptyStateView: View {
    let symbol: String; let headline: String
    let body: String?; let ctaTitle: String?; let ctaAction: (() -> Void)?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion   // H-04
    @State private var appeared = false
    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: symbol).font(.system(size: 56)).foregroundStyle(.secondary)
            Text(headline).font(.title2.bold()).multilineTextAlignment(.center)
            if let body { Text(body).font(.body).foregroundStyle(.secondary) }
            if let ctaTitle, let ctaAction {
                Button(ctaTitle, action: ctaAction)
                    .buttonStyle(PrimaryButtonStyle(reduceMotion: reduceMotion))
            }
        }
        .padding(32)
        .scaleEffect(appeared ? 1 : 0.85).opacity(appeared ? 1 : 0)
        .onAppear { withAnimation(AppMotion.respecting(AppMotion.screenEnter,
                                                       reduceMotion: reduceMotion)) { appeared = true } }
    }
}
```

## Pattern 10: List Stagger Animation (MANDATORY — all ForEach lists)
```swift
ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
    ItemRowView(item: item)
        .opacity(appeared ? 1 : 0)
        .offset(y: appeared ? 0 : 20)
        .animation(
            AppMotion.respecting(AppMotion.listItemAppear, reduceMotion: reduceMotion)
                // H-05: stagger caps at 6 — items 7+ appear instantly.
                .delay(index < AppMotion.staggerCap
                       ? Double(index) * AppMotion.staggerInterval : 0),
            value: appeared
        )
}
.onAppear { appeared = true }
```

## Pattern 11: KeychainManager (MANDATORY — ALL sensitive data)
```swift
enum KeychainKey: String {
    case authToken = "com.app.authToken"
    case refreshToken = "com.app.refreshToken"
}
struct KeychainManager {
    static func save(_ value: String, for key: KeychainKey) throws { /* ... */ }
    static func load(for key: KeychainKey) throws -> String { /* ... */ }
    static func delete(for key: KeychainKey) { /* ... */ }
}
```

## Pattern 12: AppLogger — OSLog with Privacy (MANDATORY)
```swift
import OSLog
struct AppLogger {
    private static let subsystem = Bundle.main.bundleIdentifier ?? "com.app"
    static let auth    = Logger(subsystem: subsystem, category: "Auth")
    static let network = Logger(subsystem: subsystem, category: "Network")
    static let data    = Logger(subsystem: subsystem, category: "Data")
    static let ui      = Logger(subsystem: subsystem, category: "UI")
}
// ✅ AppLogger.auth.info("Login: \(userId, privacy: .private)")
// ❌ print("Token: \(token)")
```

## Pattern 13: Memory Management (MANDATORY)
```swift
Task { [weak self] in guard let self else { return }; await self.load() }
let imageCache: NSCache<NSString, UIImage> = {
    let c = NSCache<NSString, UIImage>()
    c.countLimit = 100; c.totalCostLimit = 50 * 1024 * 1024; return c
}()
.onAppear  { loadTask = Task { await viewModel.load() } }
.onDisappear { loadTask?.cancel() }
```

## Pattern 14: Battery & Background Work (MANDATORY)
```swift
NotificationCenter.default.addObserver(
    forName: UIApplication.didEnterBackgroundNotification, object: nil, queue: .main
) { _ in loadTask?.cancel(); animationTask?.cancel() }
NotificationCenter.default.addObserver(
    forName: UIApplication.didReceiveMemoryWarningNotification, object: nil, queue: .main
) { _ in imageCache.removeAllObjects() }
NotificationCenter.default.addObserver(
    forName: ProcessInfo.thermalStateDidChangeNotification, object: nil, queue: .main
) { _ in
    switch ProcessInfo.processInfo.thermalState {
    case .nominal, .fair:   resumeHeavyWork()
    case .serious, .critical: throttleHeavyWork()
    @unknown default: break
    }
}
```

## Pattern 15: @Environment Dependency Injection (MANDATORY for all Views)
```swift
@Observable @MainActor
final class AppDependencies {
    lazy var userRepository: any UserRepository = UserRepositoryImpl(modelContext: modelContext)
    private let modelContext: ModelContext
    init(modelContext: ModelContext) { self.modelContext = modelContext }
}
@main struct MyApp: App {
    @State private var deps = AppDependencies(modelContext: container.mainContext)
    var body: some Scene {
        WindowGroup { RootView().environment(deps) }
    }
}
struct UserListView: View {
    @Environment(AppDependencies.self) private var deps  // ALWAYS @Environment
    @State private var viewModel: UserListViewModel?
    var body: some View {
        content.task { viewModel = UserListViewModel(repository: deps.userRepository) }
    }
}
```

## Pattern 16: Hero Transition — matchedGeometryEffect (List→Detail)
```swift
@Namespace private var heroNamespace
ForEach(items) { item in
    NavigationLink(value: AppRoute.detail(id: item.id)) {
        ItemCard(item: item)
            .matchedGeometryEffect(id: item.id, in: heroNamespace, isSource: true)
    }
}
// Detail:
struct ItemDetailView: View {
    var namespace: Namespace.ID
    var body: some View {
        heroImage.matchedGeometryEffect(id: item.id, in: namespace, isSource: false)
    }
}
// H-04: gate on @Environment(\.accessibilityReduceMotion), NOT on the
// UIKit global — SwiftUI does not observe UIAccessibility.isReduceMotionEnabled.
// Wrap in: if !reduceMotion
```

## Pattern 17: String Catalog — .xcstrings (MANDATORY — Xcode 15+)
```swift
// ✅ Correct:
Text(String(localized: "home.welcome.title"))
Button(String(localized: "common.save.button")) { save() }

// Key naming: [feature].[element].[type]
//   "home.welcome.title"          "common.save.button"
//   "error.network.unavailable"   "onboarding.step1.headline"

// ❌ Wrong:
Text(NSLocalizedString("home.welcome.title", comment: ""))
Text("Home")  // hardcoded — FORBIDDEN
```
