# Upgrade to v25.0 — what changed and how to verify it

## TL;DR

Two halves. **Part A** repairs four mechanisms that were shipped but never ran.
**Part B** adds the one capability the framework never had: a design decision
layer between the PRD's token dump and Swift code.

Part A matters more than it sounds. Three quality gates and two hooks were
reporting success without executing. You have been getting less enforcement
than the framework claimed, on every project.

---

## Verify Part A on your own machine

Run these against **v24.14** first to confirm the bugs are real, then against
v25.0 to confirm the fixes.

```bash
# A1/A2 — gates scanned a directory TASK_3.2 never creates
grep -n "Sources/" .claude/rules/quality-gates.md
ls Sources/ 2>&1            # in any project this framework built → No such file

# A3 — ci-checks.sh aborts on a CLEAN codebase
mkdir -p /tmp/clean/App && printf 'import SwiftUI\nstruct V: View { var body: some View { Text("hi") } }\n' > /tmp/clean/App/V.swift
cd /tmp/clean && APP_DIR=. bash /path/to/v24.14/scripts/ci-checks.sh; echo "exit=$?"
# v24.14 → stops right after "Swift Code Quality", exit 1, no message
# v25.0  → all 7 sections run

# A4 — the hooks never fired
grep -rn "CLAUDE_TOOL_FILE" .              # set by nothing; only in settings.json + comments
bash .claude/hooks/lib-hook-input.sh --selftest   # v25.0 only → resolves the path

# A5 — every "PRD Section N" integer is wrong
bash scripts/prd-contract-check.sh docs/YOUR_PRD.md
```

---

## Adopting Part B

Existing projects are unaffected until you opt in. New builds get:

```
/init-prd  →  /design-direction  →  /go
             ^^^^^^^^^^^^^^^^^^
             new Phase 2.5, blocking (FW-GATE-15)
```

For a project already past Phase 3:

```bash
/design-direction --retrofit
```

Derives the direction from the UI you already shipped, then lists where the
existing code contradicts it. Expect that list to be long on the first run —
that's the finding, not a failure.

To opt out on a throwaway spike: `/go --no-direction` records
`DIRECTION: WAIVED` in CHECKPOINT.md, so the choice is on the record.

---

## What I did NOT change, deliberately

- **The PRD template.** It still self-identifies as v6.0, v6.1 and v6.2
  simultaneously, claims 28 sections while having 27, and declares PRD-G-14
  without defining it anywhere. `prd-contract-check.sh` now *reports* all of
  this; repairing the template is a separate decision that's yours to make.
  Note that its Section 0.1 remapping table becomes redundant once the
  contract checker is in use — you may want to delete it rather than maintain
  two compensating mechanisms.
- **The `plugins/` tree.** 36 of its skills duplicate `.claude/skills/`
  one-to-one. That's a real maintenance hazard — an edit to one copy silently
  diverges from the other — but consolidating it is a restructure, not a fix,
  and it deserves its own decision.
- **The 16 `set -e` + `pipefail` assignments elsewhere.** I fixed them in
  `ci-checks.sh` where the abort was demonstrable. Other scripts share the
  pattern; they're worth a sweep when you next touch them.
- **`CLAUDE.md` length.** It went 214 → 241 lines. v24.14 trimmed it
  specifically because bloat causes Claude to miss its own instructions. My
  additions were the minimum wiring; if it keeps growing, the gate-namespace
  block is the first candidate to move into `quality-gates.md` only.

---

## Things to check that I couldn't

- **`lib-hook-input.sh` against a live session.** I diagnosed
  `$CLAUDE_TOOL_FILE` from the repo (nothing sets it), not from a running
  Claude Code instance. The resolver handles stdin JSON, `$1`, and both legacy
  env vars, so it should work either way — but run the self-test in a real
  session to confirm which channel actually delivers.
- **`ui-visual-capture.sh` on a real simulator.** No macOS host here. The
  non-macOS `DEFERRED` path is verified; the `xcrun simctl` capture path is
  written from the documented interface and untested.
- **Whether FW-GATE-15 is too strict for your workflow.** It blocks Phase 3.
  If that's wrong for how you work, the honest alternative is to make it a
  loud warning rather than to skip authoring the document — the document is
  the point; the blocking is just what makes it happen.
