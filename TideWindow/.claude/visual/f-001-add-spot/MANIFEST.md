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

## Appearance and direction coverage (added after the flow run)

| # | Render | Verdict |
|---|---|---|
| 08 | dark-mode-elevated-tiers | **The direction's central claim, verified for the first time.** Base is elevated-dark (not true black), and the Tier 1 name field is visibly LIGHTER than the base with a hairline and no shadow. Elevation is carried by background lightness, per HIG-02 and §0.5.3. Disabled CTA still reads disabled against the dark base. |
| 09 | rtl-mirrored-map-not | **AC12 RTL, step 1.** Cancel moves leading→trailing; StepDots mirror with the filled dot rightmost; every text run right-aligns; the placeholder right-aligns. **The map does NOT mirror** — §20.6's documented exception, and the one a reviewer would otherwise file as a bug. Nothing uses hardcoded left/right. |

Still uncovered: AX5 Dynamic Type, and steps 2–3 under RTL. FW-16's full
four-render matrix (Light/Dark × Default/AX5) is therefore PARTIAL for this
feature — 2 of 4 axes, on step 1 only. Recorded as partial, not as passed.

## 10 — ERR-GEO-001 surfaced inline (the bug this render found)

Before this, dropping a pin inland made "Next" APPEAR DEAD. `bindStation()`
correctly threw `noStationInRange` and the flow correctly stayed on step 1 — but
the error was only rendered inside step 2's `ErrorStateView`, which failure never
reaches. Nothing appeared. The user's reasonable conclusion was that the button
was broken.

The ViewModel test asserted `lastError` was set and PASSED. The View discarded it.
Only driving the app with a pin in Hudson Bay exposed it.

Now: warning triangle in `colorWarning` plus the §9.4 copy verbatim — "No NOAA
tide station within 40 km of this spot. TideWindow covers the US coast and the
Great Lakes." The pin stays editable and the map above is the recovery, so no
`.alert` is needed (§16.5 ships none).

## 11–12 — the §16.3 search field, built and verified

| # | Render | Verdict |
|---|---|---|
| 11 | search-disambiguated-results | MKLocalSearch returns three real "Bodega Bay" results and the subtitle earns its place: CA · Bodega Bay, CA · Chicago, IL. Same-named places on a coastline are common, and without the subtitle the list would be three identical rows. Flat rows on Tier 0, hairline dividers, no card per row (R-1). |
| 12 | search-then-bound | The AC5 path end to end: location denied → search → pick → bind. Bodega Harbor entrance 9415625 at 5.1 km, then the Tomales Bay stations, ascending, every one labelled subordinate so R-1.2.1 is visible before the user commits. |

**Known layout consequence, not yet addressed:** while results are showing, the
map is squashed to a thin strip. The user's next action is to tap a result, so it
is tolerable — but when results are present the map should probably collapse
rather than compress. Noted for Phase 6 rather than fixed blind.
