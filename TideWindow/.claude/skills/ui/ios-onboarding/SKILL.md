---
name: ios-onboarding
description: >
  iOS app onboarding flows, first-run experiences, empty states, and progressive
  disclosure patterns. Use when building welcome screens, feature introductions,
  permission request flows, account creation journeys, or any first-time user
  experience. Covers both pre-auth onboarding and post-auth empty states.
---

# iOS Onboarding & First-Run Experience

## Onboarding Types — When to Use Each

| Type | Use when | Pattern |
|---|---|---|
| **Value Proposition** | Complex app, unclear benefit | 3-5 slides with illustrations |
| **Progressive Disclosure** | Simple app, features reveal over time | Contextual tooltips on first use |
| **Permission-First** | App requires critical permissions | Explain → request → confirm |
| **Setup Wizard** | App needs configuration to work | Step-by-step with progress |
| **Empty State** | Post-login, no data yet | Illustration + CTA |
| **Feature Spotlight** | New feature added to existing app | Overlay highlight |

## Core Architecture Pattern

```swift
// Onboarding state persisted (NOT UserDefaults — use @AppStorage for non-sensitive)
@AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false
@AppStorage("onboardingVersion") private var onboardingVersion = 0

// Show onboarding when needed
struct RootView: View {
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false

    var body: some View {
        if !hasCompletedOnboarding {
            OnboardingFlow(onComplete: { hasCompletedOnboarding = true })
        } else {
            MainTabView()
        }
    }
}
```

## Value Proposition Onboarding
```swift
struct OnboardingFlow: View {
    let onComplete: () -> Void
    @State private var currentPage = 0

    let pages: [OnboardingPage] = [
        OnboardingPage(
            image: "onboarding-1",
            title: String(localized: "onboarding.page1.title"),
            subtitle: String(localized: "onboarding.page1.subtitle"),
            accent: .blue
        ),
        OnboardingPage(image: "onboarding-2", title: "...", subtitle: "...", accent: .purple),
        OnboardingPage(image: "onboarding-3", title: "...", subtitle: "...", accent: .green),
    ]

    var body: some View {
        ZStack(alignment: .bottom) {
            TabView(selection: $currentPage) {
                ForEach(pages.indices, id: \.self) { idx in
                    OnboardingPageView(page: pages[idx])
                        .tag(idx)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .animation(.easeInOut, value: currentPage)

            VStack(spacing: 20) {
                // Custom page indicator
                HStack(spacing: 8) {
                    ForEach(pages.indices, id: \.self) { idx in
                        Capsule()
                            .fill(idx == currentPage ? Color.primary : Color.secondary.opacity(0.3))
                            .frame(width: idx == currentPage ? 24 : 8, height: 8)
                            .animation(.spring(response: 0.3), value: currentPage)
                    }
                }

                // Action button
                Button(action: advance) {
                    Text(isLastPage ? "Get Started" : "Continue")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(PrimaryButtonStyle())
                .padding(.horizontal)

                if !isLastPage {
                    Button("Skip") { onComplete() }
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.bottom, 48)
        }
        .ignoresSafeArea()
    }

    private var isLastPage: Bool { currentPage == pages.count - 1 }

    private func advance() {
        if isLastPage { onComplete() }
        else {
            withAnimation { currentPage += 1 }
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        }
    }
}
```

## Permission Request Flow (Best Practice)
```swift
// RULE: Always show "pre-permission" screen explaining WHY before requesting
// This dramatically increases accept rate

struct PermissionRequestView: View {
    let permission: PermissionType
    let onGranted: () -> Void
    let onDenied: () -> Void

    enum PermissionType {
        case notifications, camera, location, contacts
        var systemImage: String { switch self {
            case .notifications: "bell.badge.fill"
            case .camera: "camera.fill"
            case .location: "location.fill"
            case .contacts: "person.2.fill"
        }}
        var title: String { switch self {
            case .notifications: "Stay in the loop"
            case .camera: "Capture your moments"
            case .location: "Find what's nearby"
            case .contacts: "Connect with friends"
        }}
        var benefit: String { switch self {
            case .notifications: "Get notified when someone replies to you"
            case .camera: "Take photos directly in the app"
            case .location: "See restaurants and events near you"
            case .contacts: "Find friends who are already on the app"
        }}
    }

    var body: some View {
        VStack(spacing: 32) {
            Spacer()
            Image(systemName: permission.systemImage)
                .font(.system(size: 72))
                .foregroundStyle(.tint)
                .symbolEffect(.bounce, options: .nonRepeating)

            VStack(spacing: 12) {
                Text(permission.title)
                    .font(.largeTitle.bold())
                Text(permission.benefit)
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }

            Spacer()

            VStack(spacing: 12) {
                Button("Enable \(permission.title)") { Task { await requestPermission() } }
                    .buttonStyle(PrimaryButtonStyle())
                Button("Not Now") { onDenied() }
                    .foregroundStyle(.secondary)
            }
        }
        .padding()
    }

    private func requestPermission() async {
        switch permission {
        case .notifications:
            let granted = try? await UNUserNotificationCenter.current()
                .requestAuthorization(options: [.alert, .badge, .sound])
            granted == true ? onGranted() : onDenied()
        // Other cases...
        default: break
        }
    }
}
```

## Empty State (Post-Login / No Data)
```swift
struct EmptyStateView: View {
    let config: EmptyStateConfig

    struct EmptyStateConfig {
        let systemImage: String
        let title: String
        let subtitle: String
        let action: EmptyAction?
    }

    struct EmptyAction {
        let label: String
        let handler: () -> Void
    }

    var body: some View {
        ContentUnavailableView {
            Label(config.title, systemImage: config.systemImage)
        } description: {
            Text(config.subtitle)
        } actions: {
            if let action = config.action {
                Button(action.label, action: action.handler)
                    .buttonStyle(.borderedProminent)
            }
        }
    }
}

// Usage examples:
extension EmptyStateView.EmptyStateConfig {
    static var noMessages = EmptyStateView.EmptyStateConfig(
        systemImage: "bubble.left.and.bubble.right",
        title: "No Messages Yet",
        subtitle: "Start a conversation with someone you know",
        action: .init(label: "Find Friends") { /* navigate */ }
    )
    static var noResults = EmptyStateView.EmptyStateConfig(
        systemImage: "magnifyingglass",
        title: "No Results",
        subtitle: "Try a different search term",
        action: nil
    )
}
```

## Progressive Disclosure (Feature Tooltips)
```swift
// Track which tips have been shown
import TipKit

struct AddButtonTip: Tip {
    var title: Text { Text("Create your first item") }
    var message: Text? { Text("Tap + to add anything you want to track") }
    var image: Image? { Image(systemName: "plus.circle.fill") }
    var actions: [Action] { [Action(title: "Got it")] }
    var rules: [Rule] {
        #Rule(Self.$hasOpenedApp) { $0.donations.count >= 3 }  // Show after 3 app opens
    }
    @Parameter static var hasOpenedApp: Event
}

// In View:
struct ContentView: View {
    let tip = AddButtonTip()

    var body: some View {
        NavigationStack {
            List { }
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button("+") { }
                    .popoverTip(tip)  // Auto-shown when rules satisfied
                }
            }
        }
        .task { await Tips.configure([.displayFrequency(.immediate)]) }
    }
}
```

## Welcome Screen — Hero Animation
Merged from the former `advanced/ios-onboarding` (duplicate skill name,
consolidated 2026-07-05 — see root `CHANGELOG.md` v24.6 entry). Use for the
very first screen, before `OnboardingFlow` above — a static first frame reads
as unfinished; a staggered fade/scale-in makes the same layout feel designed.
```swift
struct OnboardingWelcomeView: View {
    @State private var isAnimating = false
    let onContinue: () -> Void

    var body: some View {
        VStack(spacing: 24) {
            Spacer()
            AppIconView()
                .scaleEffect(isAnimating ? 1.0 : 0.7)
                .opacity(isAnimating ? 1.0 : 0)
            VStack(spacing: 12) {
                Text("Welcome to \(AppName)").font(.largeTitle.bold()).multilineTextAlignment(.center)
                Text("The one-line value proposition that makes users excited.")
                    .font(.title3).foregroundStyle(.secondary).multilineTextAlignment(.center)
            }
            .padding(.horizontal, 32)
            .offset(y: isAnimating ? 0 : 20)
            .opacity(isAnimating ? 1 : 0)
            Spacer()
            PrimaryButton(title: String(localized: "Get Started")) { onContinue() }
                .padding(.horizontal, 24).padding(.bottom, 48)
                .opacity(isAnimating ? 1 : 0)
        }
        .onAppear {
            withAnimation(.spring(response: 0.6, dampingFraction: 0.8).delay(0.2)) { isAnimating = true }
        }
    }
}
```

## Onboarding Checklist
```
□ Skip button always visible (respect user autonomy)
□ Progress indicator shows how many steps remain
□ Each screen loads instantly (no async in onboarding)
□ All text localized — no hardcoded strings
□ Reduced motion respected for transitions
□ Onboarding version stored — re-show for major new features
□ Permission pre-screen shown BEFORE system permission dialog
□ Empty state has clear CTA — no dead ends
□ Onboarding accessible: VoiceOver can navigate all steps
□ iPad layout adapts (wider illustrations, two-column on large)
```
