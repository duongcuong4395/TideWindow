# iOS PRD ULTIMATE v6.3 — GOLDEN TEST FIXTURE

## iOS PRODUCT REQUIREMENTS DOCUMENT

### Tempo

Ultimate Template v6.3 · Senior PO Edition — this document is a checked-in test
fixture for `scripts/prd-contract-check.sh` and `scripts/gen-motion-tokens.sh`.
It is a coherent, fully-filled PRD for a fictional app, not a real product.

| Field | Value |
|---|---|
| App Name | Tempo (5 chars) |
| Bundle ID | com.tempoapp.tempo |
| Platform | iOS 17+ (primary) │ iOS 18+ (preferred) |
| Version | v1.0 — Approved (fixture) |
| Created | 03/02/2026 |
| Updated | 08/08/2026 |
| Product Owner | Nora Vance |
| Status | 🟢 Approved |

*This document is a golden test fixture — do not treat it as a real product spec.*

---

## Section 0 — DOCUMENT INDEX

### 0.3 COLOR PALETTE

> Verified with a WCAG contrast calculation. colorTextPrimary and
> colorTextSecondary both clear 4.5:1 against colorBackground in Light and Dark.

| Token | Light | Dark | Use |
|---|---|---|---|
| colorPrimary | #1B4F8A | #7FB4E8 | Primary actions, Start/Pause button, NavigationBar tint |
| colorBackground | #FFFFFF | #101418 | Screen background (.systemBackground) |
| colorSurface | #F5F7FA | #1A1F26 | Cards, sheets, WorkoutListView rows |
| colorTextPrimary | #16202B | #EEF3F8 | Body text, headlines — contrast 16.5:1 (light), 16.6:1 (dark) |
| colorTextSecondary | #55627A | #A9B6C9 | Secondary text, interval labels — contrast 6.2:1 (light), 9.0:1 (dark) |
| colorAccent | #C2571A | #F0975A | Highlights, streak badges, rest-interval ring |
| colorSuccess | #2E7D32 | #66BB6A | Workout complete banner |
| colorWarning | #B45309 | #F5B454 | Paused-too-long nudge |
| colorBorder | #DDE3EA | #2A313B | Card dividers, input borders |

### 0.4 Project Configuration

| Config Item | Value |
|---|---|
| PRD Template Version | iOS PRD Ultimate v6.3 |
| Swift Version Target | Swift 6.1 |
| Architecture | MVVM + Clean Architecture |

#### 0.5 PREMIUM AESTHETIC DIRECTION (Phase 2M — mandatory)

##### 0.5.1 Emotional register & direction

| Field | Value |
|---|---|
| App category | Health & Fitness |
| Emotional register | calm-trustworthy |
| Why this register | Interval training already spikes heart rate and adrenaline; Tempo's Emotional Job (Section 5.2) is "so I feel steady, not rushed" — a calm register is the counterweight to the workout itself, not a decoration on top of it. |
| Visual identity direction | Minimal-luxury |
| Why this direction fits the persona | The Overwhelmed Beginner persona (5.1) associates cluttered fitness apps with failure; a single accent hue and generous negative space signal "this is simple enough to finish." |
| The ONE signature moment | The TimerView countdown ring: it breathes (scales 1.0→1.03→1.0 on a 4s loop) during rest intervals instead of sitting static, so rest reads as active recovery, not dead time. |

##### 0.5.2 Benchmarks

| App | What to learn from it | Currently verified |
|---|---|---|
| Streaks | single-tint discipline: one accent hue, status carried by ring fill not extra color | 02/02/2026 |
| Seconds Interval Timer — DO NOT COPY | dense settings-grid home screen with 12 visible controls; Tempo hides everything but Start behind one settings sheet | 02/02/2026 |
| Rejected approach for this category | Big countdown digits as the only focal element — we foreground the ring instead, because glanceability during a rep matters more than reading digits | — |

##### 0.5.3 Colour mood

| Field | Value |
|---|---|
| Primary hue family + reasoning | Deep blue (#1B4F8A) — signals steadiness and focus, avoids the adrenaline-red common in competitor timer apps |
| Accent strategy | Warm terracotta (#C2571A) marks the rest phase and streak badges only; never used for the Start/Pause primary action |
| Neutral temperature | Cool-neutral — pairs cleanly with the blue primary and reads calmer than a warm gray under gym lighting |
| Dark Mode strategy | Elevated-dark — colorSurface (#1A1F26) sits one step above colorBackground (#101418) so cards read as raised without pure black crush |
| Single-accent constraint? | Yes — terracotta is the only accent hue app-wide; success states use green only for the final completion banner, never mid-workout |

##### 0.5.4 Typography & iconography

| Field | Value |
|---|---|
| Heading font + weight + tracking | SF Pro Display · Semibold · tight — confident without shouting during a workout glance |
| Body font + weight | SF Pro Text · Regular — long-form readability for workout notes and settings |
| Numeric / data-heavy screens | SF Pro Rounded, monospaced digit — the countdown numerals cannot jitter in width as digits change |
| SF Symbols weight | .medium app-wide; .semibold only for the active tab icon |
| Custom icon set needed? | No — SF Symbols cover the full interval/rest/complete vocabulary |

##### 0.5.5 Motion personality → Section 14 derivation

| Field | Value |
|---|---|
| Motion personality | gentle & fluid (higher damping) |
| Consequence for AppSpring damping | dampingFraction raised roughly 0.04-0.07 above the reference baseline across all six springs (button 0.60→0.72, navigation 0.86→0.90) so nothing overshoots or snaps during a workout |
| Consequence for AppDuration | standard shifts from 0.3s to 0.32s and deliberate from 0.45s to 0.50s, giving the countdown ring and interval-complete transitions slightly more room to read as unhurried |
| Which preset carries the signature moment | AppMotion.successBounce — the rest-ring breathing loop plus the interval-complete bounce is the moment users describe as "calm" in testing |

##### 0.5.6 Premium signal checklist

| # | Signal | Concrete spec |
|---|---|---|
| 1 | Depth & elevation | Only colorSurface cards carry a 1pt border, zero shadow; the countdown ring on TimerView is flat with no elevation at all — depth is a two-tier system, not a shadow ladder |
| 2 | Purposeful micro-interaction | (a) TimerView ring breathes on rest, (b) WorkoutListView row scales to 0.98 on press, (c) SummaryView streak number counts up digit-by-digit on appear, (d) SettingsView toggle thumb has a soft overshoot |
| 3 | Empty / loading state | WorkoutListView empty state shows a single outlined ring illustration with "Build your first interval set" — not a generic spinner or blank list |
| 4 | Whitespace rhythm | 8/16/24/32pt spacing scale; WorkoutListView rowHeight 72pt, sectionGap 24pt — generous enough that the list never feels like a spreadsheet |
| 5 | Content-first chrome | Tab bar uses .ultraThinMaterial and fades to 60% opacity during an active timer countdown so the ring is the only thing competing for attention |

##### 0.5.7 Anti-patterns

| # | Prohibition | Why it's wrong for Tempo |
|---|---|---|
| 1 | No card has both a border AND a shadow — pick one per tier | Two depth cues on the same element reads as visual noise during a glance mid-set, the opposite of the calm register |
| 2 | No countdown beep or haptic fires more than once per second | Rapid haptics during Work intervals raise perceived urgency, undercutting the calm-trustworthy register the whole app is built on |
| 3 | No red used anywhere except the destructive-delete confirmation | Red on an active timer reads as "stop, something's wrong" — Tempo's rest/warning states use terracotta and amber instead |
| 4 | The Start button never changes size or position between states | A resizing primary action during a workout forces a re-locate under physical exertion; only its label and fill color may change |
| 5 | No screen shows more than 3 primary decisions without progressive disclosure | Directly enforces Cognitive Load Budget (5.4) — Overwhelmed Beginner abandons at the first cluttered screen |

##### 0.5.8 HIG anchors

| HIG page | The rule taken from it | Fetched |
|---|---|---|
| developer.apple.com/design/human-interface-guidelines/motion | "Use motion sparingly throughout your app, applying it consistently and for clear purposes such as giving people feedback... rather than for decoration." | 03/02/2026 |
| developer.apple.com/design/human-interface-guidelines/color | "Don't rely on color alone to communicate important information... Ensure your app looks great and remains usable in Dark Mode." | 03/02/2026 |

## Section 4 — APP OVERVIEW

| Field | Value |
|---|---|
| App Name | Tempo — 5 characters |
| Bundle ID | com.tempoapp.tempo |
| Platform | iOS 17+ (primary) │ iOS 18+ (preferred) |
| Min iOS Target | iOS 17.0 — Reason: SwiftData + @Observable coverage exceeds 92% of the fitness-app install base per App Store Connect Analytics |
| Target Users | The Overwhelmed Beginner |
| Core Value Proposition | A calm interval timer that removes decision fatigue from workout structure, so a beginner finishes a set instead of fiddling with settings |
| North Star Metric | completed interval sets per active week |
| D1/D7/D30 Retention Targets | D1 > 55% │ D7 > 32% │ D30 > 18% |
| Crash Rate Ceiling | < 0.1% of sessions (Apple Organizer 7-day rolling) |
| App Store Category (Primary) | Health & Fitness |
| Visual Identity Direction | Minimal-luxury: single-accent discipline, status carried by ring fill and weight, not extra color |
| Emotional Register | calm-trustworthy |
| The ONE Signature Moment | The TimerView countdown ring breathing during rest intervals |
| Monetization Model | Freemium — Tempo Pro subscription $4.99/month unlocks custom sound packs and unlimited templates |
| Out of Scope (V1) | Apple Watch companion app — Phase 2 │ Social sharing of workouts — not planned │ Nutrition tracking — business decision, out of category |

## Section 5 — USER RESEARCH & UX PSYCHOLOGY

### 5.1 User Personas

| PERSONA 1 | Maya — The Overwhelmed Beginner |
|---|---|
| Goals | Finish a 20-minute interval workout without checking a phone manual │ Build a 3-day/week habit │ Feel capable, not judged |
| Pain Points | Existing timer apps show 10+ settings on first launch │ Loses count of which interval she's on mid-set │ Abandons apps that beep harshly |
| Motivations & Emotions | Wants to feel capable, calm, not-judged |
| Tech Behavior | iPhone-only, uses 2-3 fitness apps casually, moderate comfort level |
| Representative Quote | "I just want to press one button and know what to do next." |
| Demographics (supplementary) | Age: 34 │ Occupation: Marketing coordinator │ Location: Austin, TX |

### 5.2 Jobs-to-be-Done Canvas

| Persona | Functional Job | Emotional Job + Design Implication |
|---|---|---|
| Overwhelmed Beginner | When I start a workout, I want to press one button and be guided through every interval automatically, so I can finish without decisions. | Emotion: calm, not-judged / Design: TimerView shows exactly one primary action at a time |

### 5.3 Emotional Journey Map

| Journey Phase | Target Emotion | UX Mechanism | Validation Signal |
|---|---|---|---|
| Discovery | intrigued, not overwhelmed | App Store screenshots show only the ring and one button | App Store conversion rate > 28% |
| First Value Moment | accomplished, calm | Completing the first 4-interval starter set, 2 taps from install | FVM completion > 60% |
| Regular Use | effortless, in-flow | Widget shows next interval without opening the app | D7 retention > 32% |

### 5.4 Cognitive Load Budget

| Screen | Decisions | Primary Action | Progressive Disclosure | Complexity |
|---|---|---|---|---|
| TimerView | 1 | Start/Pause ring — largest element on screen | Interval skip and settings hidden behind a single overflow icon | SIMPLE |
| WorkoutListView | 2 | Start button per template row | Template edit/duplicate/delete revealed only on swipe | SIMPLE |

## Section 9 — DOMAIN MODEL

### 9.1 Entities

| Entity | Key Attributes | Relationships |
|---|---|---|
| WorkoutTemplate | id: UUID (PK — security: public) / name: String (required, max: 60 — security: public) / createdAt: Date (default: .now — security: public) / isCustom: Bool (default: true — security: public) | → IntervalBlock (1:many, cascade delete) → WorkoutSession (1:many, nullify) |
| IntervalBlock | id: UUID (PK — security: public) / label: String (required, max: 40 — security: public) / durationSeconds: Int (required, 5...3600 — security: public) / kind: IntervalKind (see 9.2 — security: public) / order: Int (required — security: public) | → WorkoutTemplate (many:1) |
| WorkoutSession | id: UUID (PK — security: public) / templateId: UUID (required — security: public) / startedAt: Date (required — security: public) / completedAt: Date? (optional — security: public) / status: SessionStatus (see 9.2 — security: public) | → WorkoutTemplate (many:1, nullify) |
| UserPreferences | id: UUID (PK — security: public) / soundPackId: String (required — security: public) / proReceiptToken: String? (credential — security: Keychain(.proReceiptToken)) / hapticIntensity: Double (0.0...1.0 — security: public) | — |

### 9.2 State Machines

| WorkoutSession States | Specification |
|---|---|
| Valid States | scheduled / active / paused / completed / abandoned — exhaustive |
| Transitions | (scheduled) × [start] → active [guard: template.intervalBlocks.count > 0] / (active) × [pause] → paused [side effect: freeze elapsed timer] / (paused) × [resume] → active [guard: pausedFor < 30min else auto-abandon] / (active) × [finish] → completed [guard: currentIntervalIndex == lastIndex] / (active or paused) × [exit] → abandoned |
| Terminal States | completed, abandoned — no transitions out |
| Invalid Transition | throw AppError.validationFailed(field: "status", reason: "Cannot transition from completed to active") |

### 9.3 Domain Rules

| Rule ID | Component | Content |
|---|---|---|
| R-1.1.1 | Rule Name | Interval Auto-Advance |
| | Trigger | The countdown for the current IntervalBlock reaches 0 seconds remaining |
| | Pre-cond | WorkoutSession.status == .active. If violated → AppError.invalidState(reason: "Interval advanced while session inactive") |
| | Behavior | currentIntervalIndex += 1; if currentIntervalIndex > lastIndex, transition session to .completed; otherwise start the next IntervalBlock's countdown and fire AppMotion.successBounce + haptic notification(.success) |
| | Post-cond | Exactly one IntervalBlock is active at any moment; elapsedSeconds for the finished block is persisted to WorkoutSession history |
| | Exception | If the app was backgrounded across the boundary, recompute currentIntervalIndex from wall-clock time on foreground rather than resuming the stale in-memory index |
| | Test ID | UT-R111-01 |

### 9.4 Error Taxonomy

| Code | Trigger | AppError case + User Message + Recovery Action | Log | Gate |
|---|---|---|---|---|
| ERR-TIMER-001 | Session resumed after > 30 min paused | .sessionExpired / Msg: "This workout paused too long ago to resume." / Recovery: Offer to restart from interval 1 | INFO | G-06 |
| ERR-AUDIO-001 | Sound pack file missing from bundle | .audioAssetMissing(id:) / Msg: "That sound pack couldn't load. Switched to the default chime." / Recovery: Fallback to bundled default pack | WARN | G-06 |
| ERR-PERM-001 | Notification permission denied | .permissionDenied(.notifications) / Msg: "Turn on notifications in Settings to get interval alerts when Tempo is in the background." / Recovery: Deep link to iOS Settings | INFO | G-06 |

## Section 10 — DATA MODEL

### 10.1 @Model — WorkoutTemplate

```swift
@Model
final class WorkoutTemplate: Identifiable {
  @Attribute(.unique) var id: UUID          // PK — security: public
  var name: String                          // required, max:60 — security: public
  var createdAt: Date                       // default: .now — security: public
  var isCustom: Bool                        // default: true — security: public
  @Relationship(deleteRule: .cascade)
  var intervalBlocks: [IntervalBlock] = []
  @Relationship(deleteRule: .nullify)
  var sessions: [WorkoutSession] = []
}
```

### 10.2 @Model — WorkoutSession

```swift
@Model
final class WorkoutSession: Identifiable {
  @Attribute(.unique) var id: UUID          // PK — security: public
  var templateId: UUID                      // required — security: public
  var startedAt: Date                       // required — security: public
  var completedAt: Date?                    // optional — security: public
  var status: SessionStatus                 // see State Machine 9.2
  var currentIntervalIndex: Int             // default: 0 — security: public
}
```

### 10.3 KeychainKey Enum

```swift
enum KeychainKey: String {
  case proReceiptToken = "com.tempoapp.tempo.proReceiptToken"
  // Add ALL keys — NEVER use raw strings elsewhere
}
```

## Section 11 — FUNCTIONAL REQUIREMENTS

| Priority | Definition |
|---|---|
| P0 | MVP blocking — must ship. |
| P1 | Important — should ship in V1 if capacity allows. |
| P2 | Nice-to-have — does not block release. |

### EPIC E01 — Interval Timer Core

| Epic Field | Content |
|---|---|
| Epic Goal | Let a user run a full interval workout end-to-end with zero manual intervention between intervals |
| Epic KPI | FVM completion rate > 60% within first session |
| Domain Rules | R-1.1.1: Interval Auto-Advance |

#### Feature E01-F01 — Start a Workout Session

| Field | Content | Priority | Effort |
|---|---|---|---|
| User Story | As Maya, I want to tap Start on a template so I can begin the guided countdown without extra setup | 🔴 P0 | M |
| Context | Entry point from WorkoutListView; requires the template to have at least one IntervalBlock | | |
| Domain Rule Ref | Rule R-1.1.1 → enforced in TimerViewModel.advanceInterval() / AppError: AppError.invalidState on failure | | |
| API Contract | Local-only — no network call; state persisted via SwiftData | | |
| Acceptance Criteria | AC1 [UT-F001-01] Given a template with 4 intervals, When the user taps Start, Then TimerView pushes via AppMotion.screenEnter and the first interval's countdown begins immediately with haptic impact(.light) / AC2 [UT-F001-02] Given a template with zero intervals, When the user taps Start, Then the button is disabled and WorkoutListView shows "Add at least one interval to start" inline, no navigation occurs / AC3 [UT-F001-03] Given an active session backgrounded mid-interval, When the app returns to foreground, Then currentIntervalIndex is recomputed from wall-clock elapsed time, not resumed from the stale in-memory value | | |
| UI Spec | Ring / IntervalRingView / breathes on rest intervals / AppMotion.successBounce on interval change / notification(.success) — Start button / PrimaryButtonStyle / disabled if template.intervalBlocks.isEmpty / AppMotion.buttonPress / impact(.light) | | |
| Dependencies | WorkoutTemplate must exist with ≥ 1 IntervalBlock | | |

## Section 13 — REUSABLE COMPONENT CATALOG

### 13.1 UI Components

| Component | Protocol / Type | States | Accessibility / Notes |
|---|---|---|---|
| PrimaryButtonStyle | ButtonStyle | isLoading: Bool, isDisabled: Bool | label=action verb; trait=.button |
| IntervalRingView | View | phase: CGFloat, kind: IntervalKind | label="Interval progress"; trait=.updatesFrequently |
| SkeletonView | View | phase: CGFloat (shimmer 0→1) | isAccessibilityElement=false (decorative) |
| EmptyStateView | View | appeared: Bool | label=headline; hint="Double-tap to build a template"; trait=.staticText |
| ToastView | View | isVisible: Bool, style: .success/.warning/.error | Dismissed after 4s; VoiceOver announces on appear |

### 13.2 Service / Repository Protocols

| Protocol | Key Methods | Impl Class | Mock Class / Injected via |
|---|---|---|---|
| WorkoutTemplateRepository | fetchAll() / fetch(id:) / save(_:) / delete(id:) → Result<T, AppError> | WorkoutTemplateRepositoryImpl | MockWorkoutTemplateRepository / AppDependencies.templateRepository |
| SessionTimerService | start(_:) / pause() / resume() / finish() | SessionTimerServiceImpl | MockSessionTimerService / AppDependencies.timerService |

## Section 14 — MOTION LANGUAGE & EMOTION CONTRACT

> Gate G-03. Motion personality (0.5.5): gentle & fluid. Every value below is a
> deliberate departure from the reference baseline, not a copy of it.

### 14.1 Spring Tokens — AppSpring

| Token | Value (.spring(...)) | Reference baseline (gentle & fluid) | Use Case |
|---|---|---|---|
| AppSpring.navigation | [response: 0.44 / dampingFraction: 0.90 / blendDuration: 0] | 0.4 / 0.86 / 0 | NavigationStack push/pop, screen-level transitions |
| AppSpring.card | [response: 0.38 / dampingFraction: 0.84 / blendDuration: 0] | 0.35 / 0.80 / 0 | Card expand/collapse, template detail presentation |
| AppSpring.button | [response: 0.32 / dampingFraction: 0.72 / blendDuration: 0] | 0.3 / 0.6 / 0 | Start/Pause button press scale |
| AppSpring.list | [response: 0.48 / dampingFraction: 0.90 / blendDuration: 0] | 0.45 / 0.85 / 0 | Template list item appear stagger, reorder |
| AppSpring.modal | [response: 0.55 / dampingFraction: 0.92 / blendDuration: 0] | 0.5 / 0.88 / 0 | Settings sheet present/dismiss |
| AppSpring.success | [response: 0.42 / dampingFraction: 0.65 / blendDuration: 0] | 0.4 / 0.5 / 0 | Interval-complete and workout-complete bounce |
| **Derivation note** | Every dampingFraction was raised above the gentle & fluid baseline (0.5.5) so nothing overshoots visibly during a workout; success kept the most bounce of the six because it is the one moment allowed to feel celebratory. | — | — |

### 14.2 Duration Tokens — AppDuration

| Token | Value | Use Case |
|---|---|---|
| AppDuration.instant | 0.1s | Haptic echo, toggle state |
| AppDuration.fast | 0.2s | Icon swap, interval-kind color change |
| AppDuration.standard | 0.32s | Most transitions — default for un-specified animations |
| AppDuration.deliberate | 0.5s | Onboarding reveals, template creation walkthrough |
| AppDuration.skeleton | 1.6s looped | Skeleton shimmer cycle on WorkoutListView |

### 14.3 Named Presets — AppMotion

| Preset Name | Spring + Duration | Scope / Use | Haptic Pair |
|---|---|---|---|
| AppMotion.screenEnter | AppSpring.navigation / AppDuration.standard | NavigationStack push destination | none |
| AppMotion.screenExit | AppSpring.navigation / AppDuration.standard | NavigationStack pop source | none |
| AppMotion.listItemAppear | AppSpring.list + stagger 0.05s | WorkoutListView LazyVStack items; max 6 staggered | none |
| AppMotion.buttonPress | AppSpring.button scaleEffect(0.96) | Start/Pause and all tappable elements | impact(.light) |
| AppMotion.successBounce | AppSpring.success scaleEffect(1.2→1.0) | Interval complete, workout complete | notification(.success) |
| AppMotion.skeletonShimmer | AppDuration.skeleton linear loop | WorkoutListView and SummaryView loading states | none |
| AppMotion.errorShake | Custom keyframe ±8pt / 0.4s | Validation error on custom interval duration input | notification(.error) |

### 14.4 Motion Hierarchy Rules

| # | Rule | Enforcement |
|---|---|---|
| H-01 | Single Source of Truth | AppMotion.swift is generated from PRD Section 14. Do NOT edit the file manually. |
| H-02 | No Direct Animation API | FORBIDDEN: .animation(.easeIn). USE ONLY: .animation(AppMotion.xxx, value: state) |
| H-04 | Reduce Motion Required | @Environment(\.accessibilityReduceMotion) MUST be present in every View using a spring. Fallback = .opacity transition. |
| H-05 | Stagger Max 6 | List stagger cap: 6 items. Items 7+ appear instantly. |

### 14.5 Screen Animation Contracts

| Screen → Destination | Enter Preset | Exit Preset + Empty State |
|---|---|---|
| WorkoutListView → TimerView | AppMotion.screenEnter | AppMotion.screenExit / Empty: EmptyStateView with outlined ring illustration |
| WorkoutListView → Sheet (Settings) | System sheet (AppSpring.modal) | Swipe-down or "Done" dismiss |
| TimerView → SummaryView | AppMotion.screenEnter | AppMotion.screenExit / Empty: N/A — SummaryView always has session data |

### 14.6 Empty State Contracts

| Screen | Illustration | Headline | CTA |
|---|---|---|---|
| WorkoutListView | Outlined interval-ring SF Symbol | "Build your first interval set" | "Create a template" → TemplateEditorView |

## Section 15 — UX & DESIGN REQUIREMENTS

### 15.1 Design Principles

| # | Principle | Definition & Enforcement |
|---|---|---|
| DP-1 | Clarity First | Primary action always visually dominant. TimerView never shows more than the ring and one label. |
| DP-2 | Emotional Precision | Every interaction has a defined target emotion — see the Emotional Journey Map (5.3). |
| DP-7 | Accessible by Default | VoiceOver, Dynamic Type, Reduce Motion designed before code — see Section 19. |

### 15.2 HIG Compliance Checklist

| HIG Area | Requirement | Status | Gate |
|---|---|---|---|
| Navigation | NavigationStack with type-safe AppRoute enum. No string-based NavigationLink. | ✅ | G-09 |
| Color | Semantic color assets, adaptable for Dark Mode. Contrast ≥ 4.5:1 AA verified in Section 0.3. | ✅ | G-12 |
| Loading States | Skeleton instead of spinner for content on WorkoutListView. | ✅ | G-08 |

### 15.3 Design System

| Asset / Token | Source / Link / Specification |
|---|---|
| Spacing Tokens | 8 / 16 / 24 / 32pt — enum Spacing in DesignSystem.swift |
| SF Symbols weight | .medium app-wide |
| Density decision | comfortable → rowHeight 72pt, sectionGap 24pt |

## Section 16 — INTERACTION CHOREOGRAPHY

### 16.1 Gesture Vocabulary

| Gesture | Scope | Behavior & Conflicts |
|---|---|---|
| Tap | All tappable | AppMotion.buttonPress + haptic. Debounce 300ms prevents double-fire. |
| Long-press | Template rows | 0.4s threshold. Preview = TimerView at 0.7 scale. Context menu: Duplicate / Delete. |
| Swipe (horizontal) | WorkoutListView rows | Leading: Duplicate (green). Trailing: Delete (destructive, confirm required). |

### 16.5 Sheet / Modal Presentation

| Type | Condition | Dismiss / Behavior |
|---|---|---|
| .sheet | SettingsView, TemplateEditorView | detents: [.medium, .large]. interactiveDismissDisabled: true if unsaved edits. |
| .fullScreenCover | Onboarding | Cannot swipe to dismiss. Final step has an explicit "Get Started" button. |
| .confirmationDialog | Delete template | Destructive button: .destructive role. Cancel: always included, not default. |

## Section 17 — NATIVE iOS INTEGRATION

### 17.3 Deep Links

| URL Pattern | AppRoute Destination | Behavior / Notes |
|---|---|---|
| tempo://home | .home | Reset navigation stack to root |
| tempo://workout/{id} | .workout(id: UUID(uuidString: id)!) | Opens TimerView pre-loaded with the template; invalid UUID falls back to .home |

### 17.4 Push Notifications

| Notification ID | Trigger | Title / Body | Tap Action |
|---|---|---|---|
| notif_interval_ready | Scheduled workout reminder, 8am local | Title: "Tempo" / Body: "Your 20-minute sprint set is ready when you are." | → AppRoute.workout(id:) |

### 17.5 Spotlight Search

| Entity | Indexed Fields / Keywords |
|---|---|
| WorkoutTemplate | title: template.name │ keywords: ["interval","timer","workout"] │ thumbnailData: nil |

## Section 19 — ACCESSIBILITY SPECIFICATION

### 19.1 VoiceOver Reading Order

| Screen | VoiceOver Order | Label | Trait |
|---|---|---|---|
| TimerView | 1. Interval label / 2. Countdown ring / 3. Start/Pause button | 1. "Work interval, 3 of 8" / 2. "45 seconds remaining" / 3. "Pause workout" | 1. .header / 2. .updatesFrequently / 3. .button |

### 19.3 Color Contrast Ratios

| Element | Normal Contrast | Verification Tool |
|---|---|---|
| colorTextPrimary on colorBackground (Light) | 16.5:1 | Xcode Accessibility Inspector |
| colorTextPrimary on colorBackground (Dark) | 16.6:1 | Xcode Accessibility Inspector |
| colorTextSecondary on colorBackground (Light) | 6.2:1 | Xcode Accessibility Inspector |
| colorTextSecondary on colorBackground (Dark) | 9.0:1 | Xcode Accessibility Inspector |

### 19.4 Reduce Motion

| Rule | Enforcement |
|---|---|
| Global env | @Environment(\.accessibilityReduceMotion) injected into TimerView, WorkoutListView, SummaryView. |
| Fallback | AppMotion.successBounce falls back to an instant opacity swap when reduceMotion is on. |

## Section 20 — NON-FUNCTIONAL REQUIREMENTS

### 20.1 Performance

| Metric | Target | Measurement Tool |
|---|---|---|
| Cold launch time | < 400ms on iPhone 13 | Instruments Time Profiler |
| Countdown tick accuracy | ± 50ms drift over a 20-minute session on iPhone 13 | Manual stopwatch comparison |
| Crash rate | < 0.1% sessions (7-day rolling) | Xcode Organizer |

### 20.2 Security & Privacy Contract

| Field / Data | Classification | Storage Method | Logging Policy |
|---|---|---|---|
| proReceiptToken | Credential | Keychain(.proReceiptToken) | NEVER LOG. Cleared on subscription cancellation. |
| workoutTemplate.name | Public | SwiftData (not encrypted) | Safe to log. |

### 20.3 Network Security

| Endpoint / Base URL | Auth | Timeout / Cache Policy |
|---|---|---|
| api.tempoapp.com/v1/soundpacks | None (public CDN) | connect:5s / cache:.returnCacheDataElseLoad |

> TLS 1.2+ enforced via App Transport Security. NSAllowsArbitraryLoads = false.
