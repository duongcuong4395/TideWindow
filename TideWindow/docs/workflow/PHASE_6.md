# PHASE_6: UI Polish v4.3 (MASSIVELY UPGRADED · v25.0 adds divergence + visual QA)
> Slice of `docs/BUILD_WORKFLOW.md` (v25.2 Workflow Slicing) — `/go` reads ONLY this file
> for the current phase. Index + the rule for which slice to load: `docs/BUILD_WORKFLOW.md`.

---

## PHASE_6: UI Polish v4.3 (MASSIVELY UPGRADED · v25.0 adds divergence + visual QA)
**skills_needed:**
- `skills/ui/design-direction/SKILL.md`  ← v25.0: re-read the thesis BEFORE polishing;
   this phase is where direction gets quietly sanded off by consistency sweeps
- `skills/ui/5-steps/SKILL.md`
- `skills/ui/swiftui-design-principles/SKILL.md`
- `skills/ui/swiftui-view-refactor/SKILL.md`
- `skills/ui/critical-reasoning/SKILL.md`
- `skills/ui/writing-for-interfaces/SKILL.md`

---

### TASK_6.0: emotion-audit (NEW — run FIRST in Phase 6)
**type:** prompt_execute
**action:**
```
Read skills/ui/5-steps/SKILL.md and skills/ui/critical-reasoning/SKILL.md.

For EACH screen in the app, answer these 10 questions:

DELIGHT AUDIT:
  □ Q1: First impression — does the screen make the user want to stay?
        NO → add hero animation / gradient / visual hook on appear
  □ Q2: Every tap acknowledged within 100ms?
        NO → add scaleEffect press + HapticFeedback.impact(.light)
  □ Q3: Celebration moment for key achievements (save, complete, purchase)?
        NO → add success animation (checkmark bounce, confetti, glow)
  □ Q4: Every empty state tells a story and guides the user?
        NO → add EmptyStateView(symbol:headline:body:ctaTitle:ctaAction:)
  □ Q5: List items appear with stagger animation?
        NO → add opacity/offset stagger with AppMotion.listItemAppear, staggered by AppMotion.staggerInterval (H-05 cap: AppMotion.staggerCap)

INFORMATION ARCHITECTURE:
  □ Q6: Most important action is visually dominant?
        NO → audit button hierarchy (primary vs secondary vs ghost)
  □ Q7: All text readable at Dynamic Type Accessibility XXL?
        NO → fix font to .font(.body) not .font(.system(size:17))
  □ Q8: Navigation intuitive without tutorial?
        NO → add contextual hints or tooltips on first launch

POLISH:
  □ Q9: Loading states better than a spinner? (shimmer preferred)
        NO → replace every ProgressView with SkeletonView
  □ Q10: Transitions feel physically natural (spring not linear)?
         NO → replace .easeInOut with AppMotion spring presets

Fix ALL issues. CHECKPOINT + COMMIT after each screen.
```

**v25.0 addition — Step B: DIVERGENCE (top 3 screens only)**
```
The 10 questions above are a floor sweep: fixed question, fixed remedy. They
raise a bad screen to adequate. They cannot raise an adequate screen to good,
because there is no step where an alternative is ever considered.

For the 3 highest-traffic screens ONLY (cost control — this is not free):

  1. Read .claude/context/design-vocabulary.md (contract) and
     .claude/context/design-direction.md (thesis).
  2. For each screen, check CONFORMANCE to the vocabulary — including every
     line in its "Rejected — do NOT reintroduce" section.
  3. Fix violations against the vocabulary.

  ⚠️ v26 — THE DIVERGENCE STEP THAT USED TO LIVE HERE HAS BEEN DELETED.
  v25.2's TASK_6.0 Step B asked for two alternative compositions on up to three
  screens, rendered and compared, at the END of the build. That was the only
  generative step in the entire framework and it was in the worst possible
  place: after twenty screens were already built (so it could not govern them),
  on a sample too small to set a vocabulary, and immediately before TASK_6.1's
  component-extraction sweep sanded the distinctive parts back off.
  It now runs as PHASE 3.5, before Phase 4, where the same spend governs every
  screen instead of auditing three. Phase 6 goes back to being what it should
  always have been: conformance, not exploration.
  See docs/workflow/PHASE_3.5.md.

### TASK_6.1: ui-consistency-audit (UPGRADED)
**type:** prompt_execute
**action:**
```
Read skills/ui/swiftui-design-principles/SKILL.md
Read skills/ui/swiftui-view-refactor/SKILL.md

Technical consistency sweep:
  □ Zero Color() literals (all use AppColors)
  □ Zero .font(.system(...)) (all use AppFonts)
  □ Zero hardcoded animation durations (all use AppMotion presets)
  □ Zero hardcoded padding numbers (all use AppTheme.spacing tokens)
  □ Zero hardcoded corner radii (all use AppTheme.radius tokens)
  □ Zero AnyView wrappers
  □ Zero @StateObject / @ObservableObject
  □ Zero NavigationLink with string destinations (use AppRoute)
  □ Every List/ForEach has stable, unique ID

View refactor sweep:
  □ Any body > 150 lines → extract named subviews
  □ Any repeated UI (≥2 occurrences) → extract to Component
  □ Any inline button style → extract to ButtonStyle

Fix ALL. CHECKPOINT + COMMIT after each file.
```

---

### TASK_6.2: dark-mode-verify (same as v4.2)
**action:**
```
For each screen: all colors via AppColors (adaptive), no hardcoded hex
Check images/icons for dark mode variants in Assets.xcassets
Test in Simulator with Appearance Override: Dark
```

---

### TASK_6.3: accessibility-audit (same as v4.2 + reduced motion)
**gate:** FW-6 — `bash scripts/gate-run.sh FW-6`
**skill:** `skills/quality/ios-accessibility/SKILL.md`
**action:**
```
Read skills/quality/ios-accessibility/SKILL.md
VoiceOver: labels, hints, values, traits on every interactive element
Dynamic Type: test at Accessibility XXL — no text truncated, no overlap
Reduced Motion: @Environment(\.accessibilityReduceMotion) on ALL animations, applied
  via AppMotion.respecting(_:reduceMotion:) — H-04 (not the UIKit global)
Minimum tap target: 44×44pt on every tappable element
Color contrast: 4.5:1 minimum for body text, 3:1 for large text
```

---

### TASK_6.4: writing-for-interfaces (NEW)
**skill:** `skills/ui/writing-for-interfaces/SKILL.md`
**action:**
```
Read skills/ui/writing-for-interfaces/SKILL.md

Audit every user-facing string:
  □ Button labels: verb-first ("Save Changes" not "Changes Save")
  □ Error messages: actionable ("Check your connection and try again")
  □ Empty states: motivational ("No tasks yet — add your first!")
  □ Confirmations: clear consequence ("Delete" not "OK" on destructive)
  □ Loading: informative ("Loading your profile...")
  □ Success: celebratory ("Saved!" "Done!" "All set!")

All strings → Localizable.strings
Zero hardcoded English strings anywhere in View files.
Fix ALL. CHECKPOINT + COMMIT.
```

---

### TASK_6.5: animation-polish (NEW)
**type:** prompt_execute
**action:**
```
Animation quality pass on ALL screens:

MICRO-INTERACTIONS:
  □ Every Button → scaleEffect(0.97) + AppMotion.buttonPress + HapticFeedback.impact
  □ Every Toggle → spring state change animation
  □ Pull-to-refresh → verify natural feel

APPEAR ANIMATIONS:
  □ Every List → stagger opacity+offset with AppMotion.listItemAppear, staggered by AppMotion.staggerInterval (H-05 cap: AppMotion.staggerCap)
  □ Every Sheet/Modal → AppSpring.modal
  □ Every Screen appear → meaningful entry (not just snap in)

SUCCESS/ERROR FEEDBACK:
  □ Success action → scale bounce (1.0→1.15→1.0) + checkmark + .success haptic
  □ Error (form/input) → horizontal shake ±8pt × 3 cycles + .error haptic
  □ Warning → subtle pulse + .warning haptic

HERO TRANSITIONS (where applicable):
  □ List → Detail: matchedGeometryEffect on image/title

REDUCED MOTION:
  □ Every withAnimation wrapped with AppMotion.respecting(_:reduceMotion:), the
    reduceMotion value coming from @Environment(\.accessibilityReduceMotion) — H-04
  □ Reduced motion = opacity-only (no scale, no offset)

Fix ALL. CHECKPOINT + COMMIT after each screen.
```

---

### TASK_6.6: string-catalog-audit (NEW v4.4)
**type:** prompt_execute
**skill:** `skills/ui/writing-for-interfaces/SKILL.md`
**action:**
```
Read skills/ui/writing-for-interfaces/SKILL.md

VERIFY all String(localized:) keys have entries in Localizable.xcstrings:
  □ Build the app — Xcode shows ⚠️ for missing keys → must reach 0
  □ Zero NSLocalizedString() anywhere:
    grep -rn "NSLocalizedString" --include="*.swift" → must be empty
  □ Zero hardcoded English strings in View bodies:
    grep -rn '"[A-Z][a-z]' --include="*.swift" | grep -v "//\|xcconfig\|SKILL\|Test"
    → Review each match — move to xcstrings if user-facing

COPY AUDIT (per writing-for-interfaces SKILL.md):
  □ Button labels: verb-first ("Save Changes" not "Changes")
  □ Empty state headlines: motivational ("No workouts yet — start your first!")
  □ Error messages: actionable + kind ("Check your connection and try again")
  □ Destructive confirmations: clear consequence ("Delete Account" not "OK")
  □ Success moments: celebratory ("Saved!" "Done!" "All set!")
  □ Loading messages: informative ("Loading your profile...")
  □ Onboarding: benefit-led ("Track your progress" not "This app tracks progress")

Fix ALL copy issues. Update Localizable.xcstrings.
CHECKPOINT + COMMIT.
```

---

### TASK_6.7: visual-verification-sweep (NEW v25.0 — FW-GATE-16)
**type:** prompt_execute
**action:**
```
Every audit in Phase 6 above reads source code. This one looks at pixels.

FOR EACH screen in the app:
  1. bash scripts/ui-visual-capture.sh <Scheme> <ScreenName>
     → 4 renders: Light/Dark x Default/AX5 Dynamic Type
  2. READ all four PNGs with the Read tool. Capturing is not verifying.
  3. Complete the 7-question verdict table in the generated MANIFEST.md,
     scored against .claude/context/design-direction.md
  4. Failures on Q1 (thesis), Q2 (anti-pattern) or Q4 (density) are DESIGN
     violations — fix them against the direction, not by satisfying a lint
  5. Once clean: bash scripts/ui-visual-capture.sh --baseline <ScreenName>

WHY THIS IS LAST IN PHASE 6, NOT FIRST:
  TASK_6.1's "extract any repeated UI to a Component" sweep is exactly the
  step that genericises a deliberately single-use signature component. Running
  visual verification AFTER it catches that regression. Check the GATE 8
  exception list in design-direction.md before accepting any Phase 6 refactor.

NO SIMULATOR HOST:
  Record "FW-GATE-16: INCONCLUSIVE (no simulator host)" in CHECKPOINT.md.
  Do NOT record it as PASSED. Those are different facts.
```
**checkpoint_after:** each_screen
**git_commit_after:** each_screen

---

---

### TASK_6.8: ui-polish-pass (NEW v25.2 — FW-GATE-18, the only gate a screen can FAIL for being ugly)
**type:** subagent_dispatch
**agent:** `@ui-reviewer`
**gate:** FW-18 (Aesthetic Verdict) — `bash scripts/gate-run.sh FW-18`

**WHY THIS TASK EXISTS**
Every aesthetic check the framework had before v25.2 was either a grep or a
self-assessment:

| Check | What it actually does |
|---|---|
| FW-GATE-10 | greps 7 banned string literals |
| FW-GATE-11 | greps `.system(size:` / `Color(red:` — token compliance |
| FW-GATE-12 | tap-target dimensions |
| FW-GATE-13/14 | manual self-attestation into CHECKPOINT.md |
| FW-GATE-15 | checks the direction DOCUMENT, never the code |
| FW-GATE-16 / TASK_6.7 | reads renders — but the same context that wrote them |
| `/review` Layer 4 | 8 presence checks: is scaleEffect there? is the haptic there? |

Presence of a token is not quality. Every one of those is satisfiable by a
screen that is correct, accessible, instrumented, and indistinguishable —
which is `design-direction.md`'s own diagnosis of the failure mode. And
TASK_6.7 asks the author to grade its own homework, which is the one thing a
review must not be.

`@ui-reviewer` has existed for many versions, was given eyes in v25.0
(`ui-visual-capture.sh` + WebFetch), and **is invoked by nothing**: `grep -rn
"@ui-reviewer"` across `go.md` and this file returned zero hits before v25.2.
This task is the wiring.

**ACTION**
```
Dispatch @ui-reviewer as a SUBAGENT (separate context — it did not write this
code and cannot be anchored by having written it).

Scope: every screen in the app. Signature screens and the top 3 by traffic get
the full 4-render treatment; the rest get Light/Dark at default type.

The subagent is READ-ONLY BY CONSTRUCTION: its `tools:` are
Read, Grep, Glob, Bash, WebFetch — no Write, no Edit.
It returns a verdict; it does not change code and it does not touch
PROGRESS.md or CHECKPOINT.md.

⚠️ SINGLE-WRITER RULE (docs/WORKING-EFFICIENTLY.md §1): PROGRESS.md and
CHECKPOINT.md are the loop's program counter. Two writers corrupts it. The
MAIN LOOP parses the verdict below and writes the state. Never delegate that.

Expected return shape, per screen:
  SCREEN: [name]
  BASIS: [visual — N renders read | source-only — visual deferred]
  VERDICT: PASS | FAIL | INCONCLUSIVE
  THESIS:        [expressed / not — what reads wrong]
  ANTI-PATTERN:  [none / names the violated bullet verbatim]
  DENSITY:       [matches / measured Npt vs decided Npt]
  SIGNATURE:     [present and intact / genericised by TASK_6.1 / absent]
  FINDINGS:      [file:line → what to change, against which direction section]
```

**MAIN LOOP handling of the verdict**
```
PASS         → record in CHECKPOINT.md, continue.
FAIL         → for each finding, append a real task to PROGRESS.md
               (status ⏳ PENDING, Context column → context/design-direction.md),
               cite the violated direction bullet in the task name, then work
               them. Phase 7 does NOT start with an open FAIL.
INCONCLUSIVE → no simulator host, or no design-direction.md. Record the reason.
               Do NOT convert to PASS. That collapse is the exact bug class
               scripts/lib/gate-preflight.sh was built to retire.

Bound it with the existing counters (go.md 0.1d): MAX_GATE_RETRIES = 2 per
screen. A screen failing the aesthetic verdict a third time is a DIRECTION
problem, not a code problem — re-read design-direction.md and consider whether
the thesis itself is wrong before touching the View again.

v26.1 (F-12): if the FAIL is on the SIGNATURE line — "genericised by TASK_6.1"
or "absent" — read `skills/ui/signature-effects/SKILL.md` before reworking.
That is the one screen permitted bespoke Metal effects, phaseAnimator /
keyframeAnimator choreography and a custom Layout, and the one place FW-11
accepts a `// DESIGN: signature — <reason>` tag. Applying it to a screen the
direction did NOT nominate does not fix a FAIL — it produces a second
signature moment, which is arithmetically the same as having none.
```

**COST — read this before running it on 20 screens**
This is the most expensive task in the pipeline: a top-tier model reading 4
PNGs per screen, plus a rework loop. That is the intended trade. Control it by
scope (signature + top 3 get the full treatment), not by lowering the bar.
`@ui-reviewer` runs `effort: high` on purpose — a cheap aesthetic judgment is
worth approximately nothing.

**PREREQUISITE — untested path**
`ui-visual-capture.sh`'s `xcrun simctl` path has never been run on a real
macOS host (`docs/WORKING-EFFICIENTLY.md` §6 item 1). Verify it manually once
before trusting this gate. Until then it will honestly report INCONCLUSIVE,
which is the correct behaviour and not a pass.

**checkpoint_after:** each_screen
**git_commit_after:** each_screen (marker: `[gate-pass]` only on PASS)

---
