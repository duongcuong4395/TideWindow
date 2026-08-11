---
paths:
  - "**/Views/**/*.swift"
  - "**/*View.swift"
  - "**/*Screen.swift"
---
# UX + Apple HIG Enforcement Rules — iOS Framework v26.7
# ════════════════════════════════════════════════════════════════════
# MANDATORY on EVERY feature. Claude MUST verify these before ✅ DONE.
# Source of truth: .claude/context/design-direction.md (the visual thesis —
# NEW v25.0, read FIRST; it decides everything the PRD leaves open),
# .claude/context/ux-behavior.md (PRD §15),
# .claude/context/interaction.md (PRD §16-17) + Apple HIG. (v24.11: these
# used to say "read PRD directly" — see CHANGELOG.md v24.11 entry.)
# ════════════════════════════════════════════════════════════════════

## WHY THIS FILE EXISTS
The build framework generates functional code reliably (builds, runs, features work).
The gap is the layer BETWEEN "working" and "feels like a great iOS app":
- UX psychology (`context/ux-behavior.md`, sliced from PRD Section 15) is planned but not enforced in code phases
- Interaction choreography (`context/interaction.md`, sliced from PRD Section 16) is designed but not verified at build time
- Native iOS behaviors are assumed but not audited per feature
- Emotion design is scheduled for Phase 6 but must start at Phase 3
- Apple HIG compliance has no explicit gate

This file closes those gaps.

---

## FW-13 — UX Psychology Contract (Phase 3+)
> Was the `UX-1` registry id. v26.2 (P2-11) deleted it as a self-declared
> duplicate of FW-13; this rubric is unchanged and is what FW-13 dispatches.
Before writing any View code, read `.claude/context/ux-behavior.md` and verify:

```
□ .claude/context/ux-behavior.md read — primary JTBD identified for this feature
□ Target emotion per screen documented in CHECKPOINT (or ux-behavior.md)
□ Cognitive Load Budget: primary action is visually dominant (no competing CTAs)
□ Max 3 decisions per screen — if > 3, progressive disclosure plan written first
□ First Value Moment (FVM): if this is an onboarding feature, FVM ≤ 30s from screen
□ Error moments: error copy is actionable ("Try again" not "Error 503")
□ Recovery emotion: after error resolution, user feels capable (not relieved-to-escape)
```

---

## FW-14 — Interaction Choreography (Phase 3+)
> Was the `UX-2` registry id. v26.2 (P2-11) deleted it as a self-declared
> duplicate of FW-14; this rubric is unchanged and is what FW-14 dispatches.
Read `.claude/context/interaction.md` for each screen. Verify implementation matches:

```
□ Primary gesture: tap on primary CTA — must acknowledge within 100ms (visual + haptic)
□ Pull-to-refresh: present on every list screen with async data
□ Swipe-to-delete or swipe actions: use .swipeActions() — NOT custom gesture recognizer
□ Long-press: contextual menu via .contextMenu() — NOT custom overlay
□ Sheet dismiss: drag-to-dismiss enabled (default for .sheet — do NOT override)
□ Navigation transitions: use NavigationStack push — NOT manual opacity transitions
□ Keyboard avoidance: .scrollDismissesKeyboard(.interactively) on scrollable forms
□ Safe area: NEVER overlay content into safe area without .ignoresSafeArea(.container)
```

---

## GATE UX-3 — Apple HIG Compliance (Phase 4+)

### Navigation
```
□ NavigationStack (never bare VStack pretending to be a screen)
□ Back button not hidden or replaced with custom button (unless explicit UX reason)
□ Large title used on top-level screens, inline on detail/sub screens
□ Tab bar: 2–5 tabs only; icons are SF Symbols; labels are ≤ 1 word
□ Modal sheets: used for task flows, not for navigation hierarchy
□ .navigationBarTitleDisplayMode(.large) on root tabs; .inline on pushed screens
```

### Controls
```
□ Buttons meet 44×44pt minimum tap target — ALWAYS
□ Primary actions use filled button style (system or PrimaryButtonStyle)
□ Destructive actions are red (.destructive role) — never orange/gray
□ Toggle uses system Toggle() — NOT custom switch view
□ Picker uses system Picker() — NOT custom scroll wheel
□ Date picker uses DatePicker — NOT custom calendar grid (unless explicitly justified in PRD)
□ Form fields: use .keyboardType appropriate for input (email → .emailAddress, phone → .phonePad)
```

### Typography and Layout
```
□ Dynamic Type: all text uses .font(.body) / .font(.title) etc — NOT .font(.system(size: X))
  Exception: explicit design decision documented in CLAUDE.local.md
□ Zero hardcoded font sizes in new View files (unless skill swiftui-design-principles allows it)
□ Spacing from 4/8/12/16/20/24/32/40/48 grid ONLY (see swiftui-design-principles)
□ Colors: semantic system colors (.primary, .secondary, Color(.systemBackground)) — not hardcoded
□ Corner radius: 10pt for cards (matches iOS system). Never 22pt+ without explicit design reason.
□ Every .ultraThinMaterial / .regularMaterial / blur / Liquid Glass surface has an
  opaque fallback under @Environment(\.accessibilityReduceTransparency) — v26.1 F-20.
  Same failure shape as H-04: UIAccessibility.isReduceTransparencyEnabled is a UIKit
  global SwiftUI does not observe, so the View never re-renders when the user flips
  the setting. Materials are the PRD 0.5.6 premium signal; with Reduce Transparency
  on and no fallback, that signal degrades to unreadable text on a flat blur.
```

### Feedback and State
```
□ Every async data screen: skeleton → content / empty / error (4-state pattern)
□ No bare ProgressView() — always SkeletonView matching real content layout
□ Empty state: SF Symbol (56pt) + motivational headline + CTA button
□ Error state: human-readable message + retry action + .notification(.error) haptic
□ Loading placeholders are animated shimmer (not static gray blocks)
```

---

## GATE UX-4 — Motion Language (Phase 3+ — NOT Phase 6)
> Motion must be designed with the feature, not bolted on in polish.
> Mechanical half, run it first (v26.1 F-05):
> `bash scripts/ci-checks.sh --section motion-tokens` — diffs
> `UI/Theme/AppMotion.swift` against the PRD's Motion Language System.
> 0 in sync · 1 drifted · 78 not built yet. The boxes below are the rest.

```
□ All state transitions use AppMotion presets (from emotion-design/SKILL.md)
□ .animation() NEVER hardcodes spring/easing values — use AppMotion.*
□ @Environment(\.accessibilityReduceMotion) respected on ALL animations, via
  AppMotion.respecting(_:reduceMotion:) — H-04. NOT the UIKit global: SwiftUI
  does not observe it, so the View never re-renders when the setting changes.
□ List items stagger by AppMotion.staggerInterval per index, HARD CAP
  AppMotion.staggerCap — PRD H-05. (Was "50ms per index" with no cap until
  v26.1 F-05; the PRD says 0.04s and items 7+ appear instantly.)
□ Primary CTA enter: scale 0.85→1.0 with spring (appear animation)
□ Success action: HapticFeedback.notification(.success) + scale 1.0→1.1→1.0
□ Error action: HapticFeedback.notification(.error) + errorShake modifier
□ Navigation push: use default NavigationStack transition (never custom push animation)
□ Sheet presentation: default iOS spring (never custom .move(edge:) on sheet)
```

---

## GATE UX-5 — Zero-Ambiguity Copy (Phase 3+)
> Every string in the app is a UX decision. Bad copy creates friction.

```
□ Buttons: verb-first ("Save Changes" ✅ — "Changes Save" ❌)
□ Empty states: motivational + CTA ("No notes yet — write your first!" ✅ — "No items." ❌)
□ Errors: actionable + cause ("Check connection and try again" ✅ — "Network error" ❌)
□ Confirmations: specific ("Delete note?" ✅ — "Are you sure?" ❌)
□ Success: celebratory ("All saved!" ✅ — "Operation completed successfully." ❌)
□ Loading: reassuring ("Syncing your data…" ✅ — "Loading…" ❌)
□ Permissions: value-first ("To send reminders, tap Allow" ✅ — "Allow notifications" ❌)
□ All strings in .xcstrings — ZERO hardcoded English in any View file
□ No technical jargon exposed to user (no "Error 503", no "null", no "undefined")
```

---

## GATE UX-6 — Edge-Case UX (Phase 4+)
PRD defines 12 mandatory edge cases. Verify each one has explicit UI handling:

```
□ [EMPTY_FIRST_RUN] — empty state on very first launch (no data, no error)
□ [OFFLINE_READ] — cached content shown with offline indicator banner
□ [OFFLINE_WRITE] — form submission queued with "Will sync when online" message
□ [SLOW_NETWORK] — skeleton > 800ms shows "Taking longer than usual…" inline note
□ [LARGE_DATA] — list with 500+ items paginates (not loads all at once)
□ [UNSAVED_CHANGES] — navigation away triggers "Discard changes?" sheet
□ [INTERRUPTED_FLOW] — mid-onboarding exit resumes from same step (not restart)
□ [PERMISSION_DENIED] — deep-link to Settings with explanation (not silent failure)
□ [SESSION_EXPIRED] — graceful re-auth prompt (not crash / blank screen)
□ [DEEP_LINK] — app handles universal links without breaking current navigation state
□ [RTL_LAYOUT] — Arabic/Hebrew layout mirrors correctly (test with .environment(\.layoutDirection, .rightToLeft))
□ [ACCESSIBILITY_XXL] — Dynamic Type Accessibility XXL tested — no truncated text, no overflow
```

---

## FW-16 — Visual Verification (Phase 4 per feature · Phase 6 all screens) — NEW v25.0
> Was the `UX-7` registry id, whose entry carried `"duplicate_of": "FW-16"`.
> v26.2 (P2-11) deleted the duplicate id. The gate is unchanged.
> **Every gate above this line is checked by reading source code.** That is how
> a screen can satisfy FW-13, FW-14 and UX-3 through UX-6 completely and still look wrong: the
> tokens are correct, the states exist, the haptics fire — and the composition
> was never seen by anyone.
>
> This framework has owned `xcrun simctl io screenshot` and `visual_diff.py`
> (via the `ios-simulator` skill) the whole time and never invoked either from
> a UI gate. FW-16 is the gate that opens the eyes.

```bash
bash scripts/ui-visual-capture.sh <Scheme> <ScreenName>
```

```
□ 4 renders captured: Light/Dark × Default/AX5 Dynamic Type
□ All four opened with the Read tool — NOT merely captured
□ MANIFEST.md verdict table completed (7 questions)
□ Compared against .claude/context/design-direction.md, not just against tokens
□ Any failure on Q1 (thesis), Q2 (anti-pattern) or Q4 (density) treated as a
  DESIGN violation → fix against the direction document, not by satisfying a lint
```

**Not runnable on a non-macOS host.** In that case record
`FW-16: INCONCLUSIVE (no simulator host)` in CHECKPOINT.md. Do **not** record
it as passed — a deferred visual check and a passed visual check are different
facts, and conflating them is how the framework got here.

**Baseline drift** (Phase 6): after the first clean pass on a screen, run
`bash scripts/ui-visual-capture.sh --baseline <ScreenName>`. Subsequent
captures compare with `--diff`, so a Phase-6 consistency sweep that silently
genericises the Signature Moment shows up as a pixel delta instead of slipping
through as "refactored for reuse".

---

## UX REVIEW AGENT TRIGGER
Before Phase 6 begins, invoke:
```
@ui-reviewer: Audit [FeatureName] against UX-HIG enforcement rules.
              Focus: FW-13 (psychology), UX-3 (HIG), UX-5 (copy), UX-6 (edge cases).
```

---

## REFERENCES
- `.claude/context/design-direction.md` — the visual thesis, anti-patterns and
  signature moment for THIS app (FW-GATE-15). Read before any gate above; it is
  the only document that says what this app should look like as opposed to what
  every app must not do.
- skills/ui/design-direction/SKILL.md — how that document gets authored
- Apple Human Interface Guidelines: developer.apple.com/design/human-interface-guidelines
  (v25.0: `WebFetch` is now permitted for this domain — see the HIG Anchors
  section of design-direction.md for the specific rules pulled for this app,
  rather than treating this URL as a decorative footnote)
- skills/ui/emotion-design/SKILL.md — animation system + micro-interaction patterns
- skills/ui/swiftui-design-principles/SKILL.md — spacing/typography/color system
- skills/ui/writing-for-interfaces/SKILL.md — UX copy patterns
- skills/ui/ios-onboarding/SKILL.md — onboarding + permission UX
- PRD Section 15: UX Psychology & Behavioral Design → sliced into `.claude/context/ux-behavior.md`
- PRD Section 16: Interaction Choreography → sliced into `.claude/context/interaction.md`
- PRD Section 17: Native iOS Integration → sliced into `.claude/context/interaction.md`
