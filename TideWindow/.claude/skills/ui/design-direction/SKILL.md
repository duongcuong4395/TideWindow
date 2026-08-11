---
name: design-direction
description: >
  Establishes the visual and interaction thesis for an iOS app BEFORE any View
  code exists, and produces .claude/context/design-direction.md — the artifact
  that satisfies FW-GATE-15 and PRD-G-14 "Premium Aesthetic Direction Locked".
  Use this skill at Phase 2.5 of any new build, whenever a PRD's design system
  is only tokens (colors, spacing, springs) with no stated point of view,
  whenever someone asks why an app "looks generic" or "looks AI-generated",
  before starting Phase 3 architecture on any greenfield project, and any time
  a UI decision has to be made that the PRD does not answer. Trigger this even
  if the request is phrased as "start building" or "run /go" on a project with
  no design-direction.md — a build that starts without one produces checklist
  compliance, not a designed app.
allowed-tools: Read, Write, Grep, Glob, WebFetch, WebSearch, Bash
---

# Design Direction

## Why this skill exists

This framework enforces a **floor** extremely well. `ux-hig-enforcement.md`
guarantees every screen gets a skeleton, an empty state with an SF Symbol, a
44pt tap target, a spring on every button, and 12 handled edge cases. Nothing
in it produces a **ceiling**.

The gap is structural, not a matter of effort. Between
`.claude/context/design-system.md` (a token dump: hex values, spring
constants, a component table) and Swift code, there is no artifact that says
*what this app is trying to feel like and why*. So every decision the PRD
does not explicitly answer defaults to the nearest checklist item. The result
compiles, passes every gate, and looks like every other app the framework has
ever built.

A design direction is the missing artifact. It is a **constraint document**,
not a mood board — its job is to make some choices obviously wrong.

> **Scope note:** this skill decides direction. It does not replace a
> designer, and it does not invent product requirements. Where the PRD states
> a visual decision, the PRD wins and this document records it. Where the PRD
> is silent — which is most of the time — this document decides, on the
> record, with a reason.

---

## When to run

| Situation | Action |
|---|---|
| New build, Phase 2.5 (after `/init-prd`, before `/go`) | Run in full. Blocking — FW-GATE-15. |
| `.claude/context/design-direction.md` missing on an existing project | Run in full, retro-fitting from the shipped UI. |
| PRD updated in a way that changes persona/JTBD | Re-run STEP 1 and STEP 5 only. |
| A single screen needs a decision the PRD doesn't answer | Don't re-run. Read the existing doc, decide, append to §Decision Log. |

---

## STEP 1 — Extract the emotional job (do NOT skip to visuals)

Read, in this order:
1. `.claude/context/.prd-section-map.md` — resolved section locations. **Use
   this, not hardcoded "PRD Section N" integers**, which are wrong for most
   PRDs (see `scripts/prd-contract-check.sh` for why).
2. `.claude/context/ux-behavior.md` — JTBD, cognitive load budget, target
   emotion per screen.
3. `PROJECT_CONTEXT.md` — product category, target audience, brand personality.

Write down, in one line each:

- **The functional job**: what the user is trying to get done.
- **The emotional job**: how they need to feel while doing it. Not "happy" —
  something with an opposite. "In control, not supervised." "Unhurried, not
  idle." "Competent, not clever."
- **The moment of highest stakes**: the single interaction where a bad feeling
  costs you the user.

If `ux-behavior.md` is empty or full of `[placeholder]`, **stop and say so**.
A direction derived from a blank persona is decoration. Ask for the persona,
or state explicitly in the output that the direction is provisional.

---

## STEP 2 — Research (this is the step the framework has never had)

The framework ships zero research capability: no `WebSearch`/`WebFetch`
permission before v25.0, no HIG lookup instruction, no reference-app analysis
outside App Store keyword tooling. That is why output converges on the
checklist. Fix it here.

### 2a. Fetch the HIG sections that actually apply

Enumerate the component classes the PRD's screen list uses (navigation style,
list vs. grid, sheets, forms, tab bar, search, onboarding). For each, fetch
the corresponding Apple HIG page and extract **the rule, not the summary**:

```
WebFetch https://developer.apple.com/design/human-interface-guidelines/<topic>
```

Record each as one line: `<topic> · <URL> · <the specific rule you are taking from it>`.

Three anchors minimum. Prefer the ones that constrain a decision you were
otherwise going to make arbitrarily. "Navigation bars — HIG says a large title
should collapse on scroll, so the header treatment is settled" is useful.
"HIG says be clear" is not.

If `WebFetch` is unavailable (offline, permission denied), say so in the
output and mark the HIG Anchors section `[UNVERIFIED — no network]`. Do not
fabricate a citation.

### 2b. Pick reference apps, and name the *specific* device borrowed

Identify 3+ **shipping** iOS apps in or adjacent to this category. For each,
name one concrete, implementable thing you are taking — a measurement, a
structural choice, a restraint.

| Bad (useless) | Good (implementable) |
|---|---|
| "Clean like Things 3" | "Things 3's single-accent discipline: one tint colour, everything else greyscale — so status is carried by weight and position, not hue" |
| "Polished like Apple Music" | "Apple Music's 20pt outer / 12pt inner gutter pair, which lets full-bleed artwork sit against text without a divider" |
| "Fun like Duolingo" | "Duolingo's celebration budget: exactly one confetti-class moment per session, so it never becomes wallpaper" |

You may use `WebSearch` to check what a given app currently does before
citing it — your training data on app UI goes stale fast, and citing a
redesign that shipped two years ago is worse than citing nothing.

### 2c. Anti-references

Name at least one app in the category whose approach you are **rejecting**,
and why. A direction that rejects nothing constrains nothing.

---

## STEP 3 — Decide type and density

Two decisions, each with a reason tied to STEP 1's emotional job.

**Type scale.** Default is the system text styles, and that default is usually
right — but state whether you are keeping it and why, or state the deviation
and its Dynamic Type story. `ux-hig-enforcement.md` bans
`.font(.system(size:))` outright; if this direction needs a custom face or
scale, it must define `AppFonts` tokens that still map to text styles, and say
so here so GATE 11 doesn't read it as a violation.

**Density.** Pick one:

| Density | Row height / section gap | Fits when |
|---|---|---|
| Compact | 44pt / 16pt | Scanning many items, expert users, frequent use |
| Comfortable | 56pt / 24pt | Default. Mixed reading and acting |
| Spacious | 72pt / 32pt | Few items, high stakes per item, infrequent use |

Density is the single highest-leverage aesthetic decision in an iOS app and
the one PRDs never specify. Getting it wrong is why apps feel "off" even when
every token is correct.

---

## STEP 4 — Choose the signature moment

Exactly one. The screen or interaction that, if a user remembered one thing,
should be it. Usually the first-value moment or the highest-stakes moment from
STEP 1 — rarely the home screen.

State what makes it memorable in one sentence, and what it costs (it will cost
something: an extra frame budget, a custom transition, a bespoke component
that GATE 8's "reuse ≥2 times" rule would otherwise reject — note the
exception here so it isn't refactored away in Phase 6).

**One.** A design direction that nominates four signature moments has
nominated none. Everything else in the app is deliberately unremarkable, and
that is the point — the restraint elsewhere is what makes this one land.

---

## STEP 5 — Write the anti-patterns (the part that does the work)

Five minimum. Specific, checkable, and each traceable to something above.

Good anti-patterns are ones a competent developer would otherwise plausibly
do:

```
- No gradient fills on buttons. Single accent, flat. (from: Things 3 restraint)
- No more than one accent hue anywhere in the app. Status uses weight + SF Symbol, never colour alone. (from: accessibility + restraint)
- No confetti/particle celebration outside the signature moment. (from: celebration budget)
- No custom navigation transitions. System push only. (from: HIG anchor 2, and the "in control" emotional job)
- No decorative dividers. Separation comes from the 24pt section gap. (from: density = comfortable)
- No icon-only buttons in the primary flow — label everything a first-time user must find. (from: "competent, not clever")
```

Bad anti-patterns restate a gate that already exists (`No hardcoded colors` is
GATE 11's job, not this document's).

---

## STEP 6 — Emit the artifact

Write `.claude/context/design-direction.md` with **exactly these six H2
headings**, in this order. `scripts/design-direction-check.sh` (FW-GATE-15)
parses for them literally.

```markdown
# Design Direction — [AppName]
> Authored by the design-direction skill at Phase 2.5 | [timestamp]
> Satisfies FW-GATE-15 and PRD-G-14 (Premium Aesthetic Direction Locked).
> This document decides what the PRD leaves open. Where the PRD is explicit,
> the PRD wins and this records it.

## Visual Thesis
[One sentence. A metaphor or a stance, not an adjective.
 BANNED — auto-checked and will fail the gate: modern, beautiful, clean,
 sleek, intuitive, seamless, elegant, premium.
 e.g. "A quiet ledger you trust, not a dashboard that performs for you."]

## Reference Set
| App | The specific device borrowed | Why it serves the emotional job |
|---|---|---|
| [app] | [concrete, implementable] | [tie to STEP 1] |
[3+ rows. Plus at least one ❌ REJECTED row with the reason.]

## Type & Density Decision
**Type scale**: [system text styles / named deviation] — [reason]
**Density**: [compact / comfortable / spacious] — row [N]pt, section gap [N]pt — [reason]
**Consequence for AppFonts.swift / AppTheme.swift**: [what TASK_3.4 must generate]

## Signature Moment
**Screen/interaction**: [one]
**What makes it memorable**: [one sentence]
**What it costs**: [frame budget / bespoke component / GATE 8 exception]
**Everything else is deliberately unremarkable.**

## Anti-Patterns
[5+ bullets, each with a (from: ...) trace. Not restatements of existing gates.]

## HIG Anchors
| Topic | URL | The rule taken |
|---|---|---|
[3+ rows from STEP 2a. Mark [UNVERIFIED — no network] if WebFetch failed.]

## Decision Log
> Appended to during the build whenever a UI decision is made that the PRD
> does not answer. Each entry: date · screen · decision · which section above
> justified it. This is how the direction stays load-bearing instead of
> becoming a document nobody reopens after Phase 3.
```

Then run the gate on your own output before declaring done:

```bash
bash scripts/design-direction-check.sh
```

---

## STEP 7 — Propagate

The direction is worthless if nothing reads it. Confirm all four wiring points
exist; add any that are missing:

1. `PROJECT_CONTEXT.md` slice index has a `design-direction.md` row.
2. `.claude/rules/feature-algorithm.md` PRE-STEP reads it before every feature.
3. `docs/workflow/PHASE_6.md` TASK_6.0 compares screens against it, and
   TASK_6.8 dispatches `@ui-reviewer` to score every screen against it
   (FW-GATE-18, v25.2) — the first gate a screen can actually FAIL on.
4. `.claude/agents/ui-reviewer.md` reviews against it, not just against tokens.

---

## Gotchas

- **Do not run this before `/init-prd`.** It reads slices that `/init-prd`
  creates. Running early produces a direction untethered from the actual
  product.
- **Do not let it become a mood board.** If the output contains no
  prohibitions, it will not change a single line of generated code. The
  Anti-Patterns section is the only part with teeth; write it first if that
  helps.
- **Do not nominate the home screen as the signature moment** unless the app
  genuinely is its home screen (a weather app, a widget-first utility). The
  home screen is where restraint pays; the signature moment is where you spend.
- **The banned-adjective list is enforced by script**, not by taste. "A clean,
  modern experience" fails FW-GATE-15 and should — it is the exact phrasing
  PRD-G-14 was written to reject.
- **Re-read before Phase 6, not just Phase 3.** The polish phase is where
  direction gets quietly sanded off by consistency sweeps. TASK_6.1's "extract
  any repeated UI to a Component" rule will happily refactor the signature
  moment into a generic card unless the GATE 8 exception recorded in STEP 4 is
  respected.
