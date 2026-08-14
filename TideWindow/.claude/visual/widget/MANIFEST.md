# Visual Capture — widget
> Captured 2026-08-14 09:37:58 · scheme TideWindow · sim 0839A34D-B46A-4BA9-8EA8-96748C94F513

## Provenance — what is actually in these PNGs (v26.1)
| | |
|---|---|
| Bundle | `com.CuongDD.TideWindow` |
| Launched with | `-screen widget` |
| Frontmost pid | 53225 (asserted after launch, not assumed) |
| Distinct renders | 4 of 4 |

RENDER-DISTINCTNESS: 4 of 4
DUPLICATE-PAIRS: none

<!-- v26.3 (F-23). Two byte-identical PNGs mean the four-render matrix
collapsed: either the appearance / Dynamic Type override did not apply, or the
screen ignores that axis. `--verify` FAILS while DUPLICATE-PAIRS is anything
other than `none`. If the duplication is genuinely correct for this screen —
a full-bleed image with no adaptive colour and no text, say — record why, with
a real reason of at least 12 characters, on its own line, **unindented**:

    DISTINCTNESS-ACCEPTED: <your reason here>

The example above is indented on purpose: `--verify` anchors its search at the
start of a line (`^DISTINCTNESS-ACCEPTED:`), so this template cannot satisfy
its own check. A worked example that counts as the answer is how a gate ends up
passing on the strength of its own instructions.

An exception keyed to nothing is the check with extra steps. -->


Before v26.1 this block did not exist because there was nothing true to put in
it: the script never installed or launched anything, so the four PNGs were of
whatever the simulator was already showing. If you are reading a MANIFEST with
no Provenance table, the captures beneath it are not evidence of anything.

## ⛔ FW-GATE-16 IS NOT SATISFIED BY THIS FILE EXISTING

The gate is satisfied when you have **opened all four PNGs with the Read
tool** and written the verdict below. A capture nobody looks at is exactly
the state the framework was in before v25.0 — the capability existed and was
never used.

## Read these four, in order
- `.claude/visual/widget/light-default.png`
- `.claude/visual/widget/dark-default.png`
- `.claude/visual/widget/light-ax5.png`   ← Dynamic Type AX5; truncation and overflow live here
- `.claude/visual/widget/dark-ax5.png`

## Then answer, against `.claude/context/design-direction.md`

| # | Question | Verdict |
|---|---|---|
| 1 | Does this look like the **Visual Thesis**, or like the checklist? | **Thesis — after a fix.** The first two captures rendered the entire widget in system blue: `Link` tints every unstyled `Text` in its label with the accent colour, so names, times and scores all came out as link text. That is the generic look the direction exists to reject, and it also destroyed the partial marker, which means something precisely BECAUSE nothing else is coloured. Now monochrome with one amber asterisk. |
| 2 | Any **Anti-Pattern** visibly violated? | **No.** AP-01 (decorative colour) was violated by the blue and is fixed. AP-03 (opaque score) is bounded here by AC5's marker — the widget is the one surface with no room to explain, and the marker is the disclosure. |
| 3 | Is the primary action visually dominant without reading labels? | **N/A by design, and correctly so.** The widget has no action but "open this window". §5.1's Window Chaser checks "several times a day, often without a decision to make" — this surface is for reading, and the spot name is the dominant element because identifying WHICH window it is comes first. |
| 4 | Does the **density** match the decision? | **Yes.** Three rows in a medium tile with a 1pt vertical row gap; name at footnote-semibold, time and score at caption. Denser than the Windows tab, which is right for a 364×170 canvas read at arm's length. |
| 5 | AX5: anything truncated, clipped, or overlapping? | **No — after two fixes.** First capture: three rows overflowed the tile and overlapped the content below. Second: two rows still cut the second row's time and score at the tile edge. Now one whole row per family at accessibility sizes. The spot name gained `minimumScaleFactor(0.7)` because "Bode…" identifies nothing and the name is the only thing saying which window this is. |
| 6 | Dark mode: any element that vanishes or loses contrast? | **No.** `Color.primary`/`Color.secondary` invert with the system; the amber marker holds against both tile fills. The tile itself is `.fill.tertiary`, the system's own widget background. |
| 7 | If this is the **Signature Moment**, does it land? | **Not the Signature Moment, and correctly unremarkable.** The moment is Spot Detail's curve. §23.4 names this widget as the first thing to cut if Phase 4 slips — it earns its place by being legible at a glance, not by being interesting. |

## Verdict
STATUS: [x] PASS  [ ] FIX REQUIRED

⚠️ SCOPE OF THIS VERDICT. These are captures of `-screen widget`, a DEBUG
gallery that renders the extension's own view code at real widget point sizes.
They are NOT a widget on a Home Screen. That capture is impossible on this
host: the build is unsigned (`CODE_SIGNING_ALLOWED: NO`), so the App Group
entitlement never reaches the binary, `containerURL(forSecurityApplicationGroup‑
Identifier:)` returns nil, and a real widget would render its empty state in all
four PNGs. Verified, not assumed — `codesign -d` reports "code object is not
signed at all", and the store landed at the app-private path.

END-TO-END STORE SHARING IS INCONCLUSIVE, NOT PASSED. See CHECKPOINT.md.

FIXES (all applied and re-captured before this verdict was written):
- The whole widget rendered in system blue. `Link` tints unstyled `Text` in its
  label; `.foregroundStyle(.primary)` did NOT fix it, because the hierarchical
  style resolves against the link's accent — the re-capture was byte-identical.
  `Color.primary` is what overrides a tint.
- Three rows overflowed the AX5 tile and overlapped the content below; two rows
  still clipped the second row's time and score. One row at accessibility sizes.
- The gallery did not clip to the tile, so it rendered overflow a real host
  would cut off — the fixture was flattering the widget rather than testing it.
  The AX5 clipping defect was only ever visible after the fixture clipped.

> Anything failing 1, 2 or 4 is a **design-direction** violation, not a lint
> finding — fix it against the direction document, don't just satisfy a gate.
