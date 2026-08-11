---
name: emotion-design
description: >
  Emotion-driven UI design system for SwiftUI apps. Use when building or auditing
  interactive elements, loading states, empty states, success/error feedback,
  list animations, screen transitions, and haptic feedback. Activates for any
  task involving user delight, micro-interactions, animation quality, or
  making an app feel alive and responsive.
---

# Emotion Design — SwiftUI v4.3

## Philosophy
Every interaction is a conversation between app and user.
A tap should feel acknowledged. A success should feel celebrated.
An error should guide, not blame. Loading should feel fast, not boring.

## The 10-Question Delight Audit
Run for every screen before marking Phase 6 done:

1. **First impression** — does the screen make user want to stay?
2. **Every tap acknowledged** within 100ms (visual + haptic)?
3. **Celebration moment** for key achievements?
4. **Empty state** tells a story and guides the user?
5. **List stagger** — items appear with natural cascade?
6. **Primary action dominant** — button hierarchy clear?
7. **All text readable** at Accessibility XXL size?
8. **Navigation intuitive** without tutorial?
9. **Loading better than spinner** — shimmer used?
10. **Transitions feel physical** — spring not linear?

## Animation System

### AppMotion.swift — GENERATED, never hand-written

`UI/Theme/AppMotion.swift` is derived from the PRD's Motion Language System.
Do not type spring numbers into it, or into a View. PRD rule **H-01**:
"AppMotion.swift = single source of truth, do NOT edit manually".

```bash
bash scripts/gen-motion-tokens.sh --prd <PRD.md> --out [AppName]/UI/Theme/AppMotion.swift
```

> **v26.1 (F-05).** This section used to hardcode `enum AppAnimation` with eight
> spring literals of its own. Measured against the PRD it was meant to
> implement, **four of the five tokens that map onto a PRD spring contradicted
> it** — `cardTap` 0.4/0.7 vs `card` 0.35/0.80, `appear` 0.5/0.8 vs
> `navigation` 0.4/0.86, `modalSlide` 0.45/0.85 vs `modal` 0.5/0.88, `success`
> 0.6/0.5 vs 0.4/0.5 — the PRD's `list` spring was missing entirely, and the
> whole `AppDuration` library did not exist. `.claude/rules/swift-patterns.md`
> Pattern 5 and `docs/workflow/PHASE_3.md` TASK_3.4 each carried a third and
> fourth variant. All four are now one generator.

Vocabulary you may reference (nothing else exists):

| | |
|---|---|
| `AppSpring` | `navigation` `card` `button` `list` `modal` `success` |
| `AppDuration` | `instant` `fast` `standard` `deliberate` `skeleton` |
| `AppMotion` | `screenEnter` `screenExit` `listItemAppear` `buttonPress` `successBounce` `skeletonShimmer` `errorShake` `confettiBurst` · `staggerInterval` `staggerCap` · `respecting(_:reduceMotion:)` |

**H-04 — reduce motion.** Wrap every user-triggered animation in
`AppMotion.respecting(_:reduceMotion:)`, passing
`@Environment(\.accessibilityReduceMotion)`. The old `AppAnimation.press(_:)`
read `UIAccessibility.isReduceMotionEnabled`, a UIKit global SwiftUI does not
observe — a View reading it does not re-render when the setting changes, so the
accessibility affordance appeared to work and did nothing.

## Micro-Interaction Patterns

### Button Press (MANDATORY on all buttons)
```swift
struct PrimaryButtonStyle: ButtonStyle {
    // H-04: a ButtonStyle has no View body to read the environment from, so the
    // owning View passes @Environment(\.accessibilityReduceMotion) in.
    var reduceMotion: Bool = false
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1.0)
            .animation(AppMotion.respecting(AppMotion.buttonPress, reduceMotion: reduceMotion),
                       value: configuration.isPressed)
            .onChange(of: configuration.isPressed) { _, pressed in
                if pressed { HapticFeedback.impact(.light) }
            }
    }
}
```

### Success Celebration
```swift
// Scale bounce + haptic
withAnimation(AppMotion.respecting(AppMotion.successBounce, reduceMotion: reduceMotion)) {
    showSuccess = true
}
HapticFeedback.notification(.success)
// Visual: checkmark appear with scaleEffect(1.2 → 1.0) — PRD NAMED PRESETS
// Feel: AppSpring.success (response 0.4, dampingFraction 0.5)
```

### Error Shake — async/await (NO DispatchQueue.main)
```swift
// ViewModifier for error shake — add to any View
struct ErrorShakeModifier: ViewModifier {
    @Binding var isShaking: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion   // H-04
    @State private var shakeOffset: CGFloat = 0

    func body(content: Content) -> some View {
        content
            .offset(x: shakeOffset)
            .onChange(of: isShaking) { _, newValue in
                guard newValue else { return }
                Task { await performShake() }
            }
    }

    @MainActor
    private func performShake() async {
        HapticFeedback.notification(.error)
        let steps: [(CGFloat, Duration)] = [(8, .milliseconds(80)), (-8, .milliseconds(80)), (4, .milliseconds(60)), (-4, .milliseconds(60)), (0, .milliseconds(0))]
        for (offset, delay) in steps {
            withAnimation(AppMotion.respecting(AppMotion.errorShake, reduceMotion: reduceMotion)) {
                shakeOffset = offset
            }
            if delay > .zero { try? await Task.sleep(for: delay) }
        }
        isShaking = false
    }
}

extension View {
    func errorShake(isShaking: Binding<Bool>) -> some View {
        modifier(ErrorShakeModifier(isShaking: isShaking))
    }
}
// Usage:
// TextField(...).errorShake(isShaking: $viewModel.isShakingEmail)
```

### List Stagger (MANDATORY for all lists)
```swift
ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
    ItemRow(item: item)
        .opacity(appeared ? 1 : 0)
        .offset(y: appeared ? 0 : 20)
        .animation(
            AppMotion.respecting(AppMotion.listItemAppear, reduceMotion: reduceMotion)
                // H-05: HARD CAP 6 — items 7+ appear instantly, un-staggered.
                .delay(index < AppMotion.staggerCap
                       ? Double(index) * AppMotion.staggerInterval : 0),
            value: appeared
        )
}
.onAppear { appeared = true }
```

## State Components

### SkeletonView — Shimmer Loading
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
                withAnimation(.linear(duration: 1.2).repeatForever(autoreverses: false)) { phase = 1.3 }
            }
            .onDisappear {
                // Cancel repeatForever animation — prevents battery drain when navigating away
                isAnimating = false
                phase = 0
            }
    }
}
// Skeleton layout should MATCH the real content shape
// Profile: Circle(40pt) + 2 text lines (120pt, 80pt)
// Card: Rectangle(full-width, 200pt) + 2 lines
```

### EmptyStateView
```swift
struct EmptyStateView: View {
    let symbol: String      // SF Symbol name
    let headline: String    // Motivational (not apologetic)
    let body: String?       // Optional explanation
    let ctaTitle: String?   // Primary action label
    let ctaAction: (() -> Void)?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion   // H-04
    @State private var appeared = false

    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: symbol)
                .font(.system(size: 56)).foregroundStyle(.secondary)
            Text(headline).font(.title2.bold()).multilineTextAlignment(.center)
            if let body { Text(body).font(.body).foregroundStyle(.secondary) }
            if let title = ctaTitle, let action = ctaAction {
                Button(title, action: action)
                    .buttonStyle(PrimaryButtonStyle(reduceMotion: reduceMotion))
            }
        }
        .padding(32)
        .scaleEffect(appeared ? 1 : 0.85).opacity(appeared ? 1 : 0)
        .onAppear {
            withAnimation(AppMotion.respecting(AppMotion.screenEnter,
                                               reduceMotion: reduceMotion)) { appeared = true }
        }
    }
}
// Good copy:  "No tasks yet — add your first!"
// Bad copy:   "No items found." (apologetic, no guidance)
```

## Haptic Strategy

```swift
struct HapticFeedback {
    static func impact(_ style: UIImpactFeedbackGenerator.FeedbackStyle = .light) {
        UIImpactFeedbackGenerator(style: style).impactOccurred()
    }
    static func notification(_ type: UINotificationFeedbackGenerator.FeedbackType) {
        UINotificationFeedbackGenerator().notificationOccurred(type)
    }
    static func selection() { UISelectionFeedbackGenerator().selectionChanged() }
}

// When to use each:
// .impact(.light)   — button tap, card select
// .impact(.medium)  — important action confirmation
// .impact(.heavy)   — delete, destructive action
// .notification(.success) — save completed, form submitted
// .notification(.error)   — validation failed, network error
// .notification(.warning) — approaching limit
// .selection()            — picker/segmented control change
```

## Writing for UI Strings

Button labels: verb-first
- ✅ "Save Changes"  ❌ "Changes"
- ✅ "Delete Account"  ❌ "Account Deletion"

Empty states: motivational
- ✅ "No workouts yet — start your first!"
- ❌ "No data available."

Errors: actionable
- ✅ "Check your connection and try again"
- ❌ "Network error occurred. (Error 503)"

Success: celebratory
- ✅ "Saved!" / "Done!" / "All set!" / "You're in!"
- ❌ "Operation completed successfully."

All strings MUST be in Localizable.strings — zero hardcoded English in View files.
