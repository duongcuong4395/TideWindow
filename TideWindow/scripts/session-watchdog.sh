#!/bin/bash
# session-watchdog.sh — iOS Claude Code Framework v26.7
# Runs in the background, auto-commits + updates timestamps every 5 minutes.
# Started automatically by ensure-session.sh and start.sh.
#
# Manual usage:
#   bash scripts/session-watchdog.sh           # foreground (Ctrl+C to stop)
#   bash scripts/session-watchdog.sh --stop    # stop running instance
#   bash scripts/session-watchdog.sh --status  # check status
#   bash scripts/session-watchdog.sh --now     # run once immediately

set -uo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
LOG="$ROOT/.claude/watchdog.log"
PID_FILE="$ROOT/.claude/watchdog.pid"
INTERVAL="${WATCHDOG_INTERVAL:-300}"

mkdir -p "$(dirname "$LOG")"

case "${1:-}" in
  --stop)
    [ -f "$PID_FILE" ] && kill "$(cat "$PID_FILE")" 2>/dev/null && \
      rm -f "$PID_FILE" && echo "✅ Watchdog stopped" || echo "Not running"
    exit 0 ;;
  --status)
    if [ -f "$PID_FILE" ] && kill -0 "$(cat "$PID_FILE")" 2>/dev/null; then
      echo "✅ Running (PID: $(cat "$PID_FILE"))"
    else
      echo "Not running"; rm -f "$PID_FILE"
    fi
    exit 0 ;;
  --now) ONE_SHOT=1 ;;
  "") ONE_SHOT=0 ;;
esac

cd "$ROOT"
git rev-parse --git-dir > /dev/null 2>&1 || exit 1

echo $$ > "$PID_FILE"
trap 'rm -f "$PID_FILE"' EXIT INT TERM

checkpoint() {
  local TS; TS=$(date '+%Y-%m-%d %H:%M:%S')

  git diff --quiet && git diff --cached --quiet \
    && [ -z "$(git ls-files --others --exclude-standard)" ] && return 0

  local CHANGED; CHANGED=$(git status --porcelain | head -5 | awk '{print $2}' | tr '\n' ' ')

  # Update timestamps
  for F in CHECKPOINT.md PROGRESS.md; do
    [ -f "$ROOT/$F" ] || continue
    if [[ "$OSTYPE" == "darwin"* ]]; then
      sed -i '' "s/^> LAST_UPDATED:.*/> LAST_UPDATED: $TS/" "$ROOT/$F" 2>/dev/null || true
      sed -i '' "s/^> Last Updated:.*/> Last Updated: $TS/" "$ROOT/$F" 2>/dev/null || true
    else
      sed -i "s/^> LAST_UPDATED:.*/> LAST_UPDATED: $TS/" "$ROOT/$F" 2>/dev/null || true
      sed -i "s/^> Last Updated:.*/> Last Updated: $TS/" "$ROOT/$F" 2>/dev/null || true
    fi
  done

  git add -A
  local MSG; MSG="[watchdog] $(date '+%H:%M') | ${CHANGED:0:60}"
  git commit -m "$MSG" --no-verify -q 2>/dev/null && \
    echo "[$TS] ✅ $(git rev-parse --short HEAD) | $CHANGED" >> "$LOG" || true
}

[ "${ONE_SHOT:-0}" = "1" ] && checkpoint && exit 0

echo "[$(date '+%H:%M:%S')] Watchdog started (${INTERVAL}s interval)" >> "$LOG"

while true; do
  sleep "$INTERVAL"
  checkpoint
done
