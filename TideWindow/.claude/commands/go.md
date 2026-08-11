# /go — Autonomous iOS Build Driver

## Purpose
**The only command needed after /init-prd.**

Reads PROGRESS.md + CHECKPOINT.md → determines current position → continues work →
updates both files → commits → repeats. Stops when human action is needed or everything is done.

**After a session reset, just type:** `/go`

---

## STEP 0 — STARTUP PROTOCOL (runs every time /go is called)

### 0.1 Read state
```
1. Read PROGRESS.md → extract: CURRENT_PHASE, CURRENT_TASK, overall status, and the Context column value for CURRENT_TASK
2. Read CHECKPOINT.md → extract: INTERRUPTED_FILE (if any), LAST_POSITION, ACTIVE_CONTEXT_SLICES (if any, see 0.1b)
3. Read PROJECT_CONTEXT.md → this is ONLY the index (~<120 lines) — it no longer holds all PRD knowledge (v24.10+)
4. Read `docs/workflow/PHASE_<CURRENT_PHASE>.md` → load the phase spec

   THINKING BUDGET (v26 — new; v25.2 had none in this loop at all):
     Phase 3.5, 6, 6.8, 7  → think hard. Composition choice, aesthetic
       verdicts and security reasoning are judgment calls, and the loop's
       extended-thinking configuration is INHERITED by subagents and by
       context compaction — so under-budgeting here degrades every delegated
       task too, not just this one.
     Phase 1, 2, 3, 8-11   → normal. Scaffolding, wiring and docs are
       mechanical; extra thinking buys nothing and costs latency.
     Phase 4                → normal per task, EXCEPT the first screen of each
       feature, which sets the pattern the rest of the feature copies.
   ⚠️ v25.2 (Workflow Slicing): this said "Read docs/BUILD_WORKFLOW.md",
   which was 1,542 lines / ~14k tokens, loaded whole on EVERY /go invocation
   to run one task in one phase. It is now an index; the phase bodies live in
   docs/workflow/PHASE_*.md. Read ONLY the current phase's slice — Phase 4 is
   125 lines, not 1,542. Do not read sibling slices "for context"; at a phase
   boundary holding two briefly is expected and fine.
   Log it, same as 0.1b does for context slices, so the saving is MEASURED and
   not merely claimed — append to .claude/agent-memory/session-log.md:
   `[workflow-slice] PHASE=<n> SLICE=<path> ACTION=<read|reuse> SLICE_LINES=<n> MONOLITH_LINES=<n>`
   `MONOLITH_LINES` is `bash scripts/gen-slice-index.sh --total` — computed at
   log time, never the literal 1523 this line carried until v26.2 (P2-12).
   The real total is 1932; the stale constant made the savings look larger.
```

> **v24.10 change**: previously step 3 loaded all filtered PRD knowledge
> into context every time `/go` ran — expensive on multi-page PRDs. From
> v24.10, `PROJECT_CONTEXT.md` is a small index only; detail lives in
> `.claude/context/*.md` (read on demand per 0.1b below). If the project
> was created by a framework version older than v24.10 (no
> `.claude/context/`), `/go` falls back to reading `PROJECT_CONTEXT.md` as
> the old full-knowledge file — no error.

### 0.1b Load the RIGHT context slice for the current task (do NOT load all of `.claude/context/`)

```
1. From the "Context" column of CURRENT_TASK in PROGRESS.md → get the slice path (e.g. context/features/f-003-payment.md)
2. If the value is "-" → no relevant slice, skip, PROJECT_CONTEXT.md (index) alone is enough
3. If that slice is ALREADY loaded in the current session's context (not lost to a compaction since it was last read) → REUSE, don't re-read from disk
4. Otherwise → Read [slice path] — ONLY the file(s) listed, not all of .claude/context/features/*.md
5. Log the decision (v24.12) — append one line to .claude/agent-memory/session-log.md:
   `[context-slice] TASK=<task_id> SLICE=<path or "-"> ACTION=<read|reuse|skip> SLICE_LINES=<wc -l of the slice, or 0> PRD_LINES=<wc -l of the full PRD>`
   This is the only source of truth for whether Context Slicing is actually
   saving anything — scripts/context-savings-report.sh tallies these lines
   into a measured total instead of the architectural claim v24.10/v24.11
   shipped with no data behind it. A missing/malformed line just means one
   task doesn't count toward the report — never block on this step.
```

Example: current task is `F-003 | PaymentView | context/features/f-003-payment.md`
→ read only `.claude/context/features/f-003-payment.md`, not the other feature slices.

> **Guardrail (v24.12)**: `.claude/hooks/context-slice-guard.sh` (PreToolUse
> on Read) prints a note — it does not block — if a Read targets a
> `.claude/context/features/*.md` file other than the one CURRENT_TASK's
> Context column names. If you see that note and the extra read wasn't
> intentional (e.g. cross-referencing two features on purpose), that's the
> signal STEP 0.1b step 4 above wasn't followed — go back to the listed
> slice only.

### 0.1b-note Commit markers (v25.1)

Every commit `/go` makes must carry a marker so `/rollback` can tell a
known-good state from a crash snapshot:

```
[gate-pass]  <task> — all applicable gates green   ← a restore point
[blocked]    <task> — bound breached, see CHECKPOINT
[phase-done] Phase <N> complete                    ← a restore point
```

`session-watchdog.sh` commits are `[memory]`/`[session]` and are explicitly
NOT restore points — they are 5-minute crash insurance written with
`--no-verify`, so they represent unvalidated work.

### 0.1c FW-GATE-15 precheck (v25.0 — blocking)

```bash
bash scripts/design-direction-check.sh || {
  echo "⛔ Phase 3+ blocked: no valid design direction."
  echo "   Run /design-direction first (Phase 2.5)."
  exit 1
}
```

> Skipping this does not break the build — it produces an app that passes every
> gate in `.claude/gates/registry.json` while looking exactly
> like every other app this framework has produced. That failure mode is
> invisible to every other check, which is why it gets a blocking gate rather
> than a warning.
>
> Genuinely don't want one (throwaway spike, internal tool): `/go --no-direction`
> proceeds and records `DIRECTION: WAIVED` in CHECKPOINT.md, so the choice is on
> the record instead of an omission nobody notices.

### 0.1d Loop bounds (v25.1 — the autonomous loop had none)

> `grep -n "max|limit|budget|iteration|retry|attempt"` in the v24.14 `go.md`
> returned **nothing**. An unbounded autonomous loop on a metered API, with no
> retry ceiling and (before v25.1) no rollback, is an operational risk long
> before it is a correctness one: a task that cannot satisfy a gate retries
> until a human notices.

Maintain these counters in `CHECKPOINT.md` and enforce them:

| Bound | Default | On breach |
|---|---|---|
| `MAX_TASK_ATTEMPTS` | 3 | Stop. Write `BLOCKED: <task> — <last gate failure>` to PROGRESS.md and hand back to the human with the three failure messages. |
| `MAX_GATE_RETRIES` | 2 per gate per task | Stop. A gate failing three times is a spec problem, not a code problem — re-read the slice before touching code again. |
| `MAX_CONSECUTIVE_TASKS` | 8 | Pause, summarise what landed, ask whether to continue. Prevents an overnight run from drifting far past where a human would have intervened. |
| `MAX_BUILD_FAILURES` | 3 consecutive | Stop and suggest `/rollback --last-gate`. Three failed builds in a row means the last known-good state is behind you. |

```
On any breach:
  1. git commit the current state with [blocked] (never leave work uncommitted)
  2. Write the reason in CHECKPOINT.md — the ACTUAL error, not "task failed"
  3. STOP. Do not attempt an adjacent task to "make progress" —
     the next task probably depends on the broken one.
```

> Override for a deliberate long run: `/go --max-tasks 30`. Set it explicitly;
> don't remove the bound.

### 0.2 Detect state

**Case A — Fresh start (PROGRESS.md not found):**
```
→ Notify: "PROGRESS.md does not exist. Please run /init-prd first."
→ STOP
```

**Case B — INTERRUPTED_FILE found in CHECKPOINT.md:**
```
→ Execute INTERRUPTED_FILE_RECOVERY (see Section 1 below)
→ After recovery: continue NORMAL_LOOP
```

**Case C — No interrupted file:**
```
→ Continue NORMAL_LOOP from CURRENT_TASK in PROGRESS.md
```

---

## SECTION 1 — INTERRUPTED_FILE_RECOVERY

When CHECKPOINT.md has a file in the "🔄 IN PROGRESS" section:

### 1.1 Audit the actual file
```bash
cat [path/to/interrupted_file.swift]
```

Classify:
- **EMPTY** (0-5 lines): recreate from scratch
- **PARTIAL** (has struct/class header but missing implementation): implement the missing parts
- **COMPLETE** (has full logic): skip, mark as done in CHECKPOINT/PROGRESS

### 1.2 Handle by classification
- EMPTY or PARTIAL → implement per task spec in `docs/workflow/PHASE_<n>.md`
- COMPLETE → skip, update CHECKPOINT/PROGRESS to done

### 1.3 After recovery
```
→ Update CHECKPOINT.md: remove "🔄 IN PROGRESS" entry, move to "✅ DONE"
→ git add . && git commit -m "[recovery] Complete interrupted: [filename]"
→ Continue NORMAL_LOOP
```

---

## SECTION 2 — NORMAL_LOOP

```
REPEAT:
  task = get_next_pending_task(PROGRESS.md)
  IF task == null → ALL_DONE, exit loop
  IF task.type == MANUAL_GATE → MANUAL_PAUSE
  ELSE → EXECUTE_TASK(task)
  UPDATE_PROGRESS(task → DONE)
  COMMIT
UNTIL done or interrupted
```

### 2.1 Determine the next task

Read PROGRESS.md, find the first task with status `⏳ PENDING` in the current phase.
If the current phase is done → move to the **next phase in `PHASE_ORDER`**, which
PROGRESS.md states on its own line — **not** the next whole integer.
Note the task's Context column value — load it per 0.1b before executing.

```bash
# get_next_pending_task — first ⏳ PENDING row, in PHASE_ORDER sequence.
# gen-progress.sh writes the phase sections in PHASE_ORDER, so file order IS
# schedule order. One awk pass, no shell word-splitting: /go's Bash tool runs
# under zsh on macOS, where `for P in $ORDER` does NOT split on spaces.
awk '
  /^## PHASE [0-9]/                          { phase = $3 }
  phase && /⏳ PENDING/ && /^\| (F-)?[0-9]/  { print "NEXT_PHASE: " phase
                                               print "NEXT_TASK:  " $0; exit }
' PROGRESS.md
```

> **v26.1 (F-01) — why the `PHASE_ORDER` walk replaced "move to next phase".**
> Two of this framework's phases are decimals: **2.5** (Design Direction, FW-15)
> and **3.5** (Visual Language Prototype, FW-19 — the only gate that *generates*
> rather than rejects). Any scheduler that advances 3 → 4 skips 3.5 silently.
> Compounding it, no PROGRESS.md writer emitted a 2.5, 3.5, 6.7, 6.8 or 11 row
> at all until `scripts/gen-progress.sh`, so there was nothing to skip *to*:
> FW-18 and FW-19 were fully specified, cited by `conformance.sh` section 3, and
> unreachable. Section 3 checks that a gate id is **cited in prose**, not that
> the loop can ever **arrive** at it.
>
> `PHASE_ORDER` is written into PROGRESS.md by the generator, from
> `docs/BUILD_WORKFLOW.md`'s arrow chain. Read the order from the file; never
> re-derive it by incrementing.

### 2.2 Before executing task — update CHECKPOINT

```markdown
# Update CHECKPOINT.md immediately:

## 📍 CURRENT POSITION
Phase: [X] | Task: [task_id] | Status: 🔄 RUNNING
Started: [timestamp]

## ACTIVE_CONTEXT_SLICES
[slice path from PROGRESS.md's Context column for this task, or "none" if "-"]

## 🔄 IN PROGRESS
[Nothing yet — task just started]
```

`ACTIVE_CONTEXT_SLICES` lets the *next* `/go` invocation — after a context
compaction — know exactly which slice(s) to reload instead of guessing or
reloading everything under `.claude/context/`.

### 2.3 Execute task

See TASK EXECUTION section in CLAUDE.md (embedded in GO_PROTOCOL).

### 2.4 After task completes

```
→ Update CHECKPOINT.md: clear "🔄 IN PROGRESS", add completed file to "✅ DONE"
→ Update PROGRESS.md: task → ✅ DONE, update CURRENT_PHASE/TASK
→ git add . && git commit -m "[Phase X] Done: [task_name]"
→ Continue LOOP
```

---

## SECTION 3 — MANUAL_PAUSE

When task type is `manual_gate`:

```
1. Print clear instructions for what the user must do manually
2. Update CHECKPOINT: STATUS = WAITING_FOR_HUMAN, task name = current manual task
3. Update PROGRESS: task → ⚠️ WAITING
4. git commit
5. STOP — print:
   "═══════════════════════════════════════════════
   ⚠️  MANUAL ACTION REQUIRED
   [Instructions for what to do]
   After completing: type /go to continue
   ═══════════════════════════════════════════════"
```

---

## SECTION 4 — ALL_DONE

When all phases and tasks in PROGRESS.md are ✅ DONE:

```
Print:
  🎉 PROJECT COMPLETE!
  ══════════════════════════
  All [N] phases and [M] tasks completed.
  Final git commit: [hash]
  Ready for App Store submission → run /release
  ══════════════════════════
```

---

## Flags (for manual intervention)

| Flag | Effect |
|------|--------|
| `/go --skip-phase 6` | Skip entire phase 6, continue from phase 7 |
| `/go --redo task 3.4` | Re-run task 3.4 even if marked DONE |
| `/go --status` | Print current state without executing |
| `/go --dry-run` | Show what would happen without doing it |
| `/go --no-direction` | Waive FW-GATE-15 (v25.0). Records `DIRECTION: WAIVED` in CHECKPOINT.md. For throwaway spikes only |
| `/go --max-tasks <N>` | Raise `MAX_CONSECUTIVE_TASKS` for a deliberate long run (v25.1) |
| `/go --resume-blocked` | Retry a task that hit `MAX_TASK_ATTEMPTS`, after you've fixed the cause (v25.1) |
