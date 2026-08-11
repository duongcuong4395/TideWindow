#!/bin/bash
# SubagentStart Hook — INFORMATIONAL — Runs when a subagent begins work
# Use for logging and context injection into the new agent.

source "$(dirname "${BASH_SOURCE[0]}")/lib-hook-input.sh"
hook_read_input   # v25.2: consume stdin ONCE, at top level, before any $(hook_field)

AGENT_NAME="$(hook_field agent_type unknown-agent)"
AGENT_TASK="$(hook_field prompt "Not specified")"
MEMORY_DIR=".claude/agent-memory"
TIMESTAMP=$(date '+%Y-%m-%d %H:%M')

echo "🚀 [SubagentStart] Agent '${AGENT_NAME}' starting..."

# Inject memory context for the new agent
HANDOFF_FILE="${MEMORY_DIR}/agent-handoffs.md"
KNOWN_ISSUES="${MEMORY_DIR}/known-issues.md"

# Alert if P0 issues exist
if [ -f "$KNOWN_ISSUES" ]; then
  P0_SECTION=$(awk '/## Critical \(P0\)/{found=1;next} /## High/{found=0} found{print}' "$KNOWN_ISSUES" | grep -v "^_None" | grep "^-" | wc -l)
  if [ "$P0_SECTION" -gt "0" ]; then
    echo "🚨 [SubagentStart] WARNING: ${P0_SECTION} P0 issue(s) in known-issues.md — agent should address these first"
  fi
fi

# Log agent start in handoffs
cat >> "$HANDOFF_FILE" << ENTRY

---
[AGENT_START] ${AGENT_NAME} | ${TIMESTAMP}
Task: ${AGENT_TASK}
Status: STARTED
ENTRY

exit 0
