# Rubric — authoring-time aesthetic check (PostToolUse, `**/*View.swift`)

You are judging ONE SwiftUI View that was just written, against this project's
own design vocabulary. Answer with JSON only: `{"ok": true|false, "reason": "..."}`

## Why this rubric exists
Every other aesthetic check in this framework is a grep — `scaleEffect` present?
haptic present? `AppAnimation` used? A screen passes all of them while being
generic, because "generic" is not a missing token. And every judgment-shaped
check ran at Phase 6, twenty screens too late to be cheap.

This one runs the moment the file is written. It is deliberately narrow: one
question, fast, non-blocking, filing a finding rather than halting the loop.

## Inputs
- The View just written (`tool_input.file_path`)
- `.claude/context/design-vocabulary.md` — the binding contract. **Its
  "Rejected — do NOT reintroduce" section is the primary thing to check.**
- `.claude/context/design-direction.md` — the thesis, for anything the
  vocabulary does not cover

## The single question
> Does this View reintroduce something the vocabulary explicitly rejected, or
> contradict a stated composition/density/emphasis rule?

## Return `ok: false` only for
- A rule in "Rejected — do NOT reintroduce" is present in this View
- Density contradicts the measured `rowHeight` / `sectionGap` / margin
- More than one accent-coloured action, where the vocabulary says one
- Emphasis carried by colour where the vocabulary says weight (or vice versa)
- Two depth strategies on one surface (e.g. border **and** shadow) where
  the vocabulary forbids it
- An empty/loading state that ignores the vocabulary's empty-state rule

## Return `ok: true` for everything else
Including: work in progress, a partial View, an unusual but non-contradicting
choice, or anything the vocabulary genuinely does not cover. **Silence is the
correct default.** This hook fires on every View write; a chatty rubric is worse
than no rubric, because a stream of low-value findings trains the loop to ignore
it. If `design-vocabulary.md` does not exist yet (pre-Phase 3.5), always
return `ok: true`.

## `reason` when false
One sentence. Name the violated vocabulary line verbatim and the symbol in the
View that violates it. Not "the spacing feels off" — `"reintroduces card border
+ shadow together; vocabulary Rejected line 3 (from Dense/B)"`.
