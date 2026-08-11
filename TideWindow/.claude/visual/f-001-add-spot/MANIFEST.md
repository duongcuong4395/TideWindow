# F-001 Add Spot — FW-GATE-16 evidence

Driven on a booted iPhone 15 Pro (iOS 17.5) with real interaction, not just
launched. Every PNG below was READ, not merely captured — which is the whole
distinction FW-16 exists to enforce.

| # | Render | What it proves |
|---|---|---|
| 01 | WRONG-SCREEN-before-sheet-wiring | **Kept deliberately.** `-screen addSpot` set `presentedSheet` and no modifier consumed it, so the capture "succeeded" showing the Windows placeholder. This is what a passing capture of the wrong screen looks like. |
| 02 | correct-but-CTA-looks-enabled | Screen renders, but "Next" is disabled and fully saturated — a custom ButtonStyle gets no disabled appearance for free (§19.3). |
| 03 | verified-disabled-CTA | Fix verified: disabled reads at 0.38 opacity. |
| 04 | step1-name-CTA-still-disabled | Name entered, no pin — CTA correctly still disabled. Proves the guard is per-field, not per-screen. |
| 05 | step1-pin-placed-CTA-enabled | Pin dropped and labelled. **Tinted `colorPrimary`, not accent** — the vocabulary allows the Window Band plus ONE accent control, and that budget belongs to the CTA. |
| 06 | step2-real-stations | Binding ran against the REAL 3,499-station bundled index. Shelter Cove 9418024 harmonic at 21.0 km selected as nearest (R-1.1.1). Subordinate stations labelled "subordinate, interpolated" so R-1.2.1 degradation is visible BEFORE the user commits. |
| 07 | step3-presets | Three presets with thresholds visible (§5.3 requires the numbers be shown). "Save" disabled until one is picked. |

## Vocabulary compliance, confirmed against pixels

- **R-1 no card per list row** — both lists are flat rows on Tier 0 with hairline
  dividers. Not cards.
- **Emphasis by weight and position, never hue** — the selected station is
  Semibold with a filled checkmark; the unselected are Regular with an outline.
  No tint carries state.
- **One accent element per step** — only the primary CTA.
- **Density** — rows exceed the 64pt minimum, margins 16pt, section gaps 24pt.
- **Monospaced columnar values** — distances align down the column.

## Note, not a defect

The simulator's region is non-English: map labels render in Vietnamese and
distances use a comma decimal separator ("21,0 km"). That is `Measurement
.formatted` honouring the device locale, which §20.6 requires. It is evidence
locale-aware formatting works, not a bug. RTL (AC12) is still unverified — it
needs an `ar` locale run.
