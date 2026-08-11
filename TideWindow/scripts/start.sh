#!/bin/bash
# =============================================================================
# start.sh — iOS Claude Code Framework v26.7
# The ONLY command the user needs to run every day.
#
# Does everything:
#   1. Check prerequisites
#   2. Start background session-watchdog
#   3. Open Claude Code → CLAUDE.md automatically triggers startup protocol
#
# Usage:
#   bash scripts/start.sh          # normal start
#   bash scripts/start.sh --status # view current state without opening Claude
#   bash scripts/start.sh --log    # view recent log
# =============================================================================

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"

G='\033[0;32m'; Y='\033[1;33m'; B='\033[0;34m'; R='\033[0;31m'
BOLD='\033[1m'; NC='\033[0m'

cd "$PROJECT_ROOT"

# ── --status: view state only ─────────────────────────────────────────────────
if [ "${1:-}" = "--status" ]; then
  echo -e "${B}${BOLD}═══════════════════════════════════════${NC}"
  echo -e "${B}  iOS Claude Framework v24.8-OPTIMAL — Status${NC}"
  echo -e "${B}${BOLD}═══════════════════════════════════════${NC}"

  if [ -f "PROGRESS.md" ]; then
    echo -e "${G}✅ PROGRESS.md exists${NC}"
    DONE=$(grep -c "✅ DONE" PROGRESS.md 2>/dev/null || echo 0)
    PENDING=$(grep -c "⏳ PENDING\|🔄 IN_PROGRESS" PROGRESS.md 2>/dev/null || echo 0)
    echo "   Done: $DONE tasks | Pending: $PENDING tasks"
  else
    echo -e "${Y}⚠️  PROGRESS.md not found — need /init-prd${NC}"
  fi

  if [ -f "CHECKPOINT.md" ]; then
    echo -e "${G}✅ CHECKPOINT.md exists${NC}"
    PHASE=$(grep "^PHASE:" CHECKPOINT.md | awk '{print $2}' || echo "?")
    TASK=$(grep "^TASK_ID:" CHECKPOINT.md | awk '{print $2}' || echo "?")
    INT=$(awk '/^## INTERRUPTED_FILE/{found=1;next} found && NF>0 && !/^#/{print;exit}' \
      CHECKPOINT.md 2>/dev/null | head -1)
    echo "   Phase: $PHASE | Task: $TASK"
    [ -n "$INT" ] && [ "$INT" != "none" ] && \
      echo -e "   ${Y}⚠️  Interrupted file: $INT${NC}"
  fi

  WD_PID="${PROJECT_ROOT}/.claude/watchdog.pid"
  if [ -f "$WD_PID" ] && kill -0 "$(cat "$WD_PID")" 2>/dev/null; then
    echo -e "${G}✅ Watchdog running (PID: $(cat "$WD_PID"))${NC}"
  else
    echo -e "${Y}⚠️  Watchdog not running${NC}"
  fi

  echo ""
  echo "Last 5 commits:"
  git log --oneline -5 2>/dev/null || echo "(no commits)"
  exit 0
fi

# ── --log: view session log ────────────────────────────────────────────────────
if [ "${1:-}" = "--log" ]; then
  tail -50 .claude/session.log 2>/dev/null || echo "No log yet"
  exit 0
fi

# ── Normal start ──────────────────────────────────────────────────────────────
echo -e "${G}${BOLD}"
echo "╔══════════════════════════════════════════════╗"
echo "║  🍎 iOS Claude Framework v24.8-OPTIMAL                  ║"
echo "║  Project: $(basename "$PROJECT_ROOT")         "
echo "╚══════════════════════════════════════════════╝"
echo -e "${NC}"

# Check git repo
if ! git rev-parse --git-dir > /dev/null 2>&1; then
  echo -e "${R}❌ Not a git repository!${NC}"
  echo "Run: git init && git add . && git commit -m 'Initial'"
  exit 1
fi

# Check claude CLI
if ! command -v claude &>/dev/null; then
  echo -e "${R}❌ Claude Code CLI not found!${NC}"
  echo "Install: npm install -g @anthropic-ai/claude-code"
  exit 1
fi

# Run ensure-session first (starts watchdog, checks state)
echo -e "${B}🔍 Checking session state...${NC}"
bash "$SCRIPT_DIR/ensure-session.sh" 2>/dev/null || true
echo ""

# Determine state for display message
if [ ! -f "PROGRESS.md" ]; then
  echo -e "${Y}📋 Project not yet initialized.${NC}"
  echo -e "   Claude Code will guide you to run /init-prd"
else
  PENDING=$(grep -c "⏳ PENDING\|🔄 IN_PROGRESS" PROGRESS.md 2>/dev/null || echo 0)
  INT_FILE=$(awk '/^## INTERRUPTED_FILE/{found=1;next} found && NF>0 && !/^#/{print;exit}' \
    CHECKPOINT.md 2>/dev/null | head -1 || echo "none")

  if [ "$INT_FILE" != "none" ] && [ -n "$INT_FILE" ]; then
    echo -e "${Y}⚡ Session resumed — interrupted file: $INT_FILE${NC}"
    echo -e "   Claude Code will automatically continue..."
  else
    echo -e "${G}▶ Continuing build — $PENDING tasks remaining${NC}"
    echo -e "   Claude Code will automatically resume from where it stopped..."
  fi
fi

echo ""
echo -e "${G}${BOLD}Opening Claude Code...${NC}"
echo -e "${B}(CLAUDE.md will auto-trigger startup protocol — no need to type anything)${NC}"
echo ""

# Open Claude Code — CLAUDE.md will trigger automatically
claude
