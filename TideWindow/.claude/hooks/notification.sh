#!/bin/bash
# notification.sh — Notification hook — INFORMATIONAL
#
# v26.0 — FIXED THE VOCABULARY, NOT JUST THE CHANNEL.
# v25.2 moved this hook off $CLAUDE_NOTIFICATION_TYPE onto the stdin JSON and
# stopped there. It then correctly read a field whose value it compared against
# three strings Claude Code never sends ("phase-complete" / "error" /
# "manual-gate"). Channel fixed, hook still inert — the same bug class the
# release was written to retire, one layer deeper.
# scripts/conformance.sh section 1 caught it by feeding a REAL payload and
# requiring an observable response. Counting could not have.
#
# Real events (background agents): agent_needs_input · agent_completed
# Plus the generic permission/idle notifications Claude Code emits.

source "$(dirname "${BASH_SOURCE[0]}")/lib-hook-input.sh"
hook_read_input

EVENT_TYPE="$(hook_field notification_type)"
[ -n "$EVENT_TYPE" ] || EVENT_TYPE="$(hook_field hook_event_name unknown)"
EVENT_MSG="$(hook_field message)"
AGENT="$(hook_field agent_type)"
LOG=".claude/agent-memory/session-log.md"

notify() {  # $1 title, $2 sound, $3 body
  echo "🔔 [$EVENT_TYPE] $3"
  [ -d .claude/agent-memory ] && echo "$(date -u '+%Y-%m-%dT%H:%M:%SZ') [notification] ${EVENT_TYPE} ${AGENT:+agent=$AGENT }${3}" >> "$LOG"
  command -v osascript >/dev/null 2>&1 && \
    osascript -e "display notification \"${3//\"/}\" with title \"$1\" sound name \"$2\"" 2>/dev/null
}

case "$EVENT_TYPE" in
  agent_completed)
    notify "Claude Code ✅" "Glass" "${AGENT:-subagent} finished. ${EVENT_MSG}" ;;
  agent_needs_input)
    notify "Claude Code 🛑" "Sosumi" "${AGENT:-subagent} is blocked and needs input. ${EVENT_MSG}" ;;
  permission*|*permission*)
    notify "Claude Code 🔐" "Tink" "Permission requested. ${EVENT_MSG}" ;;
  idle|*idle*)
    notify "Claude Code 💤" "Tink" "Session idle. ${EVENT_MSG}" ;;
  *)
    # Unknown event: still respond. A silent default is how this hook stayed
    # dead through two releases — anything unrecognised gets logged so the next
    # audit sees the real vocabulary instead of guessing at it.
    notify "Claude Code" "Tink" "${EVENT_MSG:-event: $EVENT_TYPE}" ;;
esac

exit 0
