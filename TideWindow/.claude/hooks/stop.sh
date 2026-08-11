#!/bin/bash
# Stop Hook — runs when Claude is about to stop responding
# Use to ensure clean state before handoff to human
#
# NOTE ON THE NAME: this hook is registered on the Stop event, which Claude
# Code does allow to be genuinely blocking (exit non-zero holds the turn
# open, up to 8 consecutive blocks before Claude Code overrides it). This
# implementation always exits 0 — it reports, it doesn't gate. Left this way
# deliberately: everything it currently checks (interrupted checkpoint,
# uncommitted memory, session reflection below) is informational, not a
# hard correctness requirement worth risking a false-positive block over.

MEMORY_DIR=".claude/agent-memory"
CHECKPOINT_FILE="CHECKPOINT.md"

echo "🛑 [Stop] Claude stopping — ensuring clean handoff state..."

# Verify CHECKPOINT.md exists and is not in INTERRUPTED state
if [ -f "$CHECKPOINT_FILE" ]; then
  if grep -q "INTERRUPTED_FILE.*\.swift" "$CHECKPOINT_FILE" 2>/dev/null; then
    echo "⚠️  [Stop] WARNING: Checkpoint shows interrupted file — Claude was writing when stopped"
    echo "   Human should run: claude → will auto-resume from checkpoint"
  fi
fi

# Flush agent-memory if any pending writes
if [ -d "$MEMORY_DIR" ] && ! git diff --quiet "${MEMORY_DIR}/" 2>/dev/null; then
  git add "${MEMORY_DIR}/" 2>/dev/null
  git commit -m "[memory][stop] final state on Claude stop $(date '+%Y-%m-%d %H:%M')" \
    --no-verify 2>/dev/null || true
fi

# ---------------------------------------------------------------------------
# Session reflection (v24.14, new)
# ---------------------------------------------------------------------------
# Per Anthropic's own guidance on hooks in large codebases: their most
# valuable use isn't enforcement, it's a Stop hook reflecting on what
# happened in the session and surfacing candidate CLAUDE.md/context updates
# while the reasoning is still fresh — rather than that knowledge quietly
# staying in a closed conversation. This hook does NOT auto-edit anything;
# a bash script can't make the judgment call a proposed edit needs. It only
# surfaces signals a human (or the next Claude session) should look at.
# ---------------------------------------------------------------------------

# Signal 1: PRD changed this session but its slice(s) weren't regenerated —
# reuse the same ledger session-start.sh already checks, so this isn't a
# second parallel mechanism, just a second point where it's surfaced.
if [ -f "scripts/lib/prd-slice-diff.sh" ]; then
  source scripts/lib/prd-slice-diff.sh
  report_pending || true
fi

# Signal 2: known-issues.md grew this session — a recurring bug worth a
# CLAUDE.md/rule callout is more likely to be here than anywhere else, and
# this is the one moment in the whole framework where "this session, not
# ever" is checked, instead of the file's full history.
if [ -f "${MEMORY_DIR}/known-issues.md" ] && command -v git >/dev/null 2>&1; then
  NEW_ISSUES=$(git diff --unified=0 -- "${MEMORY_DIR}/known-issues.md" 2>/dev/null | grep -c "^+### \[" || echo 0)
  if [ "${NEW_ISSUES:-0}" -gt 0 ]; then
    echo "📝 [Stop] ${NEW_ISSUES} new entr$([ "$NEW_ISSUES" = 1 ] && echo y || echo ies) added to known-issues.md this session."
    echo "   If any of these are a pattern (not a one-off), consider whether it"
    echo "   belongs in a rule/skill Gotchas section too — known-issues.md alone"
    echo "   only helps a session that reads it; a rule/skill applies every time."
  fi
fi

exit 0
