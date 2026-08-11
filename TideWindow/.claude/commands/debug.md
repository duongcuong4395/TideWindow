# /debug — Debug a bug with domain context

## Purpose
Debug a bug with full context from the PRD — not just a syntactic fix, but verify correctness against domain rules.

## ⛔ Scope & Stop Conditions
- Only edit the file(s) directly responsible for the bug. Do not refactor unrelated code found along the way — note it instead.
- If the fix would touch more than 3 files or change a public API/protocol signature, stop after Step 4 (Analyze) and confirm the fix plan with the user before editing.

## Process

### Step 1: Gather information
Ask user (if not already provided):
1. Bug description: "What is happening?" vs "What is expected?"
2. Steps to reproduce
3. Suspected file/function (if known)
4. Error message / crash log (if any)

### Step 1.5: Sharpen vague reports (if needed)
If the bug description from Step 1 is a single vague sentence (no repro steps, no
error message), invoke `.claude/skills/meta/prompt-master/SKILL.md` to turn it into
a complete report matching the 4 items in Step 1, before continuing. See
`.claude/skills/meta/prompt-master/FRAMEWORK-BRIDGE.md` (Hook 2).

### Step 2: Read domain context (context-slice reuse — v24.11/v24.13)
If the slice(s) below are already loaded in this session's context (not lost to
a compaction since last read) → REUSE, don't re-read from disk. Otherwise:
1. Read `.claude/context/domain-model.md` — "Domain Rules" section (moved out
   of `PROJECT_CONTEXT.md` in v24.10; that file is index-only now)
2. If the bug is inside a specific feature, read that feature's slice —
   `.claude/context/features/[feature-slug].md` — for its Acceptance Criteria.
   Only fall back to `docs/PRD.md` directly if no matching slice exists yet
   (e.g. bug in Phase 3 foundation code with no feature slice).

### Step 3: Read debug skill
Read `.claude/skills/quality/ios-debugger-agent/SKILL.md`

### Step 4: Analyze
1. Trace the code path related to the bug — if the swift-lsp plugin's
   jump-to-definition/find-references tools are available, prefer them over
   grep for this (more precise, cheaper in tokens for anything beyond a
   flat text match); fall back to grep/glob if not installed
2. Compare against domain rules in `.claude/context/domain-model.md`
3. Identify: is this a logic bug, UI bug, or misunderstood requirement?

### Step 5: Fix
1. Propose a fix with explanation
2. Verify the fix does not break other domain rules
3. Write a test to prevent regression

### Step 6: Verify
Build and run related tests. Confirm the fix does not cause regressions.
