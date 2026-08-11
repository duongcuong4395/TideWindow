---
paths:
  - "**/Views/**/*.swift"
  - "**/*View.swift"
  - "**/*Screen.swift"
---
# UI Patterns Rules

> Every async screen, list, and interactive element must follow these patterns.
> Read `skills/ui/emotion-design/SKILL.md` for Phase 6 polish (begin in Phase 3!).
> Read `.claude/rules/ux-hig-enforcement.md` for UX Psychology + Apple HIG + Edge-case gates.

---

## Async Screen Template

Every screen with async data MUST have all 4 states:

```swift
var body: some View {
    switch viewModel.state {
    case .idle, .loading:
        FeatureSkeletonView()              // ← Pattern 8 shimmer
    case .loaded(let items):
        FeatureContentView(items: items)   // ← with stagger (Pattern 10)
    case .empty:
        EmptyStateView(                    // ← Pattern 9
            symbol: "tray",
            headline: String(localized: "feature.empty.headline"),
            body: String(localized: "feature.empty.body"),
            ctaTitle: String(localized: "feature.empty.cta"),
            ctaAction: { Task { await viewModel.load(forceRefresh: true) } }
        )
    case .error(let error):
        ErrorStateView(error: error) {
            Task { await viewModel.retry() }
        }
    }
}
```

**Rules:**
- NEVER use bare `ProgressView()` — always use `SkeletonView`
- Skeleton shape MUST match real content layout (same size, same position)
- Every list screen needs an EmptyStateView with SF symbol + CTA

---

## Button Rules

```swift
// ALL primary actions — use PrimaryButtonStyle (Pattern 7)
Button(String(localized: "common.save")) { save() }
    .buttonStyle(PrimaryButtonStyle())

// ALL secondary/icon buttons — spring + haptic
Button { HapticFeedback.impact(.light); doAction() } label: { Image(systemName: "...") }
    .scaleEffect(isPressed ? 0.92 : 1.0)
    .animation(AppMotion.respecting(AppMotion.buttonPress, reduceMotion: reduceMotion),
               value: isPressed)

// NEVER bare Button without a ButtonStyle
```

---

## Animation Rules

```swift
// ✅ ALWAYS use AppMotion presets — NO hardcoded durations/springs
.animation(AppMotion.screenEnter, value: appeared)
.transition(.scale.combined(with: .opacity))

// ✅ ALWAYS check reduced motion — H-04
@Environment(\.accessibilityReduceMotion) private var reduceMotion
.animation(AppMotion.respecting(AppMotion.screenEnter, reduceMotion: reduceMotion),
           value: appeared)
// ❌ NOT UIAccessibility.isReduceMotionEnabled — SwiftUI does not observe that
//    UIKit global, so the View never re-renders when the setting changes.

// ❌ FORBIDDEN
.animation(.spring(response: 0.3, ...), ...)  // hardcoded — use AppMotion.*
.animation(.easeInOut(duration: 0.4), ...)    // hardcoded
```

---

## Haptics Rules

| User Action | Haptic |
|-------------|--------|
| Button press | `HapticFeedback.impact(.light)` |
| Success (save, submit) | `HapticFeedback.notification(.success)` |
| Error / warning | `HapticFeedback.notification(.error)` |
| Selection change | `HapticFeedback.selection()` |
| Destructive action | `HapticFeedback.impact(.heavy)` |

---

## String Catalog Rules

```swift
// Key naming: [feature].[element].[type]
"home.welcome.title"        // feature=home, element=welcome, type=title
"common.save.button"        // feature=common (shared)
"error.network.message"     // feature=error
"onboarding.step1.headline"

// ALL strings go through String Catalog (.xcstrings)
// ZERO hardcoded English text in any View file
// Run TASK_6.6 string-catalog-audit before Phase 6 completion
```

---

## Accessibility Rules

Every interactive element needs:

```swift
Button("action") { /* ... */ }
    .accessibilityLabel(String(localized: "feature.action.label"))
    .accessibilityHint(String(localized: "feature.action.hint"))
    .accessibilityAddTraits(.isButton)

// Images:
Image(systemName: "heart.fill")
    .accessibilityLabel(String(localized: "common.favorite.label"))
    .accessibilityHidden(false)  // only hide purely decorative images
```

See `.claude/skills/quality/ios-accessibility/SKILL.md` for full audit (Phase 6.3).

---

## Hero Transition (List → Detail)

```swift
// Parent — use @Namespace + isSource: true
@Namespace private var heroNamespace
ItemCard(item: item)
    .matchedGeometryEffect(id: item.id, in: heroNamespace, isSource: true)

// Child — isSource: false
heroImage
    .matchedGeometryEffect(id: item.id, in: namespace, isSource: false)

// ALWAYS wrap in reduced motion check
if !reduceMotion { /* matchedGeometryEffect */ }   // H-04: from @Environment(\.accessibilityReduceMotion)
```
