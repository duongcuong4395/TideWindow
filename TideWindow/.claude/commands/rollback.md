# /rollback — return to the last known-good state

## Why this exists

Up to v25.0 the framework had **no undo**. `grep -rn "git revert|git reset|rollback"`
across `.claude/` and `scripts/` returned matches only inside skill
documentation — never as an operation the loop could perform.

That gap compounds with two other behaviours:

- `session-watchdog.sh` auto-commits every 5 minutes with `--no-verify`, so
  git history is a stream of *unvalidated* snapshots, not a set of restorable
  checkpoints. "The last commit" and "the last working state" are unrelated.
- `/go` has no retry ceiling (see `go.md` STEP 0.1d, added v25.1), so a task
  that cannot satisfy a gate could previously burn tokens indefinitely rather
  than stopping somewhere recoverable.

`/rollback` makes "go back" a real operation, and `bash-guard.sh` now blocks
raw `git reset --hard` so it's the only way to do it.

---

## Usage

| Command | Effect |
|---|---|
| `/rollback` | Interactive — list restore points, pick one |
| `/rollback --last-gate` | To the most recent commit where all gates passed |
| `/rollback --task <TASK_ID>` | To the state before that task started |
| `/rollback --phase <N>` | To the last commit of the previous phase |
| `/rollback --list` | Show restore points, change nothing |

---

## What a restore point is

Not every commit. Only commits carrying a verified marker:

```
[gate-pass]   all applicable gates green (written by /go after a clean task)
[phase-done]  a phase boundary
[checkpoint]  manual /checkpoint
```

Watchdog auto-commits (`[memory]`, `[session]`) are **excluded** — they are
crash insurance, not known-good states. That distinction is the whole point.

---

## Procedure

### STEP 1 — Never destroy uncommitted work

```bash
git stash push -u -m "pre-rollback $(date '+%Y-%m-%d %H:%M')" 2>/dev/null || true
git tag "rollback-from/$(date '+%Y%m%d-%H%M%S')" HEAD
```

The tag is unconditional. A rollback that cannot itself be undone is not a
safety feature. Recover with `git stash pop` and the tag.

### STEP 2 — Find restore points

```bash
git log --oneline -n 60 --grep='\[gate-pass\]\|\[phase-done\]\|\[checkpoint\]'
```

Show the user the candidates with their dates and phase, and which gates were
green. If none exist (a project built before v25.1), say so plainly and offer
the last commit that isn't a watchdog auto-commit, flagged as unverified.

### STEP 3 — Confirm, then move

Show what will be lost — file count and task IDs, not just a SHA:

```bash
git diff --stat <target>..HEAD
git log --oneline <target>..HEAD | grep -c '' # commits discarded
```

Ask for confirmation. Then:

```bash
git reset --hard <target>          # allowed here: bash-guard permits /rollback's own path
```

Prefer `git revert` when the branch is shared — a shared branch is exactly
where `--hard` ruins someone else's day.

### STEP 4 — Rewind the instruction pointer, not just the files

**This is the step that's easy to forget and breaks everything if you do.**
`PROGRESS.md` and `CHECKPOINT.md` are the loop's program counter. If the
working tree moves back and they don't, `/go` resumes at a task whose
preconditions no longer exist.

```
1. PROGRESS.md   — set every task after <target> back to PENDING
2. CHECKPOINT.md — set CURRENT_TASK to the first PENDING row; clear
                   INTERRUPTED_FILE; append a ROLLBACK entry with the reason
3. If <target> predates Phase 2.5, re-verify design-direction.md still exists
   (FW-GATE-15 blocks Phase 3 without it)
4. If project.yml changed: xcodegen generate
```

### STEP 5 — Verify before handing back

```bash
set -o pipefail
xcodebuild build -scheme "$SCHEME" -destination "$DESTINATION" \
  CODE_SIGNING_ALLOWED=NO | xcpretty
bash scripts/ci-checks.sh
```

If the restore point does not build, it was not a known-good state — say so
and offer the next one back. Do not leave the user at a broken commit while
reporting success.

### STEP 6 — Record it

```bash
git commit --allow-empty -m "[rollback] to <target> — <reason>"
```

Append to `.claude/agent-memory/project-decisions.md`: what was rolled back,
why, and what to do differently. A rollback with no recorded cause invites the
same failure next run.

---

## Gotchas

- **Never roll back past Phase 2.5** without checking `design-direction.md`
  survives. FW-GATE-15 will block `/go` and the cause won't be obvious.
- **The stash from STEP 1 is not automatically restored.** Tell the user it
  exists and how to get it.
- **`--phase` rewinds a whole phase.** For a single bad feature, `--task` is
  almost always what you want.
- **If `/rollback` is being used more than once a session**, the problem isn't
  recoverability — it's that a gate is too weak to catch the fault when it
  happens. Fix the gate.
