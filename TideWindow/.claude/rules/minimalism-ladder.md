---
paths:
  - "**/*.swift"
---
# The Minimalism Ladder — climb it before writing a type

> Adapted from the seven-rung ladder in `DietrichGebert/ponytail` (MIT). The
> ladder is the idea worth having; its measured numbers — 54% fewer lines, 22%
> fewer tokens — were taken on a FastAPI + React codebase and do not transfer to
> SwiftUI, so they are not repeated as a claim. The rungs below are rewritten for
> this platform.

An autonomous loop writes code enthusiastically. Left alone it will produce a
`ColorHexParser`, a `DateFormatterCache` and a `NetworkReachabilityMonitor` for
an app that needed none of them, and every one of those files then has to be
reviewed, tested, localised, made accessible and maintained. **The cheapest code
in this project is the file that was never created.**

Before you write a new type, extension, protocol or helper, go down this list and
stop at the first rung that answers the question.

| # | Ask | Stop here if |
|---|---|---|
| 1 | **Does this need to exist at all?** | The PRD does not require it. A helper written "because we'll need it" is scope the user never approved |
| 2 | **Is it already in this codebase?** | `Grep` first. Duplicated helpers are how this framework ended up with four contradictory motion tables (v26.1 F-05) |
| 3 | **Is it in the standard library?** | `Duration`, `FormatStyle`, `Measurement`, `RegexBuilder`, `AttributedString`, `Algorithms` — Swift has grown a lot of what people still hand-roll |
| 4 | **Is it a native platform feature?** | `.searchable`, `.refreshable`, `.swipeActions`, `.contextMenu`, `.confirmationDialog`, `ShareLink`, `PhotosPicker`, `Observation`, `SwiftData`. UX-3 already forbids custom re-implementations of system controls; this is the same rule one step earlier |
| 5 | **Is it in a dependency already declared?** | Check `project.yml` before adding a package. A second HTTP client is a liability, not a convenience |
| 6 | **Can it be one line at the call site?** | A one-line computed property beats a file. A file needs a name, a test, a review and a place in the architecture |
| 7 | **Only now: write the minimum that satisfies the task.** | Not the general case. Not the configurable version. The task |

## What this is not

It is not an argument against structure. The mandatory patterns in
`swift-patterns.md` — `ViewState<T>`, `AppError`, `AppRoute`, repository
protocols — exist because their absence costs more than their presence, and
they are required whether or not this ladder would have invented them. Rung 1 is
about *speculative* code, not about the architecture the PRD specifies.

It is also not licence to skip the four-state async pattern, the empty state, or
the error path. Those are requirements, not embellishments — a screen missing its
empty state is incomplete, not minimal.

## The honest tension

Rung 6 and `performance.md`'s "body < 150 lines / extract named subviews
aggressively" pull in opposite directions. They resolve like this: **extract when
a thing is used twice, or when the body no longer reads as a single idea.**
Extracting a subview used once, into a file, to satisfy a line count, is
reorganising rather than simplifying.

## When you climbed and it changed nothing

Say so in the checkpoint. "Considered rungs 1–4, `.searchable` does not cover
scoped search across two collections, wrote `SearchScope`" is a useful record. A
ladder nobody can see you climb is indistinguishable from one you skipped, and
this framework's whole position is that an unobservable process is not a process.
