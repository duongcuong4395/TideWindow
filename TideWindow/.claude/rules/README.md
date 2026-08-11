# .claude/rules/ — scoping table and the @import hazard

Moved out of `CLAUDE.md` in v26.0, which is read on every turn.

## Never `@import` these

`@import` loads its target at session launch **regardless of `paths:`
frontmatter**. Adding `@.claude/rules/x.md` to CLAUDE.md force-loads all eleven
rules into every message and reintroduces the always-on-336-lines bug that
v23.0 fixed. Claude Code auto-discovers this directory and honours each file's
`paths:` glob without a pointer.

## Current scoping — 10 of 11 path-scoped

| Rule | Scope |
|---|---|
| `swift-forbidden.md`, `swift-patterns.md` | `**/*.swift` |
| `feature-algorithm.md` | `**/Features/**` |
| `architecture.md`, `security.md` | Domain / Data / Repository / Auth / API |
| `performance.md`, `ui-patterns.md`, `ux-hig-enforcement.md` | Views / ViewModels |
| `checkpoint-format.md` | `CHECKPOINT.md`, `PROGRESS.md` |
| `minimalism-ladder.md` | `**/*.swift` — climb before writing a new type (v26.7) |
| `quality-gates.md` | global — but now a 47-line pointer at the gate registry, not a catalog (v26.1 F-09), so "unscoped" costs ~545 tokens instead of ~4,470 |

## Two open upstream bugs that affect this directory

- **anthropics/claude-code#23478** — path-scoped rules are injected on **Read**,
  not on **Write**. A greenfield build *writes* new `.swift` files, so the rules
  meant to govern authoring may not be present at authoring time. This is why
  v25.2 moved the design-direction instruction out of `feature-algorithm.md` and
  into the Phase 4 task text, and why v26 put the vocabulary there too.
- **anthropics/claude-code#16299** — path-scoped rules may load globally at
  session start regardless of `paths:`. If this reproduces on your version, the
  scoping saving above is notional and consolidating these ten files becomes the
  top backlog item. See `docs/VALIDATION.md`.
