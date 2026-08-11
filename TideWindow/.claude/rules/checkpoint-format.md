---
paths:
  - "**/CHECKPOINT.md"
  - "**/PROGRESS.md"
---
# Checkpoint & Progress Format — v24.14-OPTIMAL

## CHECKPOINT.md Format
```markdown
# CHECKPOINT — Session State
> LAST_UPDATED: YYYY-MM-DD HH:MM:SS

## CURRENT_POSITION
PHASE: [N] | TASK_ID: [X.Y] | TASK_NAME: [...] | STATUS: [IN_PROGRESS|DONE|WAITING]

## ACTIVE_CONTEXT_SLICES
[path(s) under .claude/context/ that CURRENT_TASK's Context column points
to, or "none"] — added v24.10 (Context Slicing). Lets the next /go
invocation, after a context compaction, reload exactly the slice(s) the
interrupted task needed instead of guessing or reloading everything under
.claude/context/. Projects created before v24.10 (no .claude/context/) can
leave this "none" — /go falls back to the old full-PROJECT_CONTEXT.md read.

Related but separate (v24.12): `.claude/context/.prd-snapshot/pending-verification.log`
tracks PRD changes NOT yet reflected in their slice — a different thing
from ACTIVE_CONTEXT_SLICES (which is "what does the interrupted task need
reloaded", not "what's stale"). Check it with `bash scripts/context-slice-audit.sh`.

## INTERRUPTED_FILE
[path/to/file.swift] or none

## COMPLETED_THIS_SESSION
- HH:MM | [filepath] | [git_hash]

## NEXT_ACTION
[description]
```

## PROGRESS.md Status Codes
- ✅ DONE        — Task complete, committed
- 🔄 IN_PROGRESS — Currently executing
- ⏳ PENDING     — Not yet started
- ⚠️ WAITING     — Manual gate, user action required
- ❌ BLOCKED     — Blocked by dependency or error
- 🔍 NEEDS_VERIFICATION — (added v24.10) Task was found by `/onboard-existing`
  or `/migrate-uikit-swiftui` to look plausibly complete, but automated
  evidence wasn't conclusive enough to assign `✅ DONE` outright — for
  example, a feature has a View + ViewModel but no test, or a migrated
  screen hasn't passed parity testing yet. Different from `⏳ PENDING` (not
  started) and `⚠️ WAITING` (needs a specific manual action) — this status
  means a human should look at the evidence and either confirm it as
  `✅ DONE` or downgrade it to `⏳ PENDING`.

## Git Commit Message Format
```
[Phase X] task_id: short description
Examples:
  [Phase 3] 3.2: create-folder-structure
  [Phase 4] F-001: user-auth-viewmodel
  [Phase 6] 6.0: emotion-audit-complete
  [recovery] Complete interrupted: UserViewModel.swift
```
