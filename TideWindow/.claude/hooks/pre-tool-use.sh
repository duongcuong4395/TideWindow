#!/bin/bash
# PreToolUse Hook — BLOCKING — Runs before any tool executes
# Add safety checks here. Exit non-zero to BLOCK the tool call.

source "$(dirname "${BASH_SOURCE[0]}")/lib-hook-input.sh"
hook_read_input   # v25.2: consume stdin ONCE, at top level, before any $(hook_field)

TOOL_NAME="$(hook_field tool_name unknown)"
TOOL_INPUT="$(hook_field tool_input)"

# Block dangerous operations
if echo "$TOOL_INPUT" | grep -qE "rm -rf /|sudo rm|DROP TABLE|DELETE FROM.*WHERE 1"; then
  echo "🚫 [PreToolUse] BLOCKED: Dangerous operation detected in ${TOOL_NAME}"
  exit 1
fi

# Warn on large file writes to unexpected locations
if [ "$TOOL_NAME" = "Write" ] && echo "$TOOL_INPUT" | grep -qE "^\.\./|^/etc|^/usr"; then
  echo "⚠️  [PreToolUse] WARNING: Writing outside project root — are you sure?"
fi

exit 0
