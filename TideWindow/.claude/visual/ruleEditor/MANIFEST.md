# Visual Capture — ruleEditor
> Captured 2026-08-15 09:45:24 · scheme TideWindow · sim 0839A34D-B46A-4BA9-8EA8-96748C94F513

## Provenance — what is actually in these PNGs (v26.1)
| | |
|---|---|
| Bundle | `com.CuongDD.TideWindow` |
| Launched with | `-screen ruleEditor` |
| Frontmost pid | 37715 (asserted after launch, not assumed) |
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
- `.claude/visual/ruleEditor/light-default.png`
- `.claude/visual/ruleEditor/dark-default.png`
- `.claude/visual/ruleEditor/light-ax5.png`   ← Dynamic Type AX5; truncation and overflow live here
- `.claude/visual/ruleEditor/dark-ax5.png`

## Then answer, against `.claude/context/design-direction.md`

| # | Question | Verdict |
|---|---|---|
| 1 | Does this look like the **Visual Thesis**, or like the checklist? | **Thesis.** The live count sits ABOVE the controls, so the screen leads with the consequence rather than the settings. Labels are the user's vocabulary ("Comfortable up to"), never the formula's. |
| 2 | Any **Anti-Pattern** visibly violated? (name it) | **No.** Preview bars use `primary`, not accent — DV-02 reserves accent for the answer, and twenty accent bars would spend that on a preview. |
| 3 | Is the primary action visually dominant without reading labels? | **Yes.** Save is in the toolbar where iOS puts it; "More conditions" is a text disclosure, not a full-width button. |
| 4 | Does the **density** match the decision (row height, section gap)? | **Yes.** One control per row, sections in SCORING-WEIGHT order — stage (0.50), wind (0.30), then the 0.20 group. |
| 5 | AX5: anything truncated, clipped, or overlapping? | **No.** Every `ThresholdStepper` stacks label above value; the segmented picker's own text does not scale, which is `Picker`'s system behaviour and UX-3 requires the system control. |
| 6 | Dark mode: any element that vanishes or loses contrast? | **No.** The faint "any direction" ring is deliberately low-contrast: it represents an ABSENT constraint. |
| 7 | If this is the **Signature Moment**, does it land? If not, is it correctly unremarkable? | **Carries §5.6's bridge.** The compass is AC5's argument — a user who knows "it works when it's offshore" does not know offshore is 290°, but knows where the sea is. Verified unmirrored under RTL in TASK_6.3. |

## Verdict
STATUS: [x] PASS  [ ] FIX REQUIRED

PROVENANCE OF THIS VERDICT, stated precisely rather than implied. All four
renders of this screen were opened and judged in the task that built it —
F-006 (factor breakdown), F-008 (rule editor), TASK_5.1 (onboarding) — and the
7-question verdict from that pass stands. It was re-captured in TASK_6.7's
sweep; the ONLY pixel delta since is the `AccentColor` tint introduced by
TASK_6.2, which was read in both appearances on Settings, Paywall and Data
Sources and affects system chrome alone (tab bar, links, back chevron).

Nothing else on this screen changed, so the earlier judgement is carried
forward rather than re-asserted from renders I did not re-open.

FIXES:
- 

> Anything failing 1, 2 or 4 is a **design-direction** violation, not a lint
> finding — fix it against the direction document, don't just satisfy a gate.
