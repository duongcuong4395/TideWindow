#!/bin/bash
# skill-usage-tracker.sh — PreToolUse hook, matcher: Skill (v24.14, new)
#
# Anthropic's own internal experience with Claude Code skills (see
# CHANGELOG.md v24.14 entry for the source): they log skill usage with a
# PreToolUse hook, then periodically check which of their skills never
# actually get triggered. With 82 skills in this framework and zero
# usage data before this hook, there was no way to tell which ones earn
# their token cost in the startup skill listing vs. which are dead weight.
#
# Same "measure, don't assert" discipline v24.12's context-savings-report.sh
# already established for context slicing — applied here to skills.
#
# Fails open: any parsing failure just skips logging, never blocks the
# actual skill invocation.

LOG_DIR=".claude/agent-memory"
LOG_FILE="${LOG_DIR}/skill-usage.log"

source "$(dirname "${BASH_SOURCE[0]}")/lib-hook-input.sh"
hook_read_input   # v25.2: consume stdin ONCE, at top level, before any $(hook_field)

TOOL_NAME="$(hook_field tool_name unknown)"
TOOL_INPUT="$(hook_field tool_input)"
# v25.2: the Skill tool names its target in tool_input.skill (or .name);
# read it directly instead of regexing the serialised blob.
SKILL_DIRECT="$(hook_field tool_input.skill)"
[ -n "$SKILL_DIRECT" ] || SKILL_DIRECT="$(hook_field tool_input.name)"

[ "$TOOL_NAME" = "Skill" ] || exit 0

# Best-effort skill-id extraction — TOOL_INPUT is typically a JSON blob with
# a "skill" or "name" field; fall back to the raw input if neither matches
# so at least *something* is logged rather than silently dropping the event.
SKILL_ID="$SKILL_DIRECT"
[ -n "$SKILL_ID" ] || SKILL_ID=$(echo "$TOOL_INPUT" | grep -oE '"(skill|name)"[[:space:]]*:[[:space:]]*"[^"]+"' | head -1 | sed -E 's/.*"([^"]+)"$/\1/')
[ -n "$SKILL_ID" ] || SKILL_ID="unparsed:${TOOL_INPUT:0:60}"

mkdir -p "$LOG_DIR" 2>/dev/null || exit 0
echo "$(date -u '+%Y-%m-%dT%H:%M:%SZ') ${SKILL_ID}" >> "$LOG_FILE" 2>/dev/null || true

exit 0
