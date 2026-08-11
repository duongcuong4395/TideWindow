# STRUCTURE.md — Restructuring Audit Notes (2026-06-21, layout section refreshed 2026-07-06/v24.9)

> Companion to `ANALYSIS.md` and `CHANGELOG.md` (root — **not** `docs/meta/`,
> see correction note below).
> This file documents what changed in the original 2026-06-21 restructuring
> pass on the Team1 `v21.0-ULTIMATE` submission, and the recommended final
> repo layout once this framework is merged into a real Xcode project.
>
> **v24.9 correction:** the "Recommended final layout" section below (§2)
> had never been updated since 2026-06-21 despite the repo moving on 5+
> versions — it still said "14 lifecycle hooks" (actual: 13), "77 skill
> files" (actual: 82), and placed `ANALYSIS.md`/`CHANGELOG.md` under
> `docs/meta/` (they live at repo root; `docs/meta/` currently holds only
> `multi-agent.md` — a stale duplicate of `ANALYSIS.md` that *was* sitting
> there was archived to `docs/archive/` in this same pass, see CHANGELOG).
> Section 1 (bug list) is left untouched — it's a historical record of what
> that specific 2026-06-21 pass fixed and remains accurate as history.

---

## 1. Bugs found and fixed in this pass

| # | Issue | Severity | Fix |
|---|---|---|---|
| 1 | Root `.gitignore` was **missing entirely**, even though `README.md`'s own architecture diagram and `docs/meta/ANALYSIS.md`'s decision table both document it as a required root file. | P0 | Recreated `.gitignore` (Xcode/SPM/fastlane/secrets/Claude session state). |
| 2 | `README.md` Quick Start / Architecture / Upgrade sections referenced a stale folder name `ios-framework-v16-PRODUCTION` **11 times** — ironic, since the same README brags about fixing "version strings... 15+ files" for v21. | P1 | Replaced all 11 occurrences with `ios-claude-framework-v21.0-ULTIMATE`. |
| 3 | `.mcp.json` header carried `"_version": "v16.0-PRODUCTION"` while every other file says v21.0-ULTIMATE. | P1 | Updated to `v21.0-ULTIMATE`. |
| 4 | Two parallel `agent-memory/` folders existed — root-level and `.claude/agent-memory/` — with **overlapping filenames but different content** (`known-issues.md`, `project-decisions.md` differed), and some files (`agent-handoffs.md`, `session-log.md`) only existed at root even though all 6 hooks (`session-start.sh`, `session-end.sh`, `pre-compact.sh`, `stop.sh`, `subagent-start.sh`, `subagent-stop.sh`) hardcode `MEMORY_DIR=".claude/agent-memory"` and would silently fail to find them. | P0 | Merged everything into the canonical `.claude/agent-memory/`; conflicting content preserved as a dated review note instead of being discarded. Root `agent-memory/` removed. |
| 5 | `scripts/new-worktree.sh` created worktrees at `.claude/worktrees/$TASK`, but `worktrees/README.md` documents (and good practice requires) worktrees at top-level `worktrees/$TASK` — a full git worktree is a parallel **source checkout** (can include DerivedData-scale content), not lightweight `.claude/` config. The script also redundantly `cp -r`'d already git-tracked files (`.claude/`, `skills/`, `scripts/`, `CLAUDE.md`) that `git worktree add` checks out automatically. | P1 | Worktrees now created at `worktrees/$TASK`; only the gitignored `CLAUDE.local.md` is copied manually. |
| 6 | Root held 5 pure-narrative markdown files (`ANALYSIS.md`, `CHANGELOG.md`, two Vietnamese guides, `PROMPTS_GENERATE_DOCS_v4_ULTIMATE.md`) competing with `README.md`/`CLAUDE.md` for attention on first read. None of these paths are referenced by `@`-imports or scripts (verified by grep), so moving them is safe. | P2 | Moved into `docs/meta/`. `README.md` architecture tree updated to match. |

Not changed (by design, explained so it isn't mistaken for a bug):
- **`skills/` vs `plugins/*/skills/` duplication (~2.4 MB)** — confirmed byte-identical. This exists because Claude Code's plugin system requires each plugin to bundle its own skills to be self-contained/installable from a marketplace. If you don't plan to distribute `ios-core`/`ios-quality`/`ios-release` as installable Claude Code plugins, delete `plugins/` and reference `skills/` directly from `CLAUDE.md`. If you do, treat `skills/` as the single source of truth and regenerate `plugins/*/skills/` from it (e.g. a `scripts/sync-plugins.sh`) rather than hand-editing both copies.
- **`.claude/worktrees/SHARED_TASKS.md`** is a *coordination board* (multi-agent task claims), a different concept from the actual worktree checkouts now living at top-level `worktrees/`. Kept as-is, just no longer confused with the checkout location.

---

## 2. Recommended final layout (framework + real Xcode project)

This repo, as shipped, is **tooling only** — it has no Xcode project yet.
It's designed to be copied into the root of a real iOS project. Once merged,
a clean professional layout looks like this:

```
YourApp/                              ← git repo root = Xcode project root
├── .claude/                          ← Claude Code native config (don't rename)
│   ├── settings.json                 ← permissions, hooks wiring
│   ├── rules/                        ← 9 always-imported rule files
│   ├── commands/                     ← /init-prd /go /docs /review /test ...
│   ├── agents/                       ← 7 specialist sub-agents
│   ├── hooks/                        ← 13 lifecycle hooks
│   └── agent-memory/                 ← single canonical memory store
├── docs/
│   ├── BUILD_WORKFLOW.md             ← index only (v25.2); /go reads one slice
│   ├── workflow/PHASE_*.md           ← 12 per-phase slices, read by /go at runtime
│   ├── archive/                      ← superseded docs kept for history (not read at runtime)
│   └── meta/                         ← narrative docs, not read at runtime
│       └── multi-agent.md
├── ANALYSIS.md, CHANGELOG.md, CREDITS.md, README.md  ← at repo root, not docs/meta/
├── skills/                           ← 82 skill files (source of truth)
├── plugins/                          ← optional — only if publishing as Claude Code plugins
├── scripts/                          ← bootstrap, CI checks, worktree helper
├── worktrees/                        ← actual `git worktree add` checkouts (gitignored)
│
├── YourApp/                          ← ★ the real Xcode app target source
│   ├── App/                          ← entry point, DI container, router, app state
│   ├── Domain/                       ← Entities, Repository protocols, UseCase protocols
│   ├── Data/                         ← Repository impls + mocks, Persistence, Network
│   ├── Features/                     ← one folder per feature (View + ViewModel + Tests)
│   ├── UI/                           ← Theme, Components, Modifiers (shared design system)
│   ├── Core/                         ← Error, State, Extensions, Security, Utilities
│   └── Resources/                    ← Localizable.strings, Assets.xcassets
├── YourAppTests/ , YourAppUITests/
├── YourApp.xcodeproj (or .xcworkspace + Package.swift if SPM-modularized)
│
├── .github/workflows/ios-ci.yml
├── .swiftlint.yml
├── .mcp.json
├── .gitignore / .claudeignore
├── CLAUDE.md                         ← must stay at repo root (Claude Code convention)
├── CLAUDE.local.md                   ← gitignored, generated from CLAUDE.local.md.example
├── PROJECT_CONTEXT.md / PROGRESS.md / CHECKPOINT.md   ← generated by /init-prd + /go
└── README.md
```

Principles behind this layout:
1. **Only `.claude/` and `CLAUDE.md` are special to Claude Code** — keep them exactly where Claude Code expects them; everything else (`skills/`, `docs/`, `scripts/`) is plain reference material invoked by path from `CLAUDE.md`/rules, so it can live wherever makes sense for humans.
2. **Framework/tooling folders and the actual app source never share a name** (`skills/scripts/docs/plugins` vs `App/Domain/Data/Features/UI/Core`), so they coexist at the same root level without visual collision — no need to nest the framework under an extra wrapper folder, which would mean rewriting every `skills/...`/`scripts/...` path reference across `CLAUDE.md`, `docs/BUILD_WORKFLOW.md`, and the hook scripts (high risk, low payoff).
3. **One canonical location per concept** — this is the actual fix this pass made: a single `agent-memory/`, a single place worktrees get checked out, one version string everywhere.
4. **Anything git-tracked doesn't need manual copying between worktrees** — `git worktree add` already includes it; only gitignored local files (`CLAUDE.local.md`) need an explicit copy step.

`App-Skeleton/` in this package is a non-functional preview of the `YourApp/` source tree above (see `App-Skeleton/README.md`) — delete it once you've started a real project; Claude scaffolds the real thing for you in Phase 3 of `/go`.
