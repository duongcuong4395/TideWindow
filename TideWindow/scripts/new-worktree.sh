#!/bin/bash
# new-worktree.sh — Create a properly configured worktree for parallel agent work
# Usage: bash scripts/new-worktree.sh <task-name> <branch-name>
# Example: bash scripts/new-worktree.sh feature-payments feature/payments-v2

set -euo pipefail

TASK="${1:-}"
BRANCH="${2:-}"

if [[ -z "$TASK" || -z "$BRANCH" ]]; then
  echo "Usage: bash scripts/new-worktree.sh <task-name> <branch-name>"
  echo "Example: bash scripts/new-worktree.sh payments feature/payments-v2"
  exit 1
fi

WORKTREE_DIR=".claude/worktrees/$TASK"

echo "🌿 Creating worktree: $WORKTREE_DIR (branch: $BRANCH)"

# Create the git worktree
git worktree add "$WORKTREE_DIR" -b "$BRANCH" 2>/dev/null || \
  git worktree add "$WORKTREE_DIR" "$BRANCH"

# Copy framework config (not source code)
cp CLAUDE.md "$WORKTREE_DIR/"
cp .claudeignore "$WORKTREE_DIR/" 2>/dev/null || true
cp .mcp.json "$WORKTREE_DIR/" 2>/dev/null || true
cp -r .claude "$WORKTREE_DIR/"
# NOTE (v23.0): skills/ used to be copied separately here before the v22.0
# restructure moved it to .claude/skills/ — already covered by `cp -r .claude` above.
cp -r scripts "$WORKTREE_DIR/"

# NOTE (v23.0): CLAUDE.local.md no longer needs manual copying into every new
# worktree. CLAUDE.md now imports local config via @~/.claude/<project-slug>.local.md
# (home directory), which every worktree reads identically and automatically —
# this is the exact problem @import was designed to solve, see
# .claude/templates/local-config.example.md. Legacy fallback kept below for
# projects still using a repo-local CLAUDE.local.md instead of @import:
[[ -f "CLAUDE.local.md" ]] && cp CLAUDE.local.md "$WORKTREE_DIR/"

# Create a focused PROGRESS.md for this task
cat > "$WORKTREE_DIR/PROGRESS.md" << PROGRESS_EOF
# PROGRESS — Worktree: $TASK
# Branch: $BRANCH
# Created: $(date +%Y-%m-%d)

CURRENT_PHASE: (set by agent)
CURRENT_TASK: $TASK
WORKTREE: true
PARENT_BRANCH: $(git branch --show-current)

## Task Scope
<!-- Agent should define scope here before starting -->

## Tasks
<!-- Agent fills this in -->
PROGRESS_EOF

echo ""
echo "✅ Worktree ready: $WORKTREE_DIR"
echo ""
echo "To start agent in this worktree:"
echo "  cd $WORKTREE_DIR && claude"
echo ""
echo "To remove when done:"
echo "  cd $(pwd) && git worktree remove $WORKTREE_DIR"
echo "  git branch -d $BRANCH"
