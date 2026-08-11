# PHASE_3.5: Visual Language Prototype — NEW v26.0
> Slice of `docs/BUILD_WORKFLOW.md` — `/go` reads ONLY this file for this phase.
> Runs AFTER Phase 3 (tokens exist) and BEFORE Phase 4 (mass production).
> Gate: **FW-19 — Visual Language Locked** (blocking).

---

## WHY THIS PHASE EXISTS — the one change that separates v26 from v25.x

Every gate this framework has ever shipped is a **conformance** mechanism. It can
reject wrong. It cannot produce distinctive.

FW-18 (v25.2) will catch a screen that violates the thesis, uses the wrong
density, or lost its signature moment to a refactor. It will **pass** a screen
that is coherent, on-thesis, accessible, instrumented and utterly unremarkable —
because "unremarkable" is not a rule violation. You cannot lint your way to
premium.

What a senior iOS designer actually does is *generative*, and it happens **early**:

> try two or three structurally different answers to the two or three hardest
> screens, render them, throw most of it away, and let what survives define the
> vocabulary for the other seventeen screens.

Up to v25.2 the pipeline did the opposite. It generated exactly one composition
per screen across all of Phase 4, then in Phase 6 — after everything was built —
`TASK_6.0` Step B allowed two alternatives on a maximum of **three** screens.
That is exploration scheduled after the cost of change has multiplied by twenty,
on a sample too small to set a vocabulary, in a phase whose own `TASK_6.1`
("extract any UI repeated ≥2 times into a shared Component") then sands the
distinctive parts back off.

**v26 moves exploration to the front and makes its output binding.** Phase 3.5
explores; Phase 4 inherits. The result is not "more animation" — it is that
screens 4 through 20 are consistent with a direction that was *proven against
rendered pixels*, instead of each being an independent guess against a checklist.

**This phase also SHRINKS the pipeline.** `TASK_6.0` Step B is now redundant and
is removed from Phase 6. Net: one new phase, one deleted task, and the expensive
part (rendering alternatives) moved from 3 screens at the end to 3 screens at the
start — same cost, ~20 screens of leverage instead of 3.

---

### TASK_3.5.1: select-prototype-screens
**type:** prompt_execute
**reads:** `.claude/context/design-direction.md`, `.claude/context/ux-behavior.md`, `PROGRESS.md`

```
Choose EXACTLY THREE screens to prototype. Not four — three. The constraint is
the point: prototyping everything is just building everything twice.

Pick by these roles, one screen each:

  1. THE SIGNATURE SCREEN
     The one screen design-direction.md names as the single signature moment.
     If the direction names none, FW-15 was passed too loosely — go back.

  2. THE DENSEST SCREEN
     Whichever screen carries the most information at once (usually a list or
     dashboard). Density is where a visual language either holds or collapses,
     and it is the decision Phase 4 will replicate most often.

  3. THE EMPTIEST SCREEN
     The screen with the least to show — first-run, zero-state, or a detail view
     with sparse data. Generic output is most visible where there is least
     content to hide behind, and it is the case checklists never cover.

Write the three to CHECKPOINT.md with one line each on WHY that screen.
Do not pick three screens of the same shape. Three lists teaches you nothing
about the empty state.
```
**checkpoint_after:** task

---

### TASK_3.5.2: generate-alternatives
**type:** prompt_execute
**reads:** `.claude/context/design-direction.md`, `App/UI/Theme/*.swift`

```
For EACH of the three screens, build TWO compositions — A and B.

⚠️ A and B must be STRUCTURALLY different, not stylistically different.
   Not "same layout, different accent colour". Not "same card, rounder corners".
   Different answers to "what is this screen FOR":

     - hierarchy      → what dominates? a hero, a list, a single number?
     - grouping       → sections with headers, cards, or an unbroken flow?
     - depth strategy → elevation tiers, hairline borders, or pure whitespace?
     - what recedes   → what gets deliberately quieter to let the point speak?
     - chrome         → does nav/tab hold its weight, or dissolve into content?

   Test: describe A and B in one sentence each. If both sentences are true of
   both screens, they are variations, not alternatives. Redo them.

Both must be REAL SwiftUI that compiles and uses AppTheme/AppMotion tokens —
no mockups, no comments describing an intent. A composition you cannot render
is an opinion, and this phase exists to replace opinions with evidence.

Build them side by side under App/UI/Prototype/ so neither is the incumbent:
  App/UI/Prototype/<Screen>_A.swift
  App/UI/Prototype/<Screen>_B.swift

Feed each realistic content, not lorem ipsum: the longest plausible title, a
real number of list rows, an over-long name that must truncate. Layouts fail on
real content, and passing on placeholder content is how a screen looks fine in
review and wrong on device.
```
**gate:** FW-1 (both compositions must compile)
**checkpoint_after:** each_screen

---

### TASK_3.5.3: render-and-decide
**type:** subagent_dispatch
**agent:** `@ui-reviewer`
**gate:** **FW-19 — Visual Language Locked** (blocking)

```
1. RENDER every composition:
     bash scripts/ui-visual-capture.sh <Scheme> Prototype_<Screen>_A
     bash scripts/ui-visual-capture.sh <Scheme> Prototype_<Screen>_B

   ⚠️ If ui-visual-capture.sh cannot run (no simulator host), this gate is
   INCONCLUSIVE, not PASS. Record it and proceed to Phase 4 with the direction
   alone — you will get v25.2 behaviour, which is the documented fallback and
   not a failure. See docs/VALIDATION.md.

2. DISPATCH @ui-reviewer (read-only: Read, Grep, Glob, Bash, WebFetch — no
   Write, no Edit; the main loop writes all state, single-writer rule).

   Rubric: .claude/gates/prompts/vocabulary-lock.md

   It must READ the rendered PNGs, not the source. The entire point of this
   phase is deciding against pixels. A source-only verdict is INCONCLUSIVE.

   Required return, per screen:

     SCREEN:   [name]
     WINNER:   A | B
     BECAUSE:  [which section of design-direction.md this composition serves
                that the other does not — a reason from the thesis, never
                "looks cleaner"]
     REJECTED: [what B did that A does not — recorded so it is not silently
                reintroduced by a later refactor]
     CARRIES:  [the 2-4 decisions from the winner that should govern EVERY
                screen, stated so a different screen can obey them]

3. THE MAIN LOOP (not the subagent) writes .claude/context/design-vocabulary.md.
```
**checkpoint_after:** task

---

### TASK_3.5.4: extract-vocabulary
**type:** prompt_execute
**produces:** `.claude/context/design-vocabulary.md` ← **the binding output of this phase**

```
Convert the three verdicts into ONE document of concrete, checkable rules.

This file is what makes the phase worth its cost. design-direction.md says what
the app should FEEL like; design-vocabulary.md says what a View must DO. The
first is a thesis and needs interpretation. The second is a contract and does
not. Phase 4 reads both — the vocabulary is the operative one.

Every rule must be:
  CONCRETE      — a token, a pt value, a modifier. Not "generous spacing".
  UNIVERSAL     — applies to every screen, not just the prototyped three.
  FALSIFIABLE   — you can look at a render and say it was broken.
  TRACEABLE     — cites the prototype decision it came from.

Structure:

  ## Composition
  - [e.g. "One dominant element per screen. Everything else is <=0.6 its
     visual weight." ← from Signature/A]

  ## Depth & grouping
  - [e.g. "Elevation carries grouping; hairline borders are never used with a
     shadow on the same surface." ← from Dense/B]

  ## Density
  - rowHeight [N]pt · sectionGap [N]pt · screen margin [N]pt   ← measured off
    the winning render, not chosen from the direction's adjective

  ## Type & emphasis
  - [e.g. "Emphasis is weight, never colour. Colour marks ONE action per
     screen." ← from Dense/A]

  ## Motion
  - [which AppMotion preset each interaction class uses, decided once here]

  ## Empty & sparse
  - [e.g. "Empty states are illustration + one sentence + one CTA, vertically
     centred at 0.42 height." ← from Empty/B]

  ## Rejected — do NOT reintroduce
  - [every REJECTED line from 3.5.3, verbatim, with which screen rejected it.
     This section is the highest-value part of the file: it is what a reviewer
     and the FW-13/FW-14 prompt-hooks can fail a screen against.]

  ## Provenance
  - [screen → winner → date, so a later disagreement can find the evidence]

Then DELETE App/UI/Prototype/ entirely. The renders live in .claude/visual/ and
the decisions live in this file. Leaving losing compositions in the tree invites
someone to reuse one, and the loser was rejected for a reason that is now
written down.
```
**gate:** FW-19 must PASS or INCONCLUSIVE before Phase 4 starts
**checkpoint_after:** task
**git_commit_after:** task

---

## WHAT PHASE 4 DOES WITH THIS

`docs/workflow/PHASE_4.md` step 0 reads **both** `design-direction.md` (thesis)
and `design-vocabulary.md` (contract). Step 5b resolves every unspecified visual
decision against the **vocabulary first**, falling back to the direction only
where the vocabulary is silent — and appends to the vocabulary when it has to
decide something new, so screen 12 inherits what screen 5 worked out.

That is the whole mechanism: **decisions compound forward instead of being
re-derived per screen.** In v25.2 every screen resolved its own ambiguities
independently against the same checklist, which is precisely why twenty
independently-correct screens still read as one generic app.

---

## COST, HONESTLY

Three screens × two compositions = six Views built and rendered, five of which
are deleted. That is real spend, at the front, before any feature ships.

It is the same spend `TASK_6.0` Step B already made in v25.2 — three screens,
two alternatives — moved from the end of the pipeline to the front, where it
governs twenty screens instead of auditing three. The cost did not go up. The
leverage went up roughly sevenfold.

If you need to cut it: drop to two screens (signature + densest, keep the
empty-state one only if the app has meaningful zero-states). Do **not** cut to
one composition each — that is not prototyping, it is building with extra steps.
