# iOS Project — Claude Code Auto-Driver v26.7
# ════════════════════════════════════════════════════════════════════════
# AUTO-EXECUTE BLOCK — READ AND RUN IMMEDIATELY ON LOAD
# ════════════════════════════════════════════════════════════════════════

When you (Claude) read this file, IMMEDIATELY execute the STARTUP PROTOCOL
below WITHOUT waiting for the user to type any command. This is mandatory.

# Local Project Config (optional, not committed — see CLAUDE.local.md.example)
# Uncomment and fill in once you've run `cp .claude/templates/local-config.example.md
# ~/.claude/<your-project-slug>.local.md` (Phase 2). Works correctly across all
# git worktrees, unlike a repo-local CLAUDE.local.md file.
# - @~/.claude/<your-project-slug>.local.md

## STARTUP PROTOCOL — RUN ON LOAD

### Step S1: Run ensure-session script
```bash
bash scripts/ensure-session.sh
```

### Step S2: Read STATE_REPORT from script output

**STATE: FRESH_START** → Tell user: "✅ Framework ready. Have a PRD? Run `/init-prd <path>`. No PRD yet? Run `/generate-prd` to write one first." → STOP
**STATE: NEEDS_DIRECTION** (PROGRESS.md exists, `.claude/context/design-direction.md` does not)
  → Tell user: "⛔ FW-GATE-15: no design direction. Run `/design-direction` before `/go`." → STOP
**STATE: RESUME** → Read PROGRESS.md + CHECKPOINT.md → GO_PROTOCOL immediately
**STATE: CONTINUE** → Read PROGRESS.md + `docs/workflow/PHASE_<CURRENT_PHASE>.md` → GO_PROTOCOL immediately
**STATE: ERROR** → Run `bash scripts/bootstrap.sh --repair` → re-run ensure-session.sh → retry

### Step S3: Print status before starting
```
╔══════════════════════════════════════════════════════╗
║  iOS Claude Code Auto-Driver v26.7                     ║
╚══════════════════════════════════════════════════════╝
▶ STATE: [FRESH_START | RESUME | CONTINUE]
▶ Phase [X] | Task [task_id] | [task_name]
▶ Interrupted file: [filepath or "none"]
▶ Starting in 3 seconds... (Ctrl+C to pause)
```

# ════════════════════════════════════════════════════════════════════════
# GO_PROTOCOL — AUTONOMOUS BUILD LOOP
# ════════════════════════════════════════════════════════════════════════

```
LOOP:
  1. task = get_next_task(PROGRESS.md)
  2. IF task == null → ALL_DONE → print completion summary
  3. IF task.type == MANUAL_GATE → PAUSE_FOR_HUMAN (explain what needs human action)
  4. EXECUTE_TASK(task):
       a. Write CHECKPOINT: INTERRUPTED_FILE = file about to be created/modified
       b. git commit CHECKPOINT with message "[checkpoint] about to write [file]"
       c. Relevant skill is auto-loaded by Claude Code from .claude/skills/ based on
          task context — no manual lookup table needed (see .claude/skills/INDEX.md
          only if a skill seems to be missing/under-triggering)
       d. Implement file/action (Swift 6.2 strict concurrency by default)
       e. Run post-task quality gate (compile check if xcodebuild available)
       f. Write CHECKPOINT: INTERRUPTED_FILE = none
       g. Write PROGRESS: task → ✅ DONE + timestamp
       h. git add . && git commit -m "[Phase X] task_id: filename"
  5. IF error → write CHECKPOINT with error context → PAUSE_FOR_HUMAN
  6. GOTO LOOP
```

## GET_NEXT_TASK
1. Read PROGRESS.md → Phase with IN_PROGRESS or PENDING (first by phase order)
2. Within that phase → first task with PENDING status
3. If CHECKPOINT.md has INTERRUPTED_FILE → handle recovery FIRST

## INTERRUPTED_FILE_RECOVERY
- 0–5 lines → recreate from scratch
- Partial (truncated, missing closing braces) → implement missing parts
- Complete → verify compiles → mark done → next task
- Unknown state → ask human

## PHASE COMPLETION CRITERIA
- **1** PRD: PROJECT_CONTEXT.md generated, [NEED CONFIRMATION] items logged
- **2** Setup: project compiles, local config set up, git initialized
- **2.5** Design Direction: `.claude/context/design-direction.md` exists and
  `bash scripts/design-direction-check.sh` exits 0 — **blocking for Phase 3**
- **3** Foundation: all types compile, no force-unwraps in production code
- **3.5** Visual Language: FW-19 — `design-vocabulary.md` exists, derived from
  RENDERED alternatives, and `bash scripts/design-vocabulary-check.sh` exits 0
- **4** Features: every feature screen has at least one unit test
- **5** Data: migrations run without data loss; CloudKit sync test passes
- **6** Polish: FW-6 a11y passes (incl. WCAG contrast from PRD §0.3); FW-16
  visual verification — `ui-visual-capture.sh --verify <Screen>` exits 0, i.e.
  4 renders per screen READ, not merely captured
- **6.8** Aesthetic Verdict: FW-18 — `@ui-reviewer` returns PASS per screen, or
  the findings are worked
- **7** Quality: zero SwiftLint errors, security scan clean
- **8** Production: zero unhandled error paths; crash reporting; analytics
- **9** Build: successful xcodebuild archive, no signing errors
- **10** App Store: screenshots uploaded, metadata complete, build submitted
- **11** Docs: all generated files complete, zero [placeholder] text

INCONCLUSIVE (no simulator host) is recorded as INCONCLUSIVE, never as a pass.

## TECH RULES — auto-discovered from .claude/rules/, NOT @imported here
# ⚠️ NEVER add `@.claude/rules/x.md` lines here — @import ignores `paths:` and
# force-loads all 11 rules every message. Scoping table: .claude/rules/README.md

## SWIFT VERSION POLICY

- **Default**: Swift 6.2 strict concurrency (PROJECT_CONTEXT.md can override)
- `async/await` only — no `DispatchQueue.main.async`
- Shared state is `@MainActor` or `actor` — no `objc_sync_enter`
- `Sendable` required on types crossing actor boundaries
- `@Observable` over `ObservableObject` for Swift 5.9+

## GATES — single source of truth: .claude/gates/registry.json
#   bash scripts/gate-run.sh --list / FW-11 / --phase 4 / --unreachable
#
# Two namespaces, colliding numbers:
#   FW-n   .claude/gates/registry.json  — build-time, Claude runs
#   PRD-G-nn  the PRD's own gate table  — product, a human signs off
# FW-14 != PRD-G-14. PRD-G-14 is satisfied by FW-15 + design-direction.md.
# quality-gates.md / ux-hig-enforcement.md are commentary, not definitions.
# FW-19 (Phase 3.5) is the only GENERATIVE gate — it decides. FW-18 (6.8) is
# the first a screen can FAIL for being generic.
#
# INVARIANT: IF IT CANNOT FAIL, IT IS NOT A MECHANISM.
# `bash scripts/conformance.sh` executes every hook, proves every guard can
# block, validates the registry against the workflow, and (§8) runs the PRD
# scripts against a checked-in golden PRD. Run before commit.

## SKILLS — 60 resident, auto-discovered · 26 opt-in

Claude Code reads each skill's `description` frontmatter and decides on its own
when to invoke it — there is no lookup table to read.

- Catalog (generated): `.claude/skills/INDEX.md` · `bash scripts/gen-skills-index.sh`
- Opt-in set: `bash scripts/skills-optional.sh --list | --enable <name>`
- If Claude isn't picking the right skill, sharpen that skill's `description`.

## COMMANDS — most-used 6. Full list (14 base + 35 flags): .claude/commands/README.md

| Command | Purpose |
|---|---|
| `/init-prd` | Parse PRD → PROJECT_CONTEXT.md + PROGRESS.md |
| `/design-direction` | **Phase 2.5 — lock the visual thesis. Blocking (FW-15).** |
| `/rollback` | **Return to the last known-good state. The loop's only undo.** |
| `/go` | Autonomous build: Phase 3 → 10 |
| `/review` | Full code review (P0/P1/P2 with file:line citations) |
| `/release` | Full App Store submission pipeline |

## AUTONOMOUS OPERATION PRINCIPLES

1. **Never ask for confirmation on routine tasks** — implement, commit
2. **Always ask before**: deleting files, changing architecture, external API calls
3. **On build failure**: 2 auto-fixes → still broken → PAUSE_FOR_HUMAN with diagnosis
4. **On test failure**: root-cause it → fix the implementation, not the test
5. **Context**: write CHECKPOINT before context fills, commit, continue next session
6. **PreCompact hook** auto-saves CHECKPOINT before compaction — nothing is lost
7. **Agent memory** lives under `.claude/agent-memory/`: team-preferences ·
   api-contracts · architecture-snapshot · known-issues · project-decisions ·
   agent-handoffs · session-log / session-logs/
8. **Parallel agents**: `bash scripts/new-worktree.sh <branch>`; write a handoff
   to `.claude/agent-memory/agent-handoffs.md` when done

## OPERATIONAL SCRIPTS — not auto-discovered; they exist only if named here
# Unlike .claude/skills/ (matched via description frontmatter), plain
# scripts/*.sh have NO discovery mechanism. Rationale for each: CHANGELOG.md.

| Script | Use when |
|---|---|
| `prd-contract-check.sh <prd>` | **`/init-prd` STEP 1.5, always.** Resolves PRD sections by heading text, not by the "Section N" integers (7 of 9 wrong). Fails on unfilled placeholders |
| `gen-motion-tokens.sh --prd <PRD> --out <f>` | **Phase 3 TASK_3.4, never by hand.** `AppSpring`/`AppDuration`/`AppMotion` from PRD §14. `--check` fails on drift; 78 if §14 unfilled |
| `contrast-check.sh [<prd>]` | FW-6 contrast. WCAG AA from the §0.3 hex pairs |
| `design-direction-check.sh` | FW-15. Is `design-direction.md` a decision, or a mood board? |
| `design-vocabulary-check.sh` | FW-19. Is `design-vocabulary.md` a contract, or the template? |
| `ui-visual-capture.sh <Scheme> <Screen>` | FW-16 capture. **Then `--verify <Screen>`** — capture alone exits 0 unread. `--baseline`/`--diff` catch drift |
| `conformance.sh` | **Before every commit.** Executes every mechanism instead of counting it |
| `gate-selfaudit.sh` | **CI + before release.** Hunts the shapes that produce silent passes |
| `version-check.sh` | Counts in prose vs counts on disk |
| `gen-slice-index.sh` · `gen-skills-index.sh` | Regenerate the phase-slice table and INDEX.md. `--check` in CI |
| `skills-optional.sh` | Move skills between the resident and opt-in sets |
| `sync-plugins.sh --build\|--check` | `plugins/*/{skills,agents}` are generated build output |
| `safe-launch.sh` | Provider prone to mid-session rate limits — checkpoints on 429 |
| `crash-symbolicate.sh` · `sim-log-capture.sh` | A `.ips`/`.crash` file · real Simulator runtime logs |
| `new-worktree.sh <branch>` | Parallel multi-agent work — see `.claude/agent-teams/` |
| `audit-existing-codebase.sh` · `uikit-inventory.sh` | `/onboard-existing` · `/migrate-uikit-swiftui` |
| `config-staleness-check.sh` | Quarterly. Reports only; nothing here fails a build |

## MULTI-AGENT SYSTEM

| Agent | Purpose | Invoke when |
|---|---|---|
| `@ui-reviewer` | SwiftUI + HIG + **aesthetic verdict** | Any UI phase; **dispatched at Phase 6.8 for FW-18**. Read-only by construction — no Write/Edit, so it cannot fix what it judges |
| `@accessibility-auditor` | VoiceOver, Dynamic Type, WCAG | Phase 6 polish |
| `@perf-auditor` | Instruments, memory leaks, hangs | Phase 7 |
| `@security-reviewer` | OWASP Mobile Top 10 | Phase 7 + pre-release |
| `@docs-generator` | LITE/STANDARD/ENTERPRISE doc suite | Phase 11 |
| `@ios-orchestrator` | Multi-agent parallelism coordinator | Large features, parallel workstreams |
| `@memory-manager` | Maintain `.claude/agent-memory/` | Phase completion, knowledge update |

Agents work in isolation in `worktrees/<branch>/`; merges are coordinated via
`.claude/worktrees/SHARED_TASKS.md`. `/memory --update|--issues|--decisions|--architecture`
— see `.claude/commands/README.md`.

---

*iOS Claude Code Framework v26.7 · CLAUDE.md*
*62 allow + 8 deny permissions · 60 skills resident (all with valid frontmatter) + 26 opt-in · 11 rules (10 path-scoped) · 14 commands · 7 agents · 17 hooks (16 + 1 shared lib) · 35 scripts (+2 shared libs in scripts/lib/) · 13 workflow slices · 23 gates*

*Version history: `docs/VERSION-HISTORY.md` · full detail: `CHANGELOG.md` · this release: `CHANGELOG.md` §v26.7*

*Released: 2026-08-10 (v26.7 — one borrowed tool, one borrowed idea, and a helper that resynced a fifth of what it broke)*
