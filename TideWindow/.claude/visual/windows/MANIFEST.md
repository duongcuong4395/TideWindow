# Visual Capture — windows
> Captured 2026-08-12 23:19:40 · scheme TideWindow · sim 0839A34D-B46A-4BA9-8EA8-96748C94F513

## Provenance — what is actually in these PNGs (v26.1)
| | |
|---|---|
| Bundle | `com.CuongDD.TideWindow` |
| Launched with | `-screen windows` |
| Frontmost pid | 68393 (asserted after launch, not assumed) |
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
- `.claude/visual/windows/light-default.png`
- `.claude/visual/windows/dark-default.png`
- `.claude/visual/windows/light-ax5.png`   ← Dynamic Type AX5; truncation and overflow live here
- `.claude/visual/windows/dark-ax5.png`

## Then answer, against `.claude/context/design-direction.md`

| # | Question | Verdict |
|---|---|---|
| 1 | Does this look like the **Visual Thesis**, or like the checklist? | **Thesis.** An instrument, not a feed: unbroken ledger, one accent mass, no cards, no chrome. A grouped-inset `List` was the checklist answer and this is visibly not that. |
| 2 | Any **Anti-Pattern** visibly violated? | **No.** AP-01 (verdict by colour alone) — carried by weight, position AND length. AP-07 (shifting digits) — `.monospacedDigit()`, the column holds. R-1 (card per row) — Tier 0 throughout. R-5 (relative time) — every timestamp absolute. R-2 (thin vertical gauge) — the track is horizontal. |
| 3 | Is the primary action visually dominant without reading labels? | **Yes.** Exactly one row is amber, at the top, at `.headline` Semibold, with the longest track — four independent signals agreeing. An earlier revision filled accent for every `.go`; FW-13 caught it (DV-02). |
| 4 | Does the **density** match the decision? | **Yes.** Five windows above the fold at 393pt with the rationale intact — the measurement the vocabulary's density rule was taken from. Day header at `sectionGap` 24pt; rows ≥ 64pt. |
| 5 | AX5: anything truncated, clipped, or overlapping? | **No.** An earlier revision truncated the time range to `09:42–…`, deleting the END of every window; the header now switches to `AnyLayout(VStackLayout)` at accessibility sizes and both AX5 renders show complete names and ranges. |
| 6 | Dark mode: any element that vanishes or loses contrast? | **No.** Accent lifts to a brighter amber against near-black; `.marginal` tracks stay legible as a cooler grey; the unfilled remainder is visible without competing. |
| 7 | If this is the **Signature Moment**, does it land? If not, is it correctly unremarkable? | **Not the Signature Moment** — that is Spot Detail's Window Band. Correctly unremarkable: no `windowBandFill`, no accent mass beyond one 2pt track, no motion at rest. |

## Re-verified after window persistence

These renders were re-captured after `PersistedTideWindow` landed and the
ledger now reads from the store. Pixel-identical to the pre-persistence
capture — the identity reconciliation changed what a window IS across
refreshes without changing what the row looks like.

## Verdict
STATUS: [x] PASS  [ ] FIX REQUIRED
FIXES:
- None outstanding on this screen.
- ⚠️ These verdicts were written once before and DESTROYED by the FW-16 gate
  itself: the registry `check` is a capture, and the capture overwrote
  MANIFEST.md. Both halves are fixed in this commit — `gate-run.sh` now honours
  the registry's `verify` field, and a capture preserves a completed verdict to
  MANIFEST.superseded.md instead of deleting it.

> Anything failing 1, 2 or 4 is a **design-direction** violation, not a lint
> finding — fix it against the direction document, don't just satisfy a gate.
