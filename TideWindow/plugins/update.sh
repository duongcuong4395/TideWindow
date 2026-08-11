#!/bin/bash
# update.sh — Update framework without losing agent-memory
set -e
FRAMEWORK_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TARGET_DIR="${1:-$(pwd)}"

echo "Updating iOS Claude Code Framework..."
echo "Preserving: agent-memory/, CLAUDE.local.md"
echo ""

# Backup agent-memory
if [ -d "$TARGET_DIR/.claude/agent-memory" ]; then
    cp -r "$TARGET_DIR/.claude/agent-memory" "/tmp/agent-memory-backup-$(date +%s)"
    echo "✓ agent-memory backed up"
fi

# Update .claude/ (except agent-memory)
rsync -av --exclude='agent-memory/' "$FRAMEWORK_DIR/.claude/" "$TARGET_DIR/.claude/"
cp "$FRAMEWORK_DIR/.claudeignore" "$TARGET_DIR/"
cp "$FRAMEWORK_DIR/.mcp.json" "$TARGET_DIR/"
cp "$FRAMEWORK_DIR/CLAUDE.md" "$TARGET_DIR/"

echo ""
echo "✅ Update complete. agent-memory preserved."
