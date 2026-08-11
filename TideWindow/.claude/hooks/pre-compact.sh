#!/bin/bash
# PreCompact Hook — BLOCKING — runs before Claude context is compacted
# This is the MOST CRITICAL hook: saves agent-memory before information is lost

MEMORY_DIR=".claude/agent-memory"

echo "🗜️  [PreCompact] Context compaction imminent — saving state..."

# 1. Update session log with compact marker
LOG_FILE="${MEMORY_DIR}/session-log.md"
echo "" >> "$LOG_FILE" 2>/dev/null
echo "⚠️  COMPACT_EVENT: $(date '+%Y-%m-%d %H:%M') — context compacted here" >> "$LOG_FILE" 2>/dev/null

# 2. Flush any pending known-issues updates
if [ -f "${MEMORY_DIR}/known-issues.md" ]; then
  git add "${MEMORY_DIR}/known-issues.md" 2>/dev/null || true
fi

# 2b. Also stage CHECKPOINT.md/PROGRESS.md (added v24.10 — Context Slicing).
# ACTIVE_CONTEXT_SLICES in CHECKPOINT.md tells the next /go invocation which
# .claude/context/ slice(s) to reload; if these files aren't committed before
# compaction, that pointer can be lost along with the rest of the context.
git add CHECKPOINT.md PROGRESS.md 2>/dev/null || true

# 3. Commit all memory before compact erases it
if ! git diff --cached --quiet 2>/dev/null; then
  git commit -m "[memory][pre-compact] save state before context compaction $(date '+%Y-%m-%d %H:%M')" \
    --no-verify 2>/dev/null && echo "✅ [PreCompact] State committed" || echo "⚠️  [PreCompact] Commit failed"
else
  git add "${MEMORY_DIR}/" 2>/dev/null && \
  git commit -m "[memory][pre-compact] agent-memory snapshot $(date '+%Y-%m-%d %H:%M')" \
    --no-verify 2>/dev/null || echo "ℹ️  [PreCompact] Nothing to commit"
fi

exit 0
