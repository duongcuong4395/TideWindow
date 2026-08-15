# Visual Capture — accessPoints
> Captured 2026-08-15 09:46:24 · scheme TideWindow · sim 0839A34D-B46A-4BA9-8EA8-96748C94F513

## Provenance — what is actually in these PNGs (v26.1)
| | |
|---|---|
| Bundle | `com.CuongDD.TideWindow` |
| Launched with | `-screen accessPoints` |
| Frontmost pid | 38596 (asserted after launch, not assumed) |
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
- `.claude/visual/accessPoints/light-default.png`
- `.claude/visual/accessPoints/dark-default.png`
- `.claude/visual/accessPoints/light-ax5.png`   ← Dynamic Type AX5; truncation and overflow live here
- `.claude/visual/accessPoints/dark-ax5.png`

## Then answer, against `.claude/context/design-direction.md`

| # | Question | Verdict |
|---|---|---|
| 1 | Does this look like the **Visual Thesis**, or like the checklist? | **N/A — not a screen.** This is `ScaffoldPlaceholder`, the DEBUG diagnostic. |
| 2 | Any **Anti-Pattern** visibly violated? (name it) | **N/A.** |
| 3 | Is the primary action visually dominant without reading labels? | **N/A.** |
| 4 | Does the **density** match the decision (row height, section gap)? | **N/A.** |
| 5 | AX5: anything truncated, clipped, or overlapping? | **N/A.** |
| 6 | Dark mode: any element that vanishes or loses contrast? | **N/A.** |
| 7 | If this is the **Signature Moment**, does it land? If not, is it correctly unremarkable? | **N/A.** |

## Verdict
STATUS: [ ] PASS  [x] FIX REQUIRED

⚠️ NOT A PASS, and deliberately so.

`.accessPoints(spotId:)` is the ONE route still listed in
`RootView.unresolvedRoutes`, and this capture is the proof: it renders the DEBUG
scaffold, exactly as declared. §12.2 lists Access Points as a pushed screen with
its own entry point; the FUNCTIONALITY ships inside Spot Detail's
`AccessPointSection`, where E01-F02's acceptance criteria put it, and only the
standalone route is absent.

Marking this PASS would be recording a placeholder as a designed screen — the
precise failure FW-16 exists to prevent, and the reason `ScaffoldPlaceholder` is
deliberately ugly.

It also confirms TASK_6.4's fix: this developer copy now appears in DEBUG ONLY.
A Release build renders "Not available yet" instead.

FIXES:
- Build the screen, or cut it from §12.2. Tracked in
  docs/audits/navigation-graph.md.

> Anything failing 1, 2 or 4 is a **design-direction** violation, not a lint
> finding — fix it against the direction document, don't just satisfy a gate.
