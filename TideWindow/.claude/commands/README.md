# Slash Commands — Full Reference (14 base commands, 35 flag variants)

> Moved out of CLAUDE.md in v23.0 to cut per-session tokens — Claude Code already
> lists available slash commands in the `/` menu, so the full table does not need
> to sit in context. CLAUDE.md keeps only the 6 most-used entries.
>
> **v26.1 (F-15).** This file claimed "19 variants, 12 base commands" while 14
> command files existed on disk. `/design-direction` (the **blocking** Phase 2.5
> gate) and `/rollback` (the loop's only undo) were both missing entirely — the
> two commands most likely to be needed by someone reading a reference. It also
> advertised three variants that do not exist in any command file: `/go --swift6`,
> `/review --security`, `/release --testflight`. `scripts/version-check.sh` now
> asserts the base-command count in line 1 against the files on disk, so this
> header cannot silently drift again.

## Base commands

| Command | Purpose |
|---|---|
| `/init-prd` | Parse PRD → PROJECT_CONTEXT.md + PROGRESS.md + CHECKPOINT.md. Runs `prd-contract-check.sh` at STEP 1.5 |
| `/onboard-existing` | Adopt an existing/mid-build project — audit real code, build an honest PROGRESS.md instead of assuming a fresh start (v24.10) |
| `/design-direction` | **Phase 2.5 — lock the visual thesis. Blocking (FW-GATE-15).** Satisfies PRD-G-14, which the PRD declares in its gate table and defines in no section |
| `/go` | Autonomous build: Phase 3 → 10 (full iOS app) |
| `/rollback` | **Return to the last known-good state (v25.1). The loop's only undo** |
| `/review` | 5-layer code review (P0/P1/P2 severity with `file:line → exact fix`) |
| `/test` | Run test suite + enforce the coverage threshold from `nfr-security.md` |
| `/debug` | Domain-aware bug investigation with LLDB scripts — verified against PRD domain rules, not just syntax |
| `/ci` | Full CI pipeline: lint → test → build → security scan |
| `/docs` | Phase 11: generate 27 doc/portfolio files from the completed app |
| `/release` | Full App Store submission pipeline (Step 7 is irreversible — it asks first) |
| `/memory` | View/update the persistent knowledge base in `.claude/agent-memory/` |
| `/migrate-uikit-swiftui` | Migrate a UIKit screen/flow/app to SwiftUI incrementally, leaf-first, with parity-gated cleanup (v24.10) |
| `/prompt-audit` | Audit the framework's own commands/agents/skills with `meta/prompt-master` — a quality gate for the framework itself |

## Flag variants

| Variant | Effect |
|---|---|
| `/go --status` | Report current phase/task without executing anything |
| `/go --dry-run` | Print the task plan, write nothing |
| `/go --resume-blocked` | Retry the task that stopped the loop |
| `/go --skip-phase <N>` | Skip a phase (recorded in PROGRESS.md as skipped, not done) |
| `/go --redo task <ID>` | Re-run one completed task |
| `/go --max-tasks <N>` | Cap tasks this session — set explicitly rather than relying on the default |
| `/go --no-direction` | Proceed without `design-direction.md`. Bypasses FW-GATE-15; the command warns |
| `/design-direction --author` | Author the direction from the PRD + `/init-prd` output |
| `/design-direction --check` | Run `scripts/design-direction-check.sh` only (0 pass · 1 fail) |
| `/design-direction --revise` | Amend an existing direction and append to its Decision Log |
| `/design-direction --ratify` | Mark the direction accepted so Phase 3 may start |
| `/design-direction --retrofit` | Derive a direction from screens that already exist |
| `/rollback --list` | List available rollback points |
| `/rollback --last-gate` | Return to the commit before the last gate failure |
| `/rollback --phase <N>` | Return to the start of phase N |
| `/rollback --task <TASK_ID>` | Return to the state before one task |
| `/ci --lint-only` | SwiftLint only |
| `/ci --tests-only` | Unit tests only |
| `/ci --build-only` | Build only |
| `/ci --fix` | SwiftLint with auto-correct first — **modifies source**, lists changed files, commits nothing |
| `/docs --only-portfolio` | Portfolio assets only (CV, Interview, LinkedIn) |
| `/docs --skip-portfolio` | Everything except the portfolio assets |
| `/docs --only-diagrams` | The 5 Mermaid architecture diagrams only |
| `/docs --redo <N>` | Regenerate only doc number N |
| `/docs --status` | Current Phase 11 completion state |
| `/memory --update` | Refresh all memory files from current project state |
| `/memory --issues` | `known-issues.md` only |
| `/memory --decisions` | `project-decisions.md` only |
| `/memory --architecture` | Re-derive `architecture-snapshot.md` from the codebase |
| `/memory --clear-logs` | Delete old session logs, keep the last 10 — lists what it will delete first |
| `/prompt-audit --commands` | `.claude/commands/` only |
| `/prompt-audit --agents` | `.claude/agents/` only |
| `/prompt-audit --skills` | `.claude/skills/**/SKILL.md` only |
| `/prompt-audit --file <path>` | One file |
| `/prompt-audit --fix <path>` | Apply the reviewed fixes to one file |

`/init-prd`, `/onboard-existing`, `/review`, `/test`, `/debug`, `/release` and
`/migrate-uikit-swiftui` take no flags.

See the individual `.claude/commands/*.md` files for full prompt definitions.
