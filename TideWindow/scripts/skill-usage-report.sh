#!/bin/bash
# skill-usage-report.sh — iOS Claude Code Framework v26.7 (new)
# Usage: bash scripts/skill-usage-report.sh
#
# Reads .claude/agent-memory/skill-usage.log (written by the new
# skill-usage-tracker.sh PreToolUse hook) and cross-references it against
# every SKILL.md actually on disk, to answer the question this framework's
# 82 skills never had data for: which ones are actually earning their spot
# in the startup skill listing, and which have never once fired?
#
# No opinion on what to do with a never-triggered skill — could mean it's
# genuinely dead weight, or that its trigger description doesn't match how
# people actually phrase requests (per Anthropic's own skill-authoring
# guidance: the description IS the trigger, a bad one means a good skill
# never gets picked). Either way, that's a judgment call for a human to
# make with the data in front of them, not something this script decides.

LOG=".claude/agent-memory/skill-usage.log"

echo "=== Skill Usage Report ==="
echo ""

ALL_SKILLS=$(find .claude/skills -name "SKILL.md" 2>/dev/null | sed -E 's#.*/([^/]+)/SKILL\.md#\1#' | sort -u)
TOTAL_SKILLS=$(echo "$ALL_SKILLS" | grep -c . || echo 0)

if [ ! -f "$LOG" ]; then
  echo "ℹ️  No ${LOG} yet — skill-usage-tracker.sh (v24.14) hasn't logged"
  echo "   anything. It only fires once a Skill tool call actually happens,"
  echo "   so a fresh project or one that hasn't invoked any skill yet will"
  echo "   show nothing here. Not an error."
  echo ""
  echo "Skills on disk: ${TOTAL_SKILLS}"
  exit 0
fi

echo "Skills on disk: ${TOTAL_SKILLS}"
echo "Log entries: $(wc -l < "$LOG" | tr -d ' ')"
echo ""

echo "--- Top used ---"
awk '{print $2}' "$LOG" | sort | uniq -c | sort -rn | head -15 | \
  awk '{printf "  %4d  %s\n", $1, $2}'

echo ""
echo "--- Never triggered (present on disk, zero log entries) ---"
USED_SKILLS=$(awk '{print $2}' "$LOG" | sort -u)
NEVER_USED=$(comm -23 <(echo "$ALL_SKILLS") <(echo "$USED_SKILLS"))
if [ -z "$NEVER_USED" ]; then
  echo "  (none — every skill on disk has at least 1 log entry)"
else
  echo "$NEVER_USED" | sed 's/^/  - /'
  echo ""
  NEVER_COUNT=$(echo "$NEVER_USED" | grep -c .)
  echo "  ${NEVER_COUNT}/${TOTAL_SKILLS} skills with zero recorded use."
  echo "  Before removing any: check whether its trigger description reads"
  echo "  like \"use this skill when you need to X\" — a vague description is"
  echo "  a more likely explanation than the skill being genuinely unneeded."
fi

echo ""
echo "--- \"unparsed:\" entries (hook couldn't extract a skill id — check skill-usage-tracker.sh's parsing if this list is long) ---"
grep -c "unparsed:" "$LOG" 2>/dev/null || echo 0
