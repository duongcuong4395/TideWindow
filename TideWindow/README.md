# iOS Claude Code Framework — v26.7

> **The definitive production framework for building iOS apps with Claude Code.**  
> PRD → production iOS app → complete documentation portfolio, fully autonomous.

**v24.14** — expert-practices audit (current model pins, `swift-lsp`
awareness, skill-usage tracking, Gotchas sections, reflective Stop hook,
nested-CLAUDE.md feature companions, orchestrator parallelize/don't gate,
quarterly config-review process) · **v24.13** — merged 2 independent
v24.10-descended branches, found 2 more un-audited PRD-reread copies ·
**v24.12** — hardened Context Slicing into checked/measured behavior ·
full detail for every version in `CHANGELOG.md` (this section used to carry
a full paragraph per version — see v24.14's own CHANGELOG entry for why
that was cut).

---

## Numbers at a Glance

| Metric | v26.7 |
|---|---|
| Bash permissions | **62 allow + 8 deny** (+ `defaultMode: acceptEdits`, v25.2; the real Bash boundary is the `PreToolUse` hook `bash-guard.sh`) |
| Skills, resident | **60** under `.claude/skills/`, natively auto-discovered — all with valid `name:`+`description:` frontmatter. **v26.1 adds `ui/signature-effects`** — Metal shader effects, `phaseAnimator`/`keyframeAnimator` and custom `Layout` for the one moment `design-direction.md` nominates |
| Skills, opt-in | **26** under `.claude/skills-optional/` — present on disk, costing no context until enabled (`scripts/skills-optional.sh`, v26.2) |
| Rule files | **11** (10 path-scoped, 1 intentionally global) |
| Slash commands | **14** (6 most-used shown in CLAUDE.md) |
| Specialist agents | **7** (v25.2: on `tools:` not the ignored `allowed-tools:`; alias model pins; `effort:`/`maxTurns:`/`skills:` set) |
| Build phases | **11** numbered + **3** fractional gate phases (2.5 design direction, 3.5 visual language, 6.8 aesthetic verdict) |
| **Workflow slices** | **13** (`docs/workflow/PHASE_*.md` — `/go` reads ONE; was a single 1,542-line file read whole every invocation) |
| Lifecycle hooks | **17** (16 + 1 shared lib; v25.2 moved 9 of them off environment variables Claude Code never sets) |
| Scripts | **35** (`scripts/`) + **2** shared libs (`scripts/lib/`) |
| Quality gates | **23** (FW-1…19 + UX-3…6; **FW-18 is the first one a screen can fail for being ugly**) |
| Coverage threshold | **80%** (enforced in CI + local) |
| Doc files (ENTERPRISE) | **23** |
| GitHub Actions CI | **✅** (incl. `gate-selfaudit.sh`, `version-check.sh`, `sync-plugins.sh --check`) |
| Installable plugins | **3** bundled (`ios-core`, `ios-quality`, `ios-release`) + 1 recommended external (`swift-lsp@claude-plugins-official` — not bundled, see below) |
| **CLAUDE.md size** | **209** lines — read on every turn, so this is a per-turn cost. `WORKING-EFFICIENTLY.md` §2 is right that it should shrink, not grow, when it next needs to change |

*This table is now checked. `scripts/version-check.sh` parses the bolded number
out of every row above and compares it against the files on disk; a mismatch
fails the build (v26.3, F-27).*

*It had to be. The table sat at v24.14 numbers through v25.0 and v25.1, was
recounted by hand at v25.2 with a note reading "if you edit it again, recount"
— and then drifted again through v26.0, v26.1 and v26.2, because a note is not
a mechanism. At v26.2 it claimed 25 scripts (35 on disk), 12 workflow slices
(13), 84 skills in a directory holding 59, 250 CLAUDE.md lines (209), and two
fractional phases out of three. `version-check.sh` passed every release, because
it validated CLAUDE.md's footer and never read this table.*

---

## Quick Start

```bash
# 1. Extract into your Xcode project root
unzip ios-framework-v23-LEAN.zip -d /path/to/YourApp/

# 2. Copy hidden files manually
cp -r ios-framework-v23-LEAN/.claude /path/to/YourApp/
cp -r ios-framework-v23-LEAN/.claude-plugin /path/to/YourApp/
cp ios-framework-v23-LEAN/.claudeignore /path/to/YourApp/
cp ios-framework-v23-LEAN/.mcp.json /path/to/YourApp/
cp ios-framework-v23-LEAN/.swiftlint.yml /path/to/YourApp/

# 3. Configure your project (worktree-safe @import — see CLAUDE.local.md.example)
cp .claude/templates/local-config.example.md ~/.claude/<your-project-slug>.local.md
# then uncomment + fill in the @~/.claude/<your-project-slug>.local.md line near
# the top of CLAUDE.md

# 4. Open in Claude Code
claude   # CLAUDE.md auto-loads → prints startup banner → /init-prd to begin

# 5. (Optional) Install only the plugin bundle your team needs
claude
> /plugin marketplace add /path/to/YourApp
> /plugin install ios-core@ios-claude-code-framework
```

### Recommended external plugin (v24.14)

This framework doesn't bundle it (it's Anthropic's own, not ours to ship),
but for Swift/iOS work it's worth installing once per machine:

```
/plugin install swift-lsp@claude-plugins-official
```

Gives Claude real SourceKit-LSP code intelligence — jump-to-definition,
find-references, type info, live diagnostics — instead of grep/glob for
Swift navigation. `session-start.sh` prints a one-line reminder if
`sourcekit-lsp` is on `PATH` but says nothing if it isn't (Xcode not
installed, or intentionally skipped); it's a suggestion, never a
requirement, and nothing in this framework depends on it being present.

---

## Architecture

```
ios-framework-v23-LEAN/
├── CLAUDE.md                              ← Claude's brain — auto-executes on startup (~192 lines)
├── CLAUDE.local.md.example               ← ★ v23: now documents @import pattern, not direct copy
│                                            (worktree-safe — see .claude/templates/local-config.example.md)
├── MASTER-PROMPT-PRD-iOS-v4.4.md         ← PRD generation (v4.4, Gate 1–9 quality checks)
├── PROMPTS_GENERATE_DOCS_v4_ULTIMATE.md  ← Docs prompts for any AI tool
├── PRD-Template-iOS-v4.4-EN.docx         ← Word template for PRD output
├── ANALYSIS.md                           ← Team1 vs Team2 vs Team3 decisions
├── CHANGELOG.md                          ← Version history
├── CREDITS.md                            ← ★ NEW v24.7 — skill lineage + comparative-audit sources
├── HUONG-DAN-SU-DUNG.md                  ← ★ v24.8 — current VN quick-start guide
│   (docs/archive/HUONG-DAN-SU-DUNG-IOS-FRAMEWORK-v15.md / v17.md ← stale,
│    archived here in v24.8, kept for history only — do not read these)
├── .gitignore                            ← Xcode + SPM + secrets (.env, .pem, .p12)
├── .claudeignore                         ← Context boundary — excludes build artifacts
├── .mcp.json                             ← MCP integrations (Figma, GitHub, Notion...)
├── .swiftlint.yml                        ← 40+ opt-in SwiftLint rules
├── .github/
│   └── workflows/ios-ci.yml             ← GitHub Actions: lint → test → build → security
│
├── .claude-plugin/
│   └── marketplace.json                  ← ★ NEW: registry for the 3 plugins below
│                                            (enables `/plugin marketplace add` + `/plugin install`)
│
├── .claude/                              ★ CANONICAL internal library — single source of truth
│   ├── settings.json                    ← permissions · hooks · agents · commands
│   ├── skills/                          ← ★ MOVED HERE from root — 82 skills, native auto-discovery
│   │   ├── core/     (16)  ← Swift, SwiftUI, Concurrency, Testing, Data
│   │   ├── ui/       (13)  ← Design, Emotion, Animation, Liquid Glass, Monetization
│   │   ├── quality/  (16)  ← Auditing, Debugging, Simulator, Accessibility (4×)
│   │   ├── advanced/ (10)  ← Security, Figma, macOS, visionOS, WidgetKit, Notifications
│   │   ├── release/  (25)  ← Full App Store Connect pipeline
│   │   ├── docs/      (3)  ← generate-docs v5.0 (LITE/STANDARD/ENTERPRISE)
│   │   └── INDEX.md        ← human catalog (NOT loaded into context — see file header)
│   ├── rules/                           ← ★ v23: 9/10 now path-scoped (`paths:` frontmatter),
│   │   │                                    auto-discovered natively, NOT @imported by CLAUDE.md
│   │   ├── swift-forbidden.md           ← scoped: **/*.swift
│   │   ├── swift-patterns.md            ← scoped: **/*.swift
│   │   ├── architecture.md              ← scoped: Domain/Data/Repository/UseCase
│   │   ├── feature-algorithm.md         ← scoped: **/Features/**
│   │   ├── checkpoint-format.md         ← scoped: CHECKPOINT.md, PROGRESS.md
│   │   ├── performance.md               ← scoped: Views/ViewModels
│   │   ├── security.md                  ← scoped: Auth/Keychain/Network/API
│   │   ├── ui-patterns.md               ← scoped: Views/Screens
│   │   ├── ux-hig-enforcement.md        ← scoped: Views/Screens
│   │   └── quality-gates.md             ← unscoped (intentional — CI/phase-gate checklist)
│   ├── templates/
│   │   └── local-config.example.md      ← ★ NEW v23: source for the @import local config
│   ├── commands/                        ← 9 slash commands (/init-prd, /go, /docs...)
│   │   └── README.md                    ← full 16-variant reference (4 most-used in CLAUDE.md)
│   ├── hooks/                           ← 12 lifecycle hooks (session, commit, memory...)
│   ├── agents/                          ← 7 specialist agents (canonical copy)
│   ├── agent-teams/                     ← multi-agent team config
│   ├── agent-memory/                    ← ★ CONSOLIDATED — single canonical memory store
│   │                                       (was split between root agent-memory/ and
│   │                                        .claude/agent-memory/ with diverging content)
│   └── worktrees/                       ← ★ CONSOLIDATED — git worktree docs + task board
│
├── plugins/                              ← Portable distribution bundles (opt-in install)
│   ├── ios-core/
│   │   ├── .claude-plugin/plugin.json   ← ★ FIXED — was plugins/ios-core/manifest.json
│   │   ├── agents/                         (wrong path, not recognized by Claude Code)
│   │   └── skills/                      ← curated subset, self-contained for standalone install
│   ├── ios-quality/
│   │   ├── .claude-plugin/plugin.json   ← ★ FIXED
│   │   ├── agents/
│   │   └── skills/
│   └── ios-release/
│       ├── .claude-plugin/plugin.json   ← ★ FIXED
│       ├── agents/
│       └── skills/
│
├── scripts/                              ← automation scripts
└── docs/
    ├── BUILD_WORKFLOW.md               ← INDEX + slice-loading rule (v25.2)
    └── workflow/PHASE_*.md             ← 12 per-phase slices; /go reads ONE
```

> **v22 STRUCTURE-FIX note:** this release does not change any Swift/skill *content* —
> it fixes 4 structural issues so the framework matches official Claude Code conventions:
> (1) skills moved into `.claude/skills/` for native auto-discovery + hot-reload,
> (2) plugin manifests moved to `.claude-plugin/plugin.json` so `/plugin install` works,
> (3) added root `.claude-plugin/marketplace.json` so the 3 plugins are installable as a marketplace,
> (4) consolidated the duplicated/diverging `agent-memory/` and `worktrees/` folders into one
> canonical location under `.claude/`.

> **v24.0-OPTIMAL note:** 3 token-economy fixes on top of v22, based on documented
> real-world Claude Code practitioner experience (context rot, conditional rule
> loading, worktree-safe config):
> (1) **CLAUDE.md cut ~43%** (335 → ~192 lines) — the 77-skill lookup table and full
> 16-command list were moved to `.claude/skills/INDEX.md` and `.claude/commands/README.md`
> respectively, since Claude Code already auto-discovers skills via each `SKILL.md`'s
> `description` frontmatter and doesn't need a manual table re-stated every session.
> (2) **9 of 10 rule files now carry `paths:` frontmatter** so they only enter context
> when Claude touches a matching file (e.g. `swift-patterns.md` only loads for `.swift`
> files, `ux-hig-enforcement.md` only for `Views/`) instead of all 10 loading on every
> single message regardless of relevance. `quality-gates.md` intentionally stays
> unscoped (it's a CI/phase-gate checklist, not a per-file rule). **Critical detail:**
> these are auto-discovered by Claude Code natively — they must NOT also be listed with
> `@.claude/rules/x.md` import syntax in CLAUDE.md, since `@import` always loads the
> target file at launch regardless of its `paths:` frontmatter, which would silently
> force all 10 rules into context anyway and defeat the whole point.
> (3) **`CLAUDE.local.md` migrated to the `@import` pattern** — official docs note
> `CLAUDE.local.md` is deprecated in favor of `@~/.claude/<file>.md` imports because
> imports work correctly across multiple `git worktree` checkouts, while a repo-local
> file needs manual re-copying into every new worktree. This framework uses worktrees
> for parallel agent work (see `worktrees/`), making this exactly the scenario the
> deprecation note calls out. The old repo-local file still works if preferred —
> see `CLAUDE.local.md.example` for both options.

---

## What's New in v25.2

Third audit — full detail in `CHANGELOG.md`.

**Aesthetics (Problem B).** Phase 4 — the one phase that writes every screen —
never read `design-direction.md`; it does now. `FW-GATE-18 (Aesthetic Verdict)`
at Phase 6.8 dispatches `@ui-reviewer` as a **read-only subagent** so the code's
author is not also its reviewer, and gives a screen a way to **fail** for looking
generic rather than for missing a token. `FW-GATE-16`'s "per feature" half, which
had shipped unreachable, is wired into Phase 4.

**Tokens (Problem A).** `BUILD_WORKFLOW.md` was 1,542 lines read whole on every
`/go` invocation to execute one task; it's now an index plus 12 phase slices, and
the saving is logged and measured rather than claimed. Nine hooks were reading
environment variables Claude Code doesn't set — including the v24.12 context-slice
guard and the v24.14 skill-usage tracker, neither of which had ever fired. Agent
frontmatter moved from the silently-ignored `allowed-tools:` onto real `tools:`,
plus `effort:` / `maxTurns:` / `skills:`. `settings.json` shed ~7KB of changelog
prose.

**PRD generator (`v5-EN`).** Phase 2M's aesthetic reasoning was being computed and
then deliberately discarded — only 12 hex values reached the PRD. It's now written
out as `Section 0.5`, two of its three landing zones that didn't exist have been
added, Section 14's motion tokens are derived per-app instead of being template
constants identical in every PRD, and `/design-direction` **ratifies** that
direction instead of re-deriving a competing one from scratch.

**Start here:** verify `scripts/ui-visual-capture.sh` on a real macOS host —
FW-GATE-16 and FW-GATE-18 both depend on an `xcrun` path that has never been run.

---

## What's New in v24.9-OPTIMAL (Bug Fixes vs v15)

| Fix | Severity | File | Issue |
|---|---|---|---|
| **session-start.sh banner** | P0 | `.claude/hooks/session-start.sh` | Version showed `v12.0`, "Memory files" printed 3× |
| **MEMORY_DIR paths** | P0 | 5 hooks | `"agent-memory"` → `".claude/agent-memory"` (canonical path) |
| **user-prompt-submit** | P0 | `.claude/hooks/user-prompt-submit.sh` | `export REMINDER=` was no-op; fixed to `echo` (Claude reads stdout) |
| **Coverage threshold** | P0 | `scripts/test-coverage.sh` + `quality-gates.md` | Conflict: 70% vs 80% → unified to 80% |
| **SubagentStop matcher** | P0 | `.claude/settings.json` | `matcher: ""` → `matcher: "*"` (hook was silently skipped) |
| **agent-memory/ init** | P1 | `.claude/agent-memory/` | `known-issues.md`, `project-decisions.md`, `team-preferences.md` missing |
| **Version strings** | P1 | 15+ files | "v4", "v4.4", "v12.0", "v14.1-FINAL" scattered → all → v24.9-OPTIMAL |
| **HUONG-DAN v12** | P2 | Root | Redundant; removed (v13 + v14 remain) |
| **README.md** | P2 | Root | Rewrote — removed stale v12.0 content blocks |

---

## Skill Categories

| Category | Count | Highlights |
|---|---|---|
| **core/** | 15 | SwiftUI Pro, Swift Concurrency Expert (6.2), SwiftData Pro+Expert, Testing Expert |
| **ui/** | 12 | Emotion Design, Liquid Glass (iOS 26+), Monetization UX, WidgetKit, Onboarding |
| **quality/** | 15 | 4× Accessibility Auditors, iOS Simulator, iOS Debugger Agent, Review Swarm |
| **advanced/** | 9 | OWASP Security, Figma→SwiftUI, visionOS, WidgetKit (deep), Notifications (deep) |
| **release/** | 24 | Full ASC pipeline: signing → archive → TestFlight → App Store → ASO |
| **docs/** | 2 | generate-docs v5.0 (LITE 8 / STANDARD 17 / ENTERPRISE 23 files) |

---

## Slash Commands

| Command | Purpose |
|---|---|
| `/init-prd` | Parse PRD → PROJECT_CONTEXT.md + PROGRESS.md |
| `/onboard-existing` | Adopt an existing/mid-build project without assuming a fresh start (v24.10) |
| `/migrate-uikit-swiftui` | Incremental, parity-gated UIKit → SwiftUI migration (v24.10) |
| `/go [--swift6]` | Autonomous build: Phase 3 → 10 |
| `/docs [--only-portfolio\|--only-diagrams\|--redo N\|--status]` | Phase 11: Generate docs |
| `/review [--security]` | Code review P0/P1/P2 + OWASP audit |
| `/test` | Run test suite + enforce 80% coverage |
| `/debug` | Domain-aware bug investigation |
| `/release [--testflight]` | App Store submission pipeline |
| `/ci [--lint-only\|--tests-only\|--fix]` | Full CI: lint → test → build → security |
| `/memory [--update\|--issues\|--decisions\|--architecture]` | Agent memory management |

---

## Upgrade from v14/v15

If upgrading from an existing project:

```bash
# Copy only config files — preserve your source code
cp -r ios-framework-v16-PRODUCTION/.claude /path/to/YourApp/
cp ios-framework-v16-PRODUCTION/.swiftlint.yml /path/to/YourApp/
cp ios-framework-v16-PRODUCTION/.mcp.json /path/to/YourApp/
# Optional: replace skills/
cp -r ios-framework-v16-PRODUCTION/skills /path/to/YourApp/
```

---

*iOS Claude Code Framework v24.14-OPTIMAL*  
*56+4 permissions · 82 skills · 10 rules · 15 hooks · 20 scripts + 1 shared lib · 7 agents · 12 commands · GitHub CI*
