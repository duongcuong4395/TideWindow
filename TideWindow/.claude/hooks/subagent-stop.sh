#!/bin/bash
# SubagentStop Hook — Runs when a subagent finishes
# Agent writes summary to agent-handoffs.md for next agent

source "$(dirname "${BASH_SOURCE[0]}")/lib-hook-input.sh"
hook_read_input   # v25.2: consume stdin ONCE, at top level, before any $(hook_field)

AGENT_NAME="$(hook_field agent_type unknown-agent)"
AGENT_TASK="$(hook_field prompt "Not specified")"
MEMORY_DIR=".claude/agent-memory"
HANDOFF_FILE="${MEMORY_DIR}/agent-handoffs.md"
TIMESTAMP=$(date '+%Y-%m-%d %H:%M')

echo "🤖 [SubagentStop] Agent '${AGENT_NAME}' finished — writing handoff..."

# Append handoff entry
cat >> "$HANDOFF_FILE" << HANDOFF

---
[AGENT] ${AGENT_NAME} | ${TIMESTAMP}
Task: ${AGENT_TASK}
Status: COMPLETED
Remaining: Check PROGRESS.md for pending tasks
HANDOFF

echo "✅ [SubagentStop] Handoff written to ${HANDOFF_FILE}"
exit 0
