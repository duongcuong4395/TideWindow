---
name: onboard-existing
description: Adopt an existing or partially-built iOS project under this framework's control — audit the real codebase, reverse-engineer or reconcile PROJECT_CONTEXT.md against any available PRD, generate a PROGRESS.md that honestly reflects what is already built vs. missing, and prepare CHECKPOINT.md so /go can resume safely from the true current state. Use instead of /init-prd whenever there is already Swift code on disk (mid-build project, inherited codebase, or a finished app you want to bring under framework maintenance) rather than starting from zero.
---

> New in v24.10 — ported from the parallel iOS-Codex-Framework lineage
> (`onboard-existing`, added there in v1.0), adapted to this framework's
> native `.claude/commands/` slash-command convention and Context Slicing
> layout. See CHANGELOG.md for the comparison this was ported from.

---

# /onboard-existing — Adopt an existing or partially-built iOS project

## Why this command exists

`/init-prd` assumes you're starting from zero: `PROGRESS.md` always
initializes with every phase at `⏳ PENDING`, Phase 0–2 auto-marked
`✅ DONE`. If you run `/init-prd` on a project that **already has hundreds
of Swift files**, Claude builds a `PROGRESS.md` that lies — forcing `/go` to
rebuild things that already exist, or worse, overwrite/conflict with code
that's already working.

`/onboard-existing` solves that directly: it **surveys the truth on disk
first**, then builds state from that — never assumes.

## Scope & limits (read before using)

- **Does not touch code.** This command only reads, analyzes, and writes 3
  state files (`PROJECT_CONTEXT.md`, `PROGRESS.md`, `CHECKPOINT.md`) plus an
  audit report.
- **Does not guess.** Anywhere automated evidence isn't conclusive, the task
  is marked `🔍 NEEDS_VERIFICATION` (see `.claude/rules/checkpoint-format.md`)
  instead of being carelessly assigned `✅ DONE` or `⏳ PENDING`.
- After running, **you (the human) must review the `NEEDS_VERIFICATION`
  list** before letting `/go` continue automatically — this step can't be
  100% safely automated away.

---

## STEP 0 — Run the read-only audit

```bash
bash scripts/audit-existing-codebase.sh
```

Read the output carefully: Swift file count, UI framework in use
(SwiftUI/UIKit), concurrency style, test file count, any existing PRD/state
files, existing CI, forbidden-pattern violations
(`.claude/rules/swift-forbidden.md`), TODO/FIXME count, git history depth.

If the audit reports **fewer than 10 Swift files** → stop, suggest the user
switch to `/init-prd` instead (this is close to an empty project, not a
mid-build one).

## STEP 1 — Determine onboarding mode

**Mode A — PRD available for comparison** (the client provided a PRD for an
already-built app, or STEP 0's audit found an old PRD in the repo):
1. Read the PRD the same way `/init-prd` does (use
   `.claude/skills/meta/prompt-master/SKILL.md` if the PRD isn't already in
   the expected structure).
2. For each feature/section in the PRD, cross-check against what actually
   exists under `Features/` on disk (folder names, file names, matching
   ViewModel/View/Test).
3. Classify each feature: **Fully built** (has View + ViewModel + at least 1
   test, no forbidden-pattern violations) / **Partially built** (missing one
   of those pieces) / **Not built** (no trace found).

**Mode B — No PRD available** (original PRD lost, or the app was hand-built
from the start):
1. Enumerate features by subfolder name under `Features/` (or the
   equivalent structure found in STEP 0).
2. For each feature, skim the code to summarize its function (don't infer
   beyond what the code actually shows).
3. Write `PROJECT_CONTEXT.md` with a clear header:
   `⚠️ REVERSE-ENGINEERED FROM CODE — NO ORIGINAL PRD, NEEDS CONFIRMATION
   WITH PROJECT OWNER` at the top of the file — don't present it as if it
   were as reliable as normal PRD-derived context.

## STEP 2 — Build PROJECT_CONTEXT.md (index) + Context Slices

> Same principle as `/init-prd`: `PROJECT_CONTEXT.md` is a small index only;
> detail lives in `.claude/context/`. See CHANGELOG.md v24.10 entry for the
> full rationale ("Context Slicing").

```bash
mkdir -p .claude/context/features
```

`PROJECT_CONTEXT.md` (index, keep under ~120 lines) — same structure as
`/init-prd` (App Identity, slice index table, Section 9
"[NEED CONFIRMATION]"), plus one new section at the top:

```markdown
## 📊 ONBOARDING SUMMARY (onboard-existing, [timestamp])
- Mode: [A — PRD available | B — reverse-engineered]
- Total Swift files: [N] | Test files: [M]
- UI framework detected: [SwiftUI | UIKit | both]
- Concurrency style detected: [async/await | completion handler | Combine | mixed]
- Forbidden-pattern violations found: [list + file count, from STEP 0]
- "Fully built" features: [list]
- "Partially built" features: [list]
- "Not built" features: [list]
```

Write detail into the matching slice (same as `/init-prd` STEP 3.3–3.4c, 3.5–3.6):
- `.claude/context/domain-model.md` — entities/business rules found in code
  (Mode B) or from PRD Section 3-4 (Mode A)
- `.claude/context/design-system.md` — actual colors/components in use
  (read from `UI/Theme/*.swift` if Mode B) or from PRD Section 12-13 (Mode A)
- `.claude/context/nfr-security.md` — existing security/perf patterns, or
  PRD Section 7, 14 if Mode A
- `.claude/context/ux-behavior.md` — JTBD/cognitive-load patterns inferred
  from onboarding/empty-state code (Mode B) or PRD Section 15 (Mode A)
- `.claude/context/interaction.md` — gesture/haptic/navigation patterns
  found in code (Mode B) or PRD Section 16-17 (Mode A)
- `.claude/context/features/[feature-slug].md` — 1 file per feature, noting
  the STEP 1 classification (Fully built / Partially built / Not built) +
  acceptance criteria if Mode A has a PRD, or a summary of what the code
  does if Mode B

**If Mode A (a PRD exists)** — establish the PRD snapshot baseline now
(v24.12, same rationale as `/init-prd` STEP 3.7 — without this, the first
real PRD edit after onboarding would be treated as "first run" and its
delta report silently skipped):
```bash
source scripts/lib/prd-slice-diff.sh 2>/dev/null && prd_diff_and_ledger "<path-to-PRD.md>"
bash scripts/context-slice-audit.sh
```
**If Mode B (no PRD)** — skip this; the diff/ledger system is PRD-section
based and has nothing to snapshot against. `scripts/context-slice-audit.sh`
checks 2 and 3 (PROJECT_CONTEXT.md/PROGRESS.md references vs disk) still
apply and are worth running.

## STEP 3 — Build PROGRESS.md from real evidence

For each phase (using the same phase model as `/go`/`/init-prd`):
- Clear evidence it's complete (feature classified "Fully built" in STEP 1,
  compiles) → `✅ DONE` with a note `(confirmed by onboard-existing, [date])`
- Exists but partial, or has a forbidden-pattern violation →
  `🔍 NEEDS_VERIFICATION` with a specific reason (e.g. "has View + ViewModel
  but no test")
- No trace found → `⏳ PENDING` as normal

Add a **Context** column to each feature row pointing at the matching
`context/features/[feature-slug].md` (same as `/init-prd` v24.10) — not at
`PROJECT_CONTEXT.md`.

Add a new **"Legacy Debt Cleanup"** phase (doesn't block `/go` continuing
other phases) listing each forbidden-pattern violation found in STEP 0 as
its own task — so old technical debt gets tracked instead of forgotten:

```markdown
## PHASE LEGACY — Legacy Debt Cleanup (optional, does not block /go)
| Task ID | Description | Status | Context |
|---|---|---|---|
| L.1 | Replace foregroundColor() → foregroundStyle() (3 files) | ⏳ PENDING | context/design-system.md |
| L.2 | Replace NavigationView → NavigationStack (2 files) | ⏳ PENDING | - |
```

## STEP 4 — Build a clean CHECKPOINT.md

```markdown
# CHECKPOINT — Session State
> LAST_UPDATED: [timestamp]

## CURRENT_POSITION
PHASE: [first phase with NEEDS_VERIFICATION or PENDING]
TASK_ID: onboarding-complete
TASK_NAME: onboard-existing-finished
STATUS: DONE

## ACTIVE_CONTEXT_SLICES
none

## INTERRUPTED_FILE
none

## NEXT_ACTION
Human reviews the 🔍 NEEDS_VERIFICATION tasks in PROGRESS.md before running
/go. Recommended: also run /review on those features for a detailed
P0/P1/P2 report before deciding DONE vs. PENDING for real.
```

## STEP 5 — Save baseline audit + suggest next step

```bash
mkdir -p .claude/agent-memory
# Save STEP 0's raw output here for future reference:
# .claude/agent-memory/onboarding-baseline-audit.md
```

Print a summary for the user:
```
✅ Onboarding complete.
   [X] features confirmed DONE · [Y] features need your confirmation (NEEDS_VERIFICATION)
   [Z] legacy debt tasks recorded (not blocking progress)
→ Suggested next step: run /review on the NEEDS_VERIFICATION features,
  then /go to continue whatever's left.
```

---

## When NOT to use this command

- The project is completely empty or has only a few scaffold files → use
  `/init-prd`.
- A valid, accurate `PROGRESS.md` already exists (the project has been
  managed by this framework from the start, just paused mid-way) → you
  don't need `/onboard-existing`, just type "go" to continue normally.
