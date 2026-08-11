# Migrating v25.2 → v26.0

**Nothing in your project files changes.** `PROGRESS.md`, `CHECKPOINT.md`,
`PROJECT_CONTEXT.md` and every `.claude/context/*.md` format is untouched. An
in-flight build can be upgraded mid-run.

## Day one

```bash
bash scripts/conformance.sh          # must be green before anything else
bash scripts/migrate-agent-memory.sh # namespaces agent-memory (idempotent)
bash scripts/gate-run.sh --list      # 26 gates
```

If `conformance.sh` fails on your tree, it is telling you about a mechanism that
was already dead in v25.2 — the harness is new, the defect is not.

## What is new that you must decide about

### Phase 3.5 — opt-in by default, and the reason to upgrade

Insert between Phase 3 and Phase 4. Three screens × two structurally different
compositions, rendered, decided, distilled into `design-vocabulary.md`.

**You can skip it.** Without `design-vocabulary.md`, Phase 4 falls back to
direction-only — exactly v25.2 behaviour, no errors. But skipping it means
skipping the one change in this release that addresses *generative* quality
rather than conformance, and Phase 6 no longer has its divergence step to fall
back on (deleted, superseded).

**It is blocked on one thing:** `ui-visual-capture.sh` must actually render.
Deciding compositions from source defeats the purpose, so FW-19 returns
INCONCLUSIVE without a simulator host. **Verify that script first.**

### The prompt-hook

Fires on every View write and costs a small model call each time. If you want it
off: delete the `PostToolUse` group carrying `view-authoring-check.md` from
`.claude/settings.json`. Everything else keeps working.

### Agent memory

Agents now declare `memory: project`, so Claude Code writes
`.claude/agent-memory/<agent-name>/`. The migration script moves the framework's
flat files into `_shared/` and leaves symlinks, so un-updated scripts keep
working. Delete the symlinks once you have updated your own references.

### Thinking budget

`MAX_THINKING_TOKENS: 8000` in `settings.json` `env`, plus per-phase guidance in
`go.md`. Lower it if latency matters more than judgment quality on your project —
but note it propagates to subagents and compaction.

## Renames

| v25.2 | v26.0 | Note |
|---|---|---|
| `FW-GATE-11` | `FW-11` | old spelling still resolves |
| `GATE UX-7` | `UX-7` | unchanged, now registry-backed |
| `TASK_7.0: audit-fanout` | `TASK_7.0: review-fanout` | matches the preset it dispatches |
| `TASK_6.0` Step B | **deleted** | superseded by Phase 3.5 |
| gates defined in `quality-gates.md` | `.claude/gates/registry.json` | that file is now commentary |

## If you customised v25.2

- **Added a gate?** Add it to `registry.json` or `conformance.sh` §3 will fail it
  as uncited. That is the point.
- **Added a hook?** It must respond to a real payload or land on
  `is_deliberately_silent()` **with a written reason**. Also the point.
- **Edited `quality-gates.md` definitions?** Move them into the registry; the
  prose file no longer defines anything.
- **Edited `docs/BUILD_WORKFLOW.md`?** It has been an index since v25.2; the
  bodies are in `docs/workflow/PHASE_*.md`, and the v25.1 monolith is preserved
  at `docs/archive/` for diffing.

## Rollback

v26 adds files and rewires config; it deletes no project data. Restore your v25.2
`.claude/settings.json` and delete `.claude/gates/` to revert. `design-vocabulary.md`
is additive — Phase 4 ignores it if absent.
