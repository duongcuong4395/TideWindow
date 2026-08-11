---
name: migrate-uikit-swiftui
description: Migrate an existing UIKit screen, flow, or entire legacy app to SwiftUI incrementally and safely — never big-bang. Produces a screen-by-screen migration plan ordered leaf-first, converts each screen using UIKit-to-SwiftUI pattern mappings (layout, navigation, table/collection views, delegates), bridges the transition period with UIViewControllerRepresentable/UIHostingController, and gates removal of old code behind parity testing. Use when /onboard-existing or uikit-inventory.sh reports meaningful UIKit usage and the goal is to modernize toward SwiftUI incrementally without breaking the shipping app.
---

> New in v24.10 — ported from the parallel iOS-Codex-Framework lineage
> (`migrate-uikit-swiftui`, added there in v1.2), adapted to this
> framework's native `.claude/commands/` slash-command convention. See
> CHANGELOG.md for the comparison this was ported from.

---

# /migrate-uikit-swiftui — Convert UIKit → SwiftUI for a legacy app

## Guiding principles (read first, apply throughout)

1. **Never big-bang.** Migrate one screen/component at a time; the app must
   build and ship at every point in between.
2. **Leaf-first.** Migrate leaf components/screens (no children, few
   dependencies) first, complex/root navigation screens last.
3. **Interop is a temporary bridge, NOT the end goal** — except for the
   cases listed under "Cases to keep on UIKit permanently" below, where
   interop genuinely is the right destination.
4. **Feature-flag every migration** for instant rollback if something goes
   wrong after shipping — don't delete old UIKit code until the SwiftUI
   version has run stably through at least 1 release cycle.
5. **Parity before cleanup**: only delete old code after the new version
   reaches behavior, accessibility, and performance parity (see STEP 4).
6. New SwiftUI code must follow `.claude/rules/swift-patterns.md` and
   `.claude/rules/swift-forbidden.md` exactly like code written from
   scratch — migration isn't an excuse to lower the bar.

---

## STEP 0 — Inventory existing UIKit usage

```bash
bash scripts/uikit-inventory.sh
```

Output covers: UIViewController list (line count, has segues, conforms to
delegate/dataSource, has an accompanying .xib), custom UIView subclasses,
custom cells, remaining storyboards/xibs, "hard to migrate" signals (ARKit,
PDFKit, MapKit, custom CALayer, WKWebView, compositional layout), and
`performSegue` call count.

If `/onboard-existing` hasn't been run yet, also run
`bash scripts/audit-existing-codebase.sh` for the full picture (including
parts that are already SwiftUI, to avoid re-migrating finished work).

## STEP 1 — Classify each UIKit unit

For each UIViewController/UIView/Cell found in STEP 0, assign exactly one
of 3 labels:

| Label | Condition | Action |
|---|---|---|
| ✅ **Full migration** | Standard layout (simple stack/constraint), no UIKit-only SDK dependency, no complex custom drawing | Rewrite entirely in SwiftUI per STEP 3 |
| 🔄 **Migrate with temporary bridge** | Has un-migrated children/descendants, or sits between two areas mid-conversion | Migrate the shell first, use `UIViewControllerRepresentable` (embed the UIKit child in a SwiftUI parent) or `UIHostingController` (embed the SwiftUI child in a UIKit parent) depending on direction |
| 🔌 **Keep UIKit permanently (wrap once, don't keep migrating)** | See "Cases to keep on UIKit" table below | Wrap once with `UIViewControllerRepresentable`/`UIViewRepresentable`, treat as DONE, don't plan further migration |

### "Cases to keep on UIKit permanently" (don't force a migration)

| Case | Reason |
|---|---|
| Ad/payment/analytics SDK only exposes a UIKit API | No control over rewriting a third-party SDK |
| Complex, already-stable ARKit/RealityKit integration | SwiftUI's RealityView is only really solid from newer visionOS/iOS; if supporting older iOS, keep as-is |
| Deeply-customized PDFKit viewer (annotation, form fill) | SwiftUI doesn't yet have a pure-enough wrapper; `UIViewRepresentable` around `PDFView` is the recommended standard, not technical debt |
| MapKit with complex custom clustering/overlays | SwiftUI's `Map` is much better now but old complex annotations may lack an equivalent API — evaluate case by case |
| High-performance custom Core Graphics/Core Animation (CAShapeLayer, CADisplayLink) | SwiftUI's `Canvas`/`TimelineView` may be enough — but if it's running stably at 60fps, weigh risk/benefit before touching it |

If unsure which label applies, default to 🔄 (migrate with bridge) — don't
assign 🔌 just because something "looks complex"; 🔌 is only for cases with
a specific technical reason like the table above.

## STEP 2 — Plan the order & record in PROGRESS.md

Recommended order (per STEP 0's closing suggestion):
```
1. Reusable custom UIView/Cell (foundational components)
2. Leaf screens — no segues, no child navigation
3. Screens with one simple navigation layer (single push/present)
4. Root screens / compositional layout / complex navigation
```

Add a new phase to `PROGRESS.md` (doesn't replace phases for new feature
work already running — this is a parallel, independent phase):

```markdown
## PHASE UI-MIGRATION — UIKit → SwiftUI (add to PROGRESS.md)
| Task ID | Screen/Component | Label | Status | Notes |
|---|---|---|---|---|
| UM.1 | PrimaryButtonView (UIView) | ✅ Full migration | ⏳ PENDING | Foundational component, do first |
| UM.2 | ProductCell (UICollectionViewCell) | ✅ Full migration | ⏳ PENDING | Depends on UM.1 |
| UM.3 | ProductDetailViewController | 🔄 Bridge | ⏳ PENDING | Child of UM.4, not fully migrated yet |
| UM.4 | HomeViewController | 🔄 Bridge | ⏳ PENDING | Root, migrate last |
| UM.5 | PDFViewerViewController | 🔌 Keep UIKit | ✅ DONE | Wrapped once with UIViewControllerRepresentable, no further migration planned |
```

## STEP 3 — Screen conversion process (labels ✅ or 🔄)

### 3.1 Read & enumerate before writing any SwiftUI

From the UIViewController file (+ .xib/.storyboard if present), list:
- Every `@IBOutlet` (subview) and `@IBAction` (event)
- Main constraints (what's pinned to what, on which axis)
- Lifecycle method overrides (`viewDidLoad`, `viewWillAppear`...) — which
  parts are UI setup (drop, SwiftUI handles it) vs. real business logic
  (keep, move into the ViewModel)
- Delegate/DataSource methods (`cellForRowAt`, `didSelectRowAt`...)
- How this screen is navigated to (segue identifier, or code push)

### 3.2 Write the ViewModel BEFORE touching layout

Use the framework's existing foundational skills — don't reinvent them:
- `.claude/skills/core/protocol-first/SKILL.md` — define a protocol for the
  dependency (repository/service) instead of calling the old UIKit
  singleton directly
- `.claude/skills/core/viewstate-pattern/SKILL.md` — loading/error/data
  state instead of a loose old-style `isLoading: Bool` flag
- `.claude/skills/core/swift-concurrency-expert/SKILL.md` — if an old
  delegate/completion-handler needs converting to `async/await`

All business logic pulled out of the UIViewController must live in the
ViewModel **first**, so the layout step below is purely "redraw the UI"
with no mixed-in logic — doing it in this order significantly reduces the
risk of introducing bugs during migration.

### 3.3 UIKit → SwiftUI mapping table (reference while writing layout)

| UIKit | SwiftUI equivalent | Note |
|---|---|---|
| `UIStackView(axis: .horizontal)` | `HStack` | |
| `UIStackView(axis: .vertical)` | `VStack` | |
| 4-edge pinned constraint | `ZStack` + `.frame()`/`.padding()` | Avoid `GeometryReader` unless dynamic sizing is genuinely needed |
| `UITableView` + `cellForRowAt` | `List { ForEach(items) { ... } }` | Data must conform to `Identifiable` |
| `UICollectionView` + `UICollectionViewCompositionalLayout` | `LazyVGrid`/`LazyHGrid` with `GridItem` | Complex layouts (different sections) may need multiple `LazyVGrid`s nested in a `ScrollView` |
| `UIScrollView` | `ScrollView` | |
| `UIButton` + `@IBAction` | `Button(action:) { }` | |
| `UITextField` + delegate | `TextField("", text: $value)` + `.onChange(of:)` | |
| `UITextView` | `TextEditor(text: $value)` | |
| `UIImageView` | `Image(...)` or `AsyncImage(url:)` | |
| `UIActivityIndicatorView` | `ProgressView()` | |
| `UISegmentedControl` | `Picker(selection:) { }.pickerStyle(.segmented)` | |
| `UISwitch` | `Toggle(isOn:)` | |
| `UIAlertController` (.alert) | `.alert(...)` modifier | |
| `UIAlertController` (.actionSheet) | `.confirmationDialog(...)` modifier | |
| Custom `UIView` subclass | `struct MyView: View` | See `.claude/skills/ui/swiftui-view-refactor/SKILL.md` if the view is > 150 lines |
| `CAShapeLayer`/manual animation | `Canvas` + `withAnimation`/`.transition()` | Only if perf-auditor confirms no regression |
| Segue / `performSegue` / `push(_:animated:)` | `NavigationLink` or `NavigationStack(path:)` with a route enum | See `.claude/rules/ui-patterns.md` |
| `present(_:animated:)` (modal) | `.sheet(isPresented:)` / `.fullScreenCover(isPresented:)` | |
| Protocol delegate callback | Closure property, or `@Binding` | Remove the protocol entirely if only 1 place implements it |
| `NotificationCenter`/KVO | `@Observable` property, or `AsyncStream` | |

After converting a screen, **run the `ui-reviewer` agent** (already
available) to check HIG/pattern compliance, and
`.claude/rules/swift-patterns.md` + `.claude/rules/swift-forbidden.md` to
make sure nothing old slipped back in (e.g. accidentally using
`NavigationView` instead of `NavigationStack`).

### 3.4 Temporary bridge (only needed for label 🔄)

**Embedding SwiftUI in UIKit** (migrating inside-out — leaf first, parent
not migrated yet):
```swift
let hostingController = UIHostingController(rootView: NewSwiftUIView(viewModel: vm))
addChild(hostingController)
view.addSubview(hostingController.view)
hostingController.view.frame = view.bounds
hostingController.didMove(toParent: self)
```

**Embedding UIKit in SwiftUI** (already started at the outer navigation
layer, inner child not migrated yet):
```swift
struct LegacyScreenBridge: UIViewControllerRepresentable {
    let dependencies: AppDependencies
    func makeUIViewController(context: Context) -> LegacyViewController {
        LegacyViewController(dependencies: dependencies)
    }
    func updateUIViewController(_ vc: LegacyViewController, context: Context) {}
}
```

### 3.5 Feature flag & rollback

```swift
// In the project's existing AppDependencies or FeatureFlags.swift:
var useSwiftUIProductDetail: Bool = false   // ramp up via remote config/build config
```
Navigation reads this flag to decide whether to push the old UIKit version
or the new SwiftUI one — enabling instant rollback by flipping the flag,
no code revert needed.

## STEP 4 — Parity testing before deleting old code

Only move a task from 🔄/⏳ to real ✅ DONE (and clear it to delete the old
UIKit code) after all 3 of the following pass:

1. **Side-by-side snapshot test** — same data, same size class, compare old
   vs. new. Use `.claude/skills/core/swift-testing-pro/SKILL.md` (already
   supports snapshot testing).
2. **Accessibility parity** — run the `accessibility-auditor` agent on both
   versions, compare VoiceOver label/trait/Dynamic Type — must not be worse
   than the old version.
3. **Performance parity** — run the `perf-auditor` agent, compare scroll
   performance/memory — no regression.

If any of the 3 fail → keep the status at 🔄/`NEEDS_VERIFICATION`, do NOT
mark DONE, do NOT delete the old code.

## STEP 5 — Cleanup (only after shipping stably for ≥ 1 release cycle)

1. Delete the old UIViewController/.xib/.storyboard scene
2. Remove the now-unneeded feature flag
3. Remove any delegate protocol no longer used
4. Update `PROGRESS.md`: task → ✅ DONE (cleanup complete)
5. `git commit -m "[UI-MIGRATION] UM.X: remove legacy UIKit — <ScreenName>"`

---

## Integration with the rest of the framework

- Run after `/onboard-existing` when a legacy app has been adopted and the
  audit shows meaningful remaining UIKit (see the `ONBOARDING SUMMARY` in
  `PROJECT_CONTEXT.md`).
- Shares the `🔍 NEEDS_VERIFICATION` status code (see
  `.claude/rules/checkpoint-format.md`) for tasks awaiting parity testing.
- Can run interleaved with normal `/go` — the UI-MIGRATION phase is
  independent of new-feature build phases and doesn't block them.
