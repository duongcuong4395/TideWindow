# Feature: Custom Rule Editor (E04-F01)
> Slice of PROJECT_CONTEXT.md | Priority: P1 | Milestone: M2
> Source: PRD §11 Functional Requirements, verbatim. Domain rules: R-2.2.1, R-4.1.1
> The Acceptance Criteria below are the ONLY evidence /go and /review use to confirm this feature was implemented correctly.

#### Feature [E04-F01] — Custom Rule Editor

| Field | Content | Priority | Effort |
|---|---|---|---|
| User Story | As a Window Chaser, I want to write down the rule I already carry in my head for each spot, so the app stops guessing and starts checking. | 🟡 P1 (Pro) | L |
| Context | Opens with Stage + Gust only; progressive disclosure per Section 5.4 reveals height band, then direction arc, then cloud/light — in scoring-weight order. Live preview re-scores the next 20 windows as the user drags. |
| Domain Rule Ref | R-2.2.1 (the editor's fields are exactly the formula's inputs) │ R-4.1.1 (`isCustom` requires `.pro`) |
| API Contract | None — local computation against cached data. |
| Acceptance Criteria | AC1 [UT-F401-01] P1 — every threshold change re-scores the next 20 windows within 100 ms on iPhone 12 and updates the preview score bars via `AppMotion.verdictReveal`. AC2 [UT-F401-02] P1 VALIDATION — `gustCutoffKnots <= gustComfortKnots` → `AppError.validationFailed` with copy "Enter a gust cutoff above the comfort limit.", field focused, `AppMotion.errorShake` [+ `notification(.error)`]. AC3 [UT-F401-03] P1 UNSAVED_CHANGES — dismissing with a dirty draft → `.confirmationDialog` "Discard rule changes?" / destructive "Discard" / "Keep Editing". AC4 [UT-F401-04] P1 PERMISSION/ENTITLEMENT — a `.free` user opening the editor sees the preset read-only with a Pro lock and a single CTA to the paywall; no field is editable and no partial edit is possible. AC5 [UT-F401-05] P1 — the direction control is a draggable compass arc showing a live count "[N] of the next 20 windows pass", never a numeric bearing text field (Section 5.6 bridge). AC6 [UT-F401-06] P1 RTL — the compass dial does not mirror (bearings are geographic) but every label and the arc-width stepper do. |
| UI Spec | [Compass arc] / `BearingArcControl` / drag centre + pinch width / `AppSpring.card` / `impact(.light)` at each 5° detent — [Threshold stepper] / `ThresholdStepper` / ±1 unit, monospaced value / `AppDuration.instant` / `impact(.light)` — [Preview bars] / `ScoreBar` / live / `AppMotion.verdictReveal` / none |
| Figma | None — spec-driven |
| Dependencies | E02-F02 (scoring engine) │ E04-F02 (entitlement) |

