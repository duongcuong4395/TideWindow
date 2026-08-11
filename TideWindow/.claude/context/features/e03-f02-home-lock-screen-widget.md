# Feature: Home & Lock Screen Widget (E03-F02)
> Slice of PROJECT_CONTEXT.md | Priority: P1 | Milestone: M2
> Source: PRD §11 Functional Requirements, verbatim. Domain rules: R-2.3.1, R-2.5.2
> The Acceptance Criteria below are the ONLY evidence /go and /review use to confirm this feature was implemented correctly.

#### Feature [E03-F02] — Home & Lock Screen Widget

| Field | Content | Priority | Effort |
|---|---|---|---|
| User Story | As a Window Chaser, I want the next window on my Home Screen without opening anything, so the check costs zero taps. | 🟡 P1 | M |
| Context | `TimelineProvider` populated entirely from cached predictions — no network at render time, which is possible only because tide predictions are computed far ahead. |
| Domain Rule Ref | R-2.3.1 (ordering determines which window the widget shows) │ R-2.5.2 (staleness marking carries into the widget) |
| API Contract | None — reads the shared SwiftData store via an App Group. |
| Acceptance Criteria | AC1 [UT-F302-01] P1 — timeline entries every 30 minutes out to 48 hours, generated with zero network calls. AC2 [UT-F302-02] P1 EMPTY_STATE — no spots → widget shows "Add a spot" with a deep link to `.addSpot`. AC3 [UT-F302-03] P1 — `systemSmall` shows the single top-ranked window; `systemMedium` shows the top three. AC4 [UT-F302-04] P1 — tapping any row deep-links to `tidewindow://window/{uuid}`. AC5 [UT-F302-05] P1 — a `.tideOnly` window renders the partial marker in the widget too, never a bare score. AC6 [UT-F302-06] P1 RTL — the widget mirrors under `ar`. |
| UI Spec | [Widget row] / `WidgetWindowRow` / static / none (widgets do not animate) / none |
| Figma | None — spec-driven |
| Dependencies | App Group container shared with the main app → Section 24.2 |

