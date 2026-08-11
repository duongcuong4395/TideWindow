#!/bin/bash
# =============================================================================
# safe-launch.sh — Emergency checkpoint wrapper for `ollama launch claude`
# Added 2026-07-05, following a user report of losing mid-edit state when
# switching Ollama Cloud accounts after hitting a 429 "session usage limit"
# error mid-/go.
#
# WHAT THIS DOES AND DOES NOT REPLACE:
#   - `scripts/session-watchdog.sh` already auto-commits every 5 minutes
#     (started by ensure-session.sh) — that is your baseline safety net and
#     already bounds data loss to ~5 minutes in the worst case.
#   - This script is a FASTER, ERROR-TRIGGERED layer on top of it: instead of
#     waiting up to 5 minutes, it reacts the instant a rate-limit/quota error
#     appears in the output, and it records WHY the session stopped and what
#     was happening — not just a generic timed commit.
#   - It does NOT fix account-cycling, ToS risk, or model-quality concerns —
#     see ANALYSIS.md "Synthesis Audit" section for that discussion. Treat
#     this purely as a state-loss safety net.
#
# HOW IT WORKS (see the diagram from the framework's design conversation):
#   1. Runs your command (default: `ollama launch claude`) inside a
#      pseudo-terminal via `script`, so the interactive model-picker UI still
#      works, while ALSO teeing all output to a log file.
#   2. A background watcher tails that log file in real time, grepping for
#      rate-limit/quota/error patterns.
#   3. The instant a match appears, it force-commits the ENTIRE working tree
#      (git add -A, matching session-watchdog.sh's own strategy) and writes
#      .claude/agent-memory/INTERRUPTED_AT.md with the last log lines and a
#      clear "review this before resuming" note.
#   4. On your NEXT session, session-start.sh reads that marker and surfaces
#      it automatically — you don't have to remember what you were doing.
#
# USAGE (recommended — skips the interactive model-picker entirely):
#   bash scripts/safe-launch.sh --model minimax-m3:cloud --yes
#   bash scripts/safe-launch.sh --model kimi-k2.7-code:cloud --yes
#
# USAGE (interactive model-picker, arrow-key menu):
#   bash scripts/safe-launch.sh
#   ⚠️ Honesty note: output-monitoring and checkpointing (the actual point of
#   this script) were tested end-to-end and work reliably. Keyboard passthrough
#   for the interactive arrow-key picker specifically could NOT be verified in
#   the sandboxed environment this script was written in (no real TTY
#   available there) — `script` needs a genuine controlling terminal to relay
#   keypresses, which your real Terminal.app provides but a test harness
#   doesn't. If the picker menu doesn't render/respond correctly the first
#   time you run this, use the --model --yes form above instead, which never
#   needs interactive input at all and sidesteps the question entirely.
#
# To wrap a different command entirely (e.g. plain `claude` with a real
# Anthropic API key instead of Ollama), edit DEFAULT_CMD below.
# =============================================================================

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
MEMORY_DIR="$PROJECT_ROOT/.claude/agent-memory"
LOG_DIR="$PROJECT_ROOT/.claude/launch-logs"
MARKER_FILE="$MEMORY_DIR/INTERRUPTED_AT.md"
TS_FILE="$(date '+%Y%m%d-%H%M%S')"
LOG_FILE="$LOG_DIR/launch-${TS_FILE}.log"
CHECKPOINT_FLAG="$LOG_DIR/.checkpoint-fired-${TS_FILE}"

# Patterns that mean "this session is about to be cut short from outside".
# Extend this if your provider uses different wording.
ERROR_PATTERN='HTTP[ /]?42[0-9]|\b429\b|rate.?limit|usage limit|Request rejected|quota exceeded|session usage limit|too many requests'

DEFAULT_CMD=(ollama launch claude)

cd "$PROJECT_ROOT"
mkdir -p "$LOG_DIR" "$MEMORY_DIR"

# ── Preconditions ────────────────────────────────────────────────────────────
if ! git rev-parse --git-dir > /dev/null 2>&1; then
  echo "⚠️  [safe-launch] Not a git repository — checkpoints need git to mean anything."
  echo "   Run 'git init' first, or this script provides no more safety than running"
  echo "   the command directly."
  read -r -p "   Continue anyway without git checkpointing? [y/N] " REPLY
  [[ "$REPLY" =~ ^[Yy]$ ]] || exit 1
fi

command -v script > /dev/null 2>&1 || {
  echo "⚠️  [safe-launch] 'script' command not found — cannot preserve the interactive"
  echo "   terminal UI while logging output. Falling back to plain tee (the"
  echo "   model-picker arrow-key menu may not render correctly)."
}

# ── Emergency checkpoint ─────────────────────────────────────────────────────
force_checkpoint() {
  local reason="$1"

  {
    echo "# ⚠️ Interrupted session — $(date '+%Y-%m-%d %H:%M:%S')"
    echo ""
    echo "**Reason:** ${reason}"
    echo ""
    echo "This session was cut short by an external error (not a clean /exit or"
    echo "context compaction), so agent-memory may not reflect the true state of"
    echo "in-progress file edits. Before continuing:"
    echo "- Check \`git diff HEAD~1\` for the last commit — it was force-created by"
    echo "  \`safe-launch.sh\` the instant the error was detected, so it may include"
    echo "  a half-finished edit."
    echo "- Re-read the file(s) shown in the log tail below before trusting them."
    echo ""
    echo "**Last output before the error (ANSI codes stripped):**"
    echo '```'
    tail -n 20 "$LOG_FILE" 2>/dev/null | sed 's/\x1b\[[0-9;]*[a-zA-Z]//g'
    echo '```'
  } > "$MARKER_FILE"

  git add -A 2>/dev/null
  if git commit -m "[memory][safe-launch] emergency checkpoint — ${reason} $(date '+%Y-%m-%d %H:%M')" --no-verify -q 2>/dev/null; then
    echo ""
    echo "🛟 [safe-launch] Emergency checkpoint committed ($(git rev-parse --short HEAD))."
    echo "   Safe to wait for the quota reset OR switch account/model now."
    echo "   Next session will show you exactly where this left off."
    echo ""
  else
    echo ""
    echo "ℹ️  [safe-launch] Nothing new to commit (session-watchdog may have just run)."
    echo "   Marker written to: ${MARKER_FILE#$PROJECT_ROOT/}"
    echo ""
  fi
}

# ── Background watcher ───────────────────────────────────────────────────────
# Uses an explicit FIFO (not an anonymous `tail | while` pipeline) so both the
# `tail -F` process and the reader loop have PIDs we can track and kill
# cleanly on exit — an anonymous pipeline only exposes the PID of the last
# stage, leaving `tail -F` orphaned (it never exits on its own) after cleanup.
WATCH_FIFO="$LOG_DIR/.watch-fifo-${TS_FILE}"
: > "$LOG_FILE"
mkfifo "$WATCH_FIFO" 2>/dev/null

tail -n0 -F "$LOG_FILE" > "$WATCH_FIFO" 2>/dev/null &
TAIL_PID=$!

(
  while IFS= read -r line; do
    if [[ ! -f "$CHECKPOINT_FLAG" ]] && echo "$line" | grep -Eqi "$ERROR_PATTERN"; then
      touch "$CHECKPOINT_FLAG"
      force_checkpoint "rate-limit/error pattern matched in output"
    fi
  done < "$WATCH_FIFO"
) &
READER_PID=$!

cleanup() {
  kill "${CMD_PID:-}" "$TAIL_PID" "$READER_PID" 2>/dev/null
  wait "${CMD_PID:-}" "$TAIL_PID" "$READER_PID" 2>/dev/null
  rm -f "$WATCH_FIFO" "$CHECKPOINT_FLAG"
}
trap cleanup EXIT INT TERM

# ── Run the wrapped command, preserving the interactive TTY ─────────────────
CMD=("${DEFAULT_CMD[@]}" "$@")

echo "🚀 [safe-launch] Running: ${CMD[*]}"
echo "📝 [safe-launch] Logging to: ${LOG_FILE#$PROJECT_ROOT/}"
echo ""

if command -v script > /dev/null 2>&1; then
  if [[ "$(uname)" == "Darwin" ]]; then
    # BSD script (macOS): script -q <logfile> <command...>
    script -q "$LOG_FILE" "${CMD[@]}" &
  else
    # GNU script (Linux): buffers output by default — must force --flush or
    # the watcher never sees lines until the wrapped process already exited.
    printf -v CMD_STR '%q ' "${CMD[@]}"
    script -q -f -c "$CMD_STR" "$LOG_FILE" &
  fi
else
  ( "${CMD[@]}" 2>&1 | tee "$LOG_FILE" ) &
fi
CMD_PID=$!
wait "$CMD_PID"
EXIT_CODE=$?

if [[ -f "$CHECKPOINT_FLAG" ]]; then
  echo "🛟 [safe-launch] Session ended after an emergency checkpoint was fired."
else
  echo "✅ [safe-launch] Session ended normally (no rate-limit pattern detected)."
fi

exit "$EXIT_CODE"
