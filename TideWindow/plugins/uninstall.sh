#!/bin/bash
# uninstall.sh — Remove framework from project (preserves your source code)
TARGET_DIR="${1:-$(pwd)}"
echo "⚠️  This removes .claude/, .claudeignore, .mcp.json, CLAUDE.md from $TARGET_DIR"
echo "   Your source code, CLAUDE.local.md, and agent-memory are preserved."
read -p "Continue? [y/N] " -n 1 -r; echo
[[ ! $REPLY =~ ^[Yy]$ ]] && exit 0
rm -rf "$TARGET_DIR/.claude"
rm -f "$TARGET_DIR/.claudeignore" "$TARGET_DIR/.mcp.json" "$TARGET_DIR/CLAUDE.md"
echo "✅ Framework removed. Your source code is intact."
