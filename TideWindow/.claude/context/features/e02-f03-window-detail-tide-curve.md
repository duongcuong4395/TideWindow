# Feature: Window Detail & Tide Curve (E02-F03)
> Slice of PROJECT_CONTEXT.md | Priority: P1 | Milestone: M2
> Source: PRD §11 Functional Requirements, verbatim. Domain rules: R-1.2.1, R-1.2.2, R-2.5.2
> The Acceptance Criteria below are the ONLY evidence /go and /review use to confirm this feature was implemented correctly.

#### Feature [E02-F03] — Window Detail & Tide Curve

| Field | Content | Priority | Effort |
|---|---|---|---|
| User Story | As a Coastal Surveyor, I want to see the curve, the bracketing extremes, the datum and the station, so that I can trust the number and cite it. | 🟡 P1 | L |
| Context | The signature-moment screen. `Canvas` + `TimelineView` tide curve with the accent Window Band; linked scrubber updating tide height, wind, gust and cloud together (borrowed device from Windy, Section 0.5.2). |
| Domain Rule Ref | R-1.2.1 (interpolated vs continuous curve) │ R-1.2.2 (datum display) │ R-2.5.2 (staleness marking) |
| API Contract | Harmonic stations only: `...&product=predictions&interval=6&datum=MLLW&units=metric` for a ±12 h span. Subordinate stations: no additional call; curve interpolated from `hilo` extremes. |
| Acceptance Criteria | AC1 [UT-F203-01] P1 — the Window Band renders as a `colorAccent` fill under the curve between `startAt` and `endAt`, filling left-to-right via `AppMotion.windowBandFill` driven by `TimelineView(.periodic(from:by: 1))` while `now` is inside the window. AC2 [UT-F203-02] P1 — scrubbing updates the tide height, wind speed, gust, and cloud readouts as one linked group, with `impact(.light)` at each whole-hour crossing. AC3 [UT-F203-03] P1 BOUNDARY — scrubbing to the exact `startAt` shows the interpolated height matching `midHeightMeters` computation to within 0.005 m. AC4 [UT-F203-04] P1 — a subordinate station renders the interpolated curve with a `.footnote` "Interpolated between published extremes" and the raw extremes marked as dots. AC5 [UT-F203-05] P1 — every numeral on screen carries unit + datum + fetch timestamp reachable in the same VoiceOver element (AP-05). AC6 [UT-F203-06] P1 ANIMATION — with `reduceMotion` the band renders at its correct current fill fraction statically and updates once per minute instead of continuously. |
| UI Spec | [Curve] / `TideCurveCanvas` / 1.5pt `colorPrimary` stroke, no gradient fill (AP-03) / `AppMotion.windowBandFill` / none — [Scrubber] / `ScrubHandle` / drag, monospaced readout / none (direct manipulation) / `impact(.light)` hourly — [Arm button] / `PrimaryButtonStyle` / pinned below curve / `AppMotion.buttonPress` / `impact(.light)` |
| Figma | None — spec-driven |
| Dependencies | E02-F01, E02-F02 |

