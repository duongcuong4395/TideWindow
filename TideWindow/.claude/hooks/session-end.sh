#!/bin/bash
# SessionEnd Hook — runs when Claude Code session ends
# Smart memory persistence: batches commits to avoid git noise

MEMORY_DIR=".claude/agent-memory"
LOG_FILE="${MEMORY_DIR}/session-log.md"
TODAY=$(date '+%Y-%m-%d')
MEMORY_BRANCH="memory/daily-${TODAY}"

echo "💾 [SessionEnd] Persisting agent-memory..."

# Update session log
echo "State: ENDED | $(date '+%H:%M')" >> "$LOG_FILE" 2>/dev/null

# Check if there are memory changes worth committing
if git diff --quiet "${MEMORY_DIR}/" 2>/dev/null && git diff --cached --quiet "${MEMORY_DIR}/" 2>/dev/null; then
  echo "ℹ️  [SessionEnd] No memory changes this session"
  exit 0
fi

# Smart commit strategy: amend today's memory commit if it exists, else create new
LAST_MEMORY_COMMIT=$(git log --oneline --grep="\[memory\]" -1 --format="%H" 2>/dev/null)
LAST_COMMIT_DATE=$(git log --format="%cd" --date=short -1 "$LAST_MEMORY_COMMIT" 2>/dev/null)

git add "${MEMORY_DIR}/" 2>/dev/null

if [ "$LAST_COMMIT_DATE" = "$TODAY" ] && [ -n "$LAST_MEMORY_COMMIT" ]; then
  # Amend today's memory commit (1 commit per day = clean history)
  git commit --amend --no-edit --no-verify 2>/dev/null && \
    echo "✅ [SessionEnd] Memory amended to today's commit (clean history)" || \
    echo "⚠️  [SessionEnd] Amend failed — creating new commit"
else
  # First memory commit of the day
  git commit -m "[memory] daily snapshot ${TODAY}" --no-verify 2>/dev/null && \
    echo "✅ [SessionEnd] Memory committed for ${TODAY}"
fi

exit 0
