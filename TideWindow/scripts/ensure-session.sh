#!/bin/bash
# =============================================================================
# ensure-session.sh — Fixed v4.1
# Called automatically by CLAUDE.md when Claude Code starts.
# FIX: Also creates minimal PROGRESS.md when missing
#      (v4 original only created CHECKPOINT.md)
# =============================================================================

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
LOG_FILE="$PROJECT_ROOT/.claude/session.log"
WD_PID_FILE="$PROJECT_ROOT/.claude/watchdog.pid"
TS=$(date '+%Y-%m-%d %H:%M:%S')

cd "$PROJECT_ROOT"

_log() { echo "[$TS] $1" >> "$LOG_FILE"; }
mkdir -p "$(dirname "$LOG_FILE")"

# ── Watchdog ─────────────────────────────────────────────────────────────────
start_watchdog_if_needed() {
  if [ -f "$WD_PID_FILE" ] && kill -0 "$(cat "$WD_PID_FILE")" 2>/dev/null; then
    _log "Watchdog already running (PID: $(cat "$WD_PID_FILE"))"
  else
    if [ -f "$PROJECT_ROOT/scripts/session-watchdog.sh" ]; then
      nohup bash "$PROJECT_ROOT/scripts/session-watchdog.sh" \
        >> "$PROJECT_ROOT/.claude/watchdog.log" 2>&1 &
      echo $! > "$WD_PID_FILE"
      _log "Watchdog started (PID: $!)"
    fi
  fi
}
start_watchdog_if_needed

# ── Check git repo ─────────────────────────────────────────────────────────────
if ! git rev-parse --git-dir > /dev/null 2>&1; then
  echo "STATE: FRESH_START"
  echo "REASON: Not a git repository. Run: git init && git add . && git commit -m 'Initial'"
  exit 0
fi

# ── Get app name ─────────────────────────────────────────────────────────────
APP_NAME="[AppName]"
SCHEME="[AppName]"
if [ -f "$PROJECT_ROOT/PROJECT_CONTEXT.md" ]; then
  APP_NAME=$(grep -m1 "^\*\*App Name\*\*:" "$PROJECT_ROOT/PROJECT_CONTEXT.md" \
    | sed 's/\*\*App Name\*\*: //' | tr -d '[:space:]' || echo "[AppName]")
  [ -z "$APP_NAME" ] && APP_NAME="[AppName]"
  SCHEME="$APP_NAME"
fi

# ── FIX: FRESH START if PROGRESS.md missing ─
if [ ! -f "$PROJECT_ROOT/PROGRESS.md" ]; then
  _log "PROGRESS.md not found → FRESH_START"

  # v26.1 (F-01): call THE canonical generator instead of carrying a second,
  # shorter, hand-rolled skeleton. This script's own copy omitted Phase 2.5,
  # 3.5, 6.0, 6.4-6.8 and 11 entirely — and /go schedules from PROGRESS.md, so
  # every task it omitted was a task that could never run. One writer now:
  # scripts/gen-progress.sh, driven by docs/BUILD_WORKFLOW.md's slice index.
  if ! bash "$SCRIPT_DIR/gen-progress.sh" \
        --app-name "$APP_NAME" --root "$PROJECT_ROOT" --force >/dev/null 2>&1; then
    _log "gen-progress.sh failed — cannot create PROGRESS.md"
    echo "STATE: ERROR"
    echo "REASON: scripts/gen-progress.sh could not generate PROGRESS.md."
    echo "        PROGRESS.md is the scheduler's only input — refusing to write a"
    echo "        partial skeleton that would silently drop phases."
    echo "NEXT: bash scripts/gen-progress.sh --stdout   # to see the failure"
    exit 1
  fi

  git add PROGRESS.md && git commit -m "[ensure-session] Created PROGRESS.md via gen-progress.sh" \
    --no-verify -q 2>/dev/null || true
  _log "Created PROGRESS.md via gen-progress.sh"

  echo "STATE: FRESH_START"
  echo "APP_NAME: $APP_NAME"
  echo "REASON: PROGRESS.md was missing. Generated the full schedule from the workflow slice index. Run /init-prd to populate Phase 4 from the PRD."
  exit 0
fi

# ── Create minimal CHECKPOINT.md if missing ─────────────────────────────────
if [ ! -f "$PROJECT_ROOT/CHECKPOINT.md" ]; then
  _log "CHECKPOINT.md missing → creating minimal"

  PHASE=$(grep "🔄 IN_PROGRESS\|⏳ PENDING" "$PROJECT_ROOT/PROGRESS.md" \
    | grep "^| [0-9]" | head -1 | awk -F'|' '{print $2}' | tr -d ' ' || echo "3")
  [ -z "$PHASE" ] && PHASE="3"

  cat > "$PROJECT_ROOT/CHECKPOINT.md" << EOF
# CHECKPOINT — Session State
> LAST_UPDATED: $TS

## CURRENT_POSITION
PHASE: $PHASE
TASK_ID: unknown
TASK_NAME: unknown
STATUS: IN_PROGRESS

## INTERRUPTED_FILE
none

## COMPLETED_THIS_SESSION

## NEXT_ACTION
ensure-session.sh created this minimal checkpoint. Run /go to determine exact position.

## RESUME_COMMAND
/go
EOF
  git add CHECKPOINT.md && git commit -m "[checkpoint] Created minimal checkpoint" \
    --no-verify -q 2>/dev/null || true
  _log "Created minimal CHECKPOINT.md"
fi

# ── Update LAST_UPDATED ────────────────────────────────────────────────────
if [[ "$OSTYPE" == "darwin"* ]]; then
  sed -i '' "s/^> LAST_UPDATED:.*/> LAST_UPDATED: $TS/" \
    "$PROJECT_ROOT/CHECKPOINT.md" 2>/dev/null || true
else
  sed -i "s/^> LAST_UPDATED:.*/> LAST_UPDATED: $TS/" \
    "$PROJECT_ROOT/CHECKPOINT.md" 2>/dev/null || true
fi

# ── Read CHECKPOINT state ─────────────────────────────────────────────────────
INTERRUPTED_FILE_VALUE=$(awk '
  /^## INTERRUPTED_FILE/{found=1; next}
  found && /^## /{exit}
  found && /^[a-zA-Z\/]/{print; exit}
  found && NF > 0 && !/^#/{print; exit}
' "$PROJECT_ROOT/CHECKPOINT.md" 2>/dev/null | head -1 | tr -d ' ')

[ -z "$INTERRUPTED_FILE_VALUE" ] && INTERRUPTED_FILE_VALUE="none"

CURRENT_PHASE=$(grep "^PHASE:" "$PROJECT_ROOT/CHECKPOINT.md" \
  | head -1 | awk '{print $2}' || echo "3")
TASK_ID=$(grep "^TASK_ID:" "$PROJECT_ROOT/CHECKPOINT.md" \
  | head -1 | awk '{print $2}' || echo "unknown")
TASK_NAME=$(grep "^TASK_NAME:" "$PROJECT_ROOT/CHECKPOINT.md" \
  | head -1 | sed 's/^TASK_NAME: //' || echo "unknown")

# ── Determine STATE ────────────────────────────────────────────────────────────
if [ "$INTERRUPTED_FILE_VALUE" != "none" ] && [ -n "$INTERRUPTED_FILE_VALUE" ]; then
  STATE="RESUME"
  _log "State=RESUME | interrupted: $INTERRUPTED_FILE_VALUE"
else
  STATE="CONTINUE"
  _log "State=CONTINUE | phase=$CURRENT_PHASE task=$TASK_ID"
fi

# ── Check pending tasks ────────────────────────────────────────────────────────
PENDING_COUNT=$(grep -c "⏳ PENDING\|🔄 IN_PROGRESS" "$PROJECT_ROOT/PROGRESS.md" 2>/dev/null || echo "0")
if [ "$PENDING_COUNT" = "0" ]; then
  STATE="ALL_DONE"
  _log "State=ALL_DONE"
fi

# ── Commit CHECKPOINT update ──────────────────────────────────────────────────
git add CHECKPOINT.md 2>/dev/null
git commit -m "[session] Auto-checkpoint on startup $TS" \
  --no-verify -q 2>/dev/null || true

# ── FW-GATE-15 precheck (v25.0) ────────────────────────────────────────────────
# A project past /init-prd but with no design direction is the state that
# produces gate-compliant, characterless output. Surface it as a first-class
# STATE so the auto-driver stops instead of proceeding into Phase 3.
if [ -f "PROGRESS.md" ] && [ ! -f ".claude/context/design-direction.md" ]; then
  case "$STATE" in
    FRESH_START) : ;;                       # /init-prd hasn't run meaningfully yet
    *) STATE="NEEDS_DIRECTION" ;;
  esac
fi

# ── Output STATE_REPORT ────────────────────────────────────────────────────────
echo "═══════════════════════════════════════════"
echo "STATE_REPORT — iOS Claude Framework v25.0"
echo "═══════════════════════════════════════════"
echo "STATE: $STATE"
if [ "$STATE" = "NEEDS_DIRECTION" ]; then
  echo "GATE: FW-GATE-15 BLOCKING — no .claude/context/design-direction.md"
  echo "NEXT: /design-direction   (Phase 2.5 — authors the visual thesis)"
fi
echo "APP_NAME: $APP_NAME"
echo "SCHEME: $SCHEME"
echo "PHASE: $CURRENT_PHASE"
echo "TASK_ID: $TASK_ID"
echo "TASK_NAME: $TASK_NAME"
echo "INTERRUPTED_FILE: $INTERRUPTED_FILE_VALUE"
echo "PENDING_TASKS: $PENDING_COUNT"
echo "TIMESTAMP: $TS"
echo "═══════════════════════════════════════════"
echo "WATCHDOG: running (PID: $(cat "$WD_PID_FILE" 2>/dev/null || echo 'unknown'))"
echo "LOG: .claude/session.log"
echo "═══════════════════════════════════════════"
