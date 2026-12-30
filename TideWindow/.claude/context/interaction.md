# Interaction Choreography — TideWindow
> Slice of PROJECT_CONTEXT.md | Read when writing View code (feature-algorithm.md PRE-STEP), FW-14
> Source: PRD §16 (Interaction Choreography), §17 (Native iOS Integration), §18 (Adaptive Layout & Platform Contract)

## Section 16 — INTERACTION CHOREOGRAPHY

> Gate G-10: Every list, form, sheet and gesture has a spec here. Missing spec = implementation cannot start.

### 16.1 Gesture Vocabulary

| Gesture | Scope | Behavior & Conflicts |
|---|---|---|
| Tap | All tappable elements | `AppMotion.buttonPress` + `impact(.light)`. Debounce 300 ms prevents double-fire (E01-F01 AC4). |
| Long-press | Spot rows (Spots tab), Window rows (Windows tab) | 0.4 s threshold. Context menu preview shows the next three windows as three `ScoreBar`s (0.5.6 micro-interaction e), `AppSpring.card`. Not used for primary discovery. |
| Horizontal drag | `TideCurveCanvas` scrubber | Activation threshold 8pt. Live readout updates during the drag (not on release). `impact(.light)` at each whole-hour crossing. **Conflict resolution:** the chart's gesture area is inset 12pt from the leading screen edge and uses `.highPriorityGesture` only inside that inset region, so the system interactive-pop swipe always wins at the edge. |
| Pinch | `BearingArcControl` | Adjusts arc width 10°–180°. Detent every 5° with `impact(.light)`. Does not conflict with scroll — the control disables the enclosing `ScrollView` while active via `.scrollDisabled(isAdjusting)`. |
| Swipe (horizontal) | Spot rows, Window rows | See 16.2. System swipe-back never overridden. Spring snap threshold 50% of row width. |
| Pull-to-refresh | Windows list, Spot Detail | Threshold 80pt. Success: checkmark draws + timestamp row crossfades at `AppDuration.fast` + `notification(.success)`. **No spinner at any point** (H-07). Subject to the 10-minute manual-bypass limiter (R-2.5.1). |
| Tab re-tap | All three tabs | At root: scroll to top. At depth: pop to root. See 17.2. |

### 16.2 List Swipe Actions

| List | Leading Action | Trailing Action(s) |
|---|---|---|
| Windows list (window rows) | SF: `bolt.horizontal` / colour: `colorAccent` / label: "Arm" / haptic: `impact(.medium)` / full-swipe: enabled. Shown only for `.go` and `.marginal` windows; `.skip` rows have no leading action | SF: `chart.xyaxis.line` / colour: `colorSecondary` / label: "Details" / full-swipe: disabled. **No destructive action** — a window is derived data and cannot be deleted |
| Spots list | SF: `pencil` / colour: `colorSecondary` / label: "Edit rule" / haptic: `impact(.light)` / full-swipe: enabled | Destructive: SF `archivebox` / colour: `colorWarning` / label: "Archive" / confirm: **not** required (archiving is reversible, R-4.1.3) / undo: a `ToastView` with "Undo" for 4 s. True delete lives only inside Spot Detail behind a `.confirmationDialog` |
| Access Points list | None — explicit | None — explicit. This list is read-only reference data |
| Station Picker list | None — explicit | None — explicit. Selection is by tap |

### 16.3 Keyboard & Form Handling

| Rule | Specification |
|---|---|
| Avoid | Keyboard overlapping content is FORBIDDEN. `.scrollDismissesKeyboard(.interactively)` plus `ScrollView` bottom padding equal to the keyboard inset on every form. |
| Focus | **Add Spot step 1** — spot name field: `.focused` on appear, `.submitLabel(.next)` → search field, `.textInputAutocapitalization(.words)`, `.autocorrectionDisabled(false)`. **Search field**: `.submitLabel(.search)`, `.keyboardType(.default)`, `.autocorrectionDisabled(true)` (place names). **Rule Editor name field**: `.focused` NOT on appear (the thresholds are the point, not the name), `.submitLabel(.done)`. **Threshold fields**: `.keyboardType(.decimalPad)`, `.submitLabel(.done)` — decimal pad has no return key, so the toolbar "Done" is the only dismissal and is therefore mandatory here. |
| Toolbar | Every form has `.toolbar { ToolbarItemGroup(placement: .keyboard) }` with "Done" trailing. On the Rule Editor, additionally "Previous"/"Next" chevrons because it has more than two fields. Always shown, never conditionally hidden. |
| Validation | Real-time with a 300 ms debounce for threshold fields; `onBlur` for the name field. `colorWarning` border + `exclamationmark.triangle` symbol + error text below the field. Summary only after a failed submit. |
| Submit | Submit button shows an inline `ProgressView` replacing its label (the one sanctioned spinner, H-07), fields become read-only, disabled during submit, re-enabled on error with the form contents preserved. |

### 16.4 Form Submission Flow

| State | UI / Behavior |
|---|---|
| Idle | Submit enabled only when every required field is valid. Pending validation = disabled, not enabled-then-rejected. |
| Loading | Label → `ProgressView`. Fields read-only. Double-submit prevented by `.disabled(isSubmitting)` set synchronously on the first tap (E01-F01 AC4, E04-F02 AC6). Back navigation blocked. |
| Success | `AppMotion.successBounce` + `notification(.success)` → dismiss or advance within 800 ms. |
| Error | `AppMotion.errorShake` + `notification(.error)` → inline error below the offending field, focus moved to it, submit re-enabled. **The form is never cleared.** |

### 16.5 Sheet / Modal Presentation

| Type | Condition | Dismiss / Behavior |
|---|---|---|
| `.sheet([.large])` | Add Spot, Rule Editor, Paywall | Add Spot and Rule Editor: `.interactiveDismissDisabled(isDirty)` + `.confirmationDialog` on attempted dismiss. Paywall: `.interactiveDismissDisabled(false)` always — a paywall that traps the user is a review rejection and a trust failure. |
| `.sheet([.medium])` | Factor Breakdown, Provenance, Outcome Prompt, Arm pre-prompt | Freely dismissible; read-only or optional content. Outcome Prompt deliberately has no dirty guard (E02-F02 AC9). |
| `.fullScreenCover` | Onboarding | Cannot swipe to dismiss. Exit only via completing step 3 or "Skip for now" on step 1. |
| `.alert` | None in V1 | Deliberately unused. Every error in Section 9.4 has an inline recovery surface; an alert would interrupt a decision the user is mid-way through making. |
| `.confirmationDialog` | Discard spot / discard rule changes / replace armed window / delete spot | Destructive button uses `.destructive` role and is listed first per iOS convention with Cancel always present and last. Copy is stated verbatim in the relevant AC. |

## Section 17 — NATIVE iOS INTEGRATION

> Gate G-11: Deep links, notifications and Live Activities must be verified on a physical device.

### 17.1 Navigation Bar & Title

| Screen | Navigation Title | Display Mode / Right Items |
|---|---|---|
| Windows | "Windows" | `.inline` — the ranked list owns the first paint (0.5.6 row 5). Right: none. Background hidden at scroll offset 0, materialises to `.thinMaterial` above 8pt |
| Spot Detail | "[Spot name]" | `.inline` │ Right: "Edit" → `.ruleEditor(spotId:)` |
| Factor Breakdown | "Score breakdown" | `.inline` (sheet) │ Right: "Done" |
| Provenance | "[Station name]" | `.inline` (sheet) │ Right: "Done" |
| Spots | "Spots" | `.inline` │ Right: "+" → `.addSpot(prefill: nil)` |
| Add Spot | "New Spot" | `.inline` (sheet) │ Left: "Cancel" │ Right: "Next" / "Save" on step 3 |
| Station Picker | "Choose Station" | `.inline` │ Right: none |
| Access Points | "Access" | `.inline` │ Right: none |
| Rule Editor | "[Rule name]" | `.inline` (sheet) │ Left: "Cancel" │ Right: "Save" |
| Outcome Prompt | none | sheet with no navigation bar │ "Skip" as a `.footnote` text button |
| Settings | "Settings" | `.inline` │ Right: none |
| Data Sources | "Data Sources" | `.inline` │ Right: none |
| Paywall | none | sheet with no navigation bar │ Close "✕" top-trailing, 44×44pt |
| Onboarding | none | fullScreenCover, no bar │ "Skip for now" `.footnote` on step 1 only |

> Every title above is `.inline`. There is no `.large` title in this app: `.large` consumes 52pt of vertical space that on Windows would push the second-ranked window below the fold on an iPhone SE, and the screen's job is comparison.

### 17.2 Tab Bar

| Tab # | Icon (SF Symbol) | Label | Badge / Re-tap Behavior |
|---|---|---|---|
| Tab 1 | `water.waves` / `water.waves` (selected uses `colorAccent` tint at the same `.medium` weight) | "Windows" | Badge: **none, ever** (0.5.6 row 5) / Re-tap at root: scroll to top; at depth: pop to root |
| Tab 2 | `mappin.and.ellipse` / `mappin.circle.fill` | "Spots" | Badge: none / Re-tap at root: scroll to top; at depth: pop to root |
| Tab 3 | `gearshape` / `gearshape.fill` | "Settings" | Badge: none / Re-tap at root: scroll to top; at depth: pop to root |

### 17.3 Deep Links

| URL Pattern | AppRoute Destination | Behavior / Notes |
|---|---|---|
| `tidewindow://windows` | `.windows` | Reset the navigation stack to root |
| `tidewindow://window/{uuid}` | `.spotDetail(spotId:focusWindow:)` | From widget and Live Activity. Resolves the window's owning spot, resets to root, pushes detail, scrolls the band into view. If the window has expired: open the spot scrolled to the next window with a `.footnote` "That window has passed". Invalid UUID → `.windows` |
| `tidewindow://spot/{uuid}` | `.spotDetail(spotId:focusWindow: nil)` | Works on cold launch; derives that spot first so the screen paints with real data (E02-F01 AC11). Unknown UUID → `.spots` |
| `tidewindow://spot/add?lat={d}&lon={d}` | `.addSpot(prefill:)` | Coordinates truncated to 4 dp on ingestion (R-1.1.2). If onboarding is incomplete, the link is queued and executed immediately after onboarding rather than dropped (E01-F01 AC11) |
| `tidewindow://settings/sources` | `.dataSources` | Target of the attribution links |

> No deep link requires authentication — the app has no accounts. Pro-gated destinations open and then present the paywall in context rather than refusing the link.

### 17.4 Push Notifications

| Notification ID | Trigger | Title / Body (final copy) | Tap Action |
|---|---|---|---|
| `WINDOW_LEAD` | Scheduled locally at arm time, fires at `startAt − armLeadMinutes` | Title: "Opens in [N] min · [Spot name]" / Body: "Score [S] · [stage], gust [G] kt [direction]" | → `.spotDetail(spotId:focusWindow:)` |

> This is the **only** notification the app can construct (R-3.2.1, AP-06). Permission is requested at first arm, behind the pre-prompt specified in E03-F01 AC5, never at launch. Denial fallback: the window still arms and the Live Activity still runs; the app never re-prompts and never nags.

### 17.5 Spotlight Search

| Entity | Indexed Fields / Keywords |
|---|---|
| Spot | `title`: spot.name │ `contentDescription`: "[station name] · [rule name]" │ `keywords`: [spot.name, station.name, station.id, rule.name] │ `thumbnailData`: nil │ Indexed on transition to `active`; de-indexed on archive or delete. **Coordinates are never indexed** — Spotlight items are not covered by the app's own encryption (Section 20.2) |

### 17.6 Quick Actions

| Action | SF Symbol | Deep Link / AppRoute |
|---|---|---|
| "Add a Spot" | `mappin.and.ellipse` | `AppRoute.addSpot(prefill: nil)` |
| "Next Window" | `water.waves` | `AppRoute.spotDetail` for the current top-ranked window, resolved at launch; falls back to `.windows` if none |

### 17.7 Widgets (WidgetKit)

| Field | Spec |
|---|---|
| Widget Sizes | `systemSmall` (top window), `systemMedium` (top three), `accessoryRectangular` (Lock Screen: top window, one line), `accessoryInline` (Lock Screen: "[Spot] [start time]") |
| Timeline Strategy | `.after(date)` — entries every 30 minutes out to 48 hours, regenerated on app foreground and on any arm/disarm. **Zero network at render time**: all entries are computed from cached `TideExtreme` and `ForecastSample` rows in the App Group container |
| Intent Configuration | `AppIntentConfiguration` with one parameter: "Spot" — `nil` means "best across all spots" (default), or the user pins one specific spot |

## Section 18 — ADAPTIVE LAYOUT & PLATFORM CONTRACT

### 18.1 iPad Adaptation

| iPad Scenario | Layout Behavior |
|---|---|
| Regular width (iPad) | `NavigationSplitView` with `.columnVisibility(.doubleColumn)`: sidebar = the ranked Windows list; detail = Spot Detail with the tide curve at full width. The tab bar collapses into sidebar sections. |
| Compact width (iPhone, iPad Slide Over) | `NavigationStack` single column, tab bar visible. Every screen works standalone. |
| Multi-tasking (50/50, 1/3) | Compact fallback. Minimum content width 320pt: below that the tide curve drops its y-axis labels (retaining the accessible chart descriptor) rather than compressing the plot area. |

### 18.2 Safe Area & Home Indicator

| Rule | Enforcement |
|---|---|
| Content insets | `.safeAreaInset(edge: .bottom)` for the pinned "Arm Window" button on Spot Detail. Bottom padding is never hardcoded. |
| Home indicator | ≥ 34pt clearance. `.ignoresSafeArea()` used only by the map on Add Spot step 1, never by a data surface. |
| Keyboard safe area | `.scrollDismissesKeyboard(.interactively)` on every form; the submit button is never covered. |

### 18.3 Dynamic Island

| State | Content |
|---|---|
| Compact leading | `water.waves` symbol, `.medium`, `colorAccent` when the window is currently open, `colorTextSecondary` before it opens |
| Compact trailing | Countdown via `Text(timerInterval:countsDown:)`, `.monospacedDigit()` |
| Minimal | `water.waves` symbol only |
| Expanded | Leading: spot name `.headline`. Trailing: tide height with unit and datum via `MeasurementText`. Bottom: the Window Band at 6pt with `AppMotion.windowBandFill`, plus gust `.footnote`. **No control that resembles a button** (HIG-03) |

### 18.4 Orientation

| Screen | Portrait | Landscape |
|---|---|---|
| Windows | Supported | Supported — the list keeps a max content width of 560pt and centres, rather than stretching rows across an iPad's full width |
| Spot Detail | Supported | Supported — the tide curve gains height priority and the factor breakdown moves alongside it |
| Add Spot (map) | Supported | Supported |
| Onboarding | Supported | Supported |
| Live Activity / widget | System-controlled | System-controlled |

