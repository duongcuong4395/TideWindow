#!/bin/bash
# SessionStart Hook — runs once when Claude Code session starts
# Loads persistent memory + prints project context

MEMORY_DIR=".claude/agent-memory"

echo ""
echo "╔══════════════════════════════════════════════════════╗"
echo "║  iOS Claude Code Framework v26.7          ║"
echo "╚══════════════════════════════════════════════════════╝"

# ---------------------------------------------------------------------------
# Swift LSP tip (v24.14, informational only — cannot reliably detect from a
# project-level shell hook whether the Claude Code *plugin* is active, only
# whether the underlying binary exists, so this stays a one-line suggestion,
# never a warning or a blocker)
# ---------------------------------------------------------------------------
if command -v sourcekit-lsp >/dev/null 2>&1; then
  echo "💡 sourcekit-lsp found on PATH — if the swift-lsp plugin isn't installed yet,"
  echo "   \`/plugin install swift-lsp@claude-plugins-official\` gives Claude real"
  echo "   jump-to-definition/find-references instead of grep for Swift navigation."
fi

# ---------------------------------------------------------------------------
# Config review reminder (v24.14, new)
# ---------------------------------------------------------------------------
# Nudge, not nag: prints at most once per session, only if it's actually been
# a while (90 days) since scripts/config-staleness-check.sh last ran, or if
# it's never been run. Never blocks, never repeats mid-session.
# ---------------------------------------------------------------------------
STALENESS_MARKER=".claude/agent-memory/.last-staleness-check"
if [ -f "scripts/config-staleness-check.sh" ]; then
  if [ ! -f "$STALENESS_MARKER" ]; then
    echo "💡 Config review (model pins, CLAUDE.md size, skill usage) has never run"
    echo "   — \`bash scripts/config-staleness-check.sh\` takes a few seconds."
  else
    LAST_CHECK=$(tail -1 "$STALENESS_MARKER" 2>/dev/null)
    LAST_EPOCH=$(date -u -d "$LAST_CHECK" +%s 2>/dev/null || date -u -j -f "%Y-%m-%dT%H:%M:%SZ" "$LAST_CHECK" +%s 2>/dev/null || echo "")
    NOW_EPOCH=$(date -u +%s)
    if [ -n "$LAST_EPOCH" ]; then
      AGE_DAYS=$(( (NOW_EPOCH - LAST_EPOCH) / 86400 ))
      if [ "$AGE_DAYS" -gt 90 ]; then
        echo "💡 Config review last ran ${AGE_DAYS} days ago — worth a re-run:"
        echo "   \`bash scripts/config-staleness-check.sh\`"
      fi
    fi
  fi
fi

# Load project state
if [[ -f "PROGRESS.md" ]]; then
  PHASE=$(grep "CURRENT_PHASE" PROGRESS.md | head -1 | awk -F': ' '{print $2}' | tr -d '[:space:]')
  echo "📍 Project phase: ${PHASE:-unknown}"
fi

# Load agent memory summary
if [[ -f "${MEMORY_DIR}/known-issues.md" ]]; then
  OPEN=$(grep -c "^### \[" "${MEMORY_DIR}/known-issues.md" 2>/dev/null || echo "0")
  echo "🐛 Known open issues: $OPEN"
fi

if [[ -f "${MEMORY_DIR}/team-preferences.md" ]]; then
  ARCH=$(grep "preferred_architecture" "${MEMORY_DIR}/team-preferences.md" | awk -F': ' '{print $2}')
  echo "🏗️  Architecture: ${ARCH:-MVVM}"
fi

# Check for uncommitted work
UNCOMMITTED=$(git status --porcelain 2>/dev/null | wc -l | tr -d ' ')
[[ "$UNCOMMITTED" -gt "0" ]] && echo "⚠️  Uncommitted files: $UNCOMMITTED"

# ---------------------------------------------------------------------------
# Context Slice check (v24.12, new)
# ---------------------------------------------------------------------------
# PostToolUse (file-changed.sh) only fires for edits Claude itself makes
# during a session — it cannot see a PRD edited by a human in Xcode/VS Code
# while Claude Code wasn't running. SessionStart is the one hook guaranteed
# to run at the start of every session regardless of what happened while it
# was closed, so it's the right place to run the same section-diff once
# against whatever changed out-of-band, and to surface anything still
# unresolved from a prior session.
# ---------------------------------------------------------------------------
if [ -f "scripts/lib/prd-slice-diff.sh" ] && [ -d ".claude/context" ]; then
  source scripts/lib/prd-slice-diff.sh
  # Best-effort PRD auto-detect: prefer a name containing "prd", else skip.
  PRD_CANDIDATE=$(find . -maxdepth 2 -iname "*prd*.md" -not -path "*/.claude/*" 2>/dev/null | head -1)
  if [ -n "$PRD_CANDIDATE" ]; then
    prd_diff_and_ledger "$PRD_CANDIDATE"
  fi
  report_pending || true
fi

echo ""
echo "📂 Memory: ${MEMORY_DIR}/ — use @memory-manager or /memory"
echo "💡 /go to continue building · /review to audit · /ci to run full checks"
echo ""

exit 0
