#!/bin/bash
# post-edit.sh — Runs automatically after Claude edits any .swift file
# Configured in settings.json → hooks.PostToolUse
# Purpose: Enforce zero force-unwrap and zero PII leaks in real time

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib-hook-input.sh
source "$SCRIPT_DIR/lib-hook-input.sh"
resolve_hook_file "${1:-}"
FILE="$HOOK_FILE"

# v25.0: if the path could not be resolved, SAY SO. Prior versions read an
# unset $CLAUDE_TOOL_FILE, got "", and exited at the .swift guard below on
# every invocation — a hook that never ran and never said it wasn't running.
if [ -z "$FILE" ]; then
  echo "⚠️  [post-edit] could not resolve edited file path — hook skipped."
  echo "   Run: bash .claude/hooks/lib-hook-input.sh --selftest"
  exit 0
fi
[[ "$FILE" != *.swift ]] && exit 0          # only check Swift files
[[ "$FILE" == *Test* ]] && exit 0           # skip test files
[[ "$FILE" == *Mock* ]] && exit 0           # skip mocks

FAIL=0
# Force-unwrap check (excludes !=, comments, test assertions)
UNWRAPS=$(grep -n '[^!=!]![^=]' "$FILE" 2>/dev/null | grep -v '^\s*//' | wc -l | tr -d ' ')
if [ "$UNWRAPS" -gt "0" ]; then
    echo "⚠️  POST-EDIT: Force-unwrap detected in $FILE ($UNWRAPS occurrence(s))"
    grep -n '[^!=!]![^=]' "$FILE" | grep -v '^\s*//' | head -3
    FAIL=1
fi

# PII in logs check
PII=$(grep -n 'print("\|\.info("\|\.debug("\|\.error("' "$FILE" 2>/dev/null | grep -v 'privacy: \.private\|privacy: \.public' | grep -iE 'token|password|email|phone|userId|secret' | wc -l | tr -d ' ')
if [ "$PII" -gt "0" ]; then
    echo "🔐 POST-EDIT: Possible PII in log call in $FILE"
    grep -n 'print("\|\.info("\|\.debug("\|\.error("' "$FILE" | grep -iE 'token|password|email' | head -3
    FAIL=1
fi

# Hardcoded secrets check
SECRETS=$(grep -nE '"sk-|"Bearer |"password"|"secret"' "$FILE" 2>/dev/null | grep -v '^\s*//' | wc -l | tr -d ' ')
if [ "$SECRETS" -gt "0" ]; then
    echo "🚨 POST-EDIT: Hardcoded secret pattern in $FILE"
    FAIL=1
fi

[ "$FAIL" -eq "1" ] && echo "  → Fix before committing (run /review for full audit)"

# ── Architecture tracking (merged from file-changed.sh) ──
# v25.0: this block used to sit BELOW an unconditional `exit 0`, making it
# unreachable dead code regardless of how the file path was resolved.
if [[ "$FILE" == *ViewModel.swift ]]; then
  VM_NAME=$(basename "$FILE" .swift)
  SNAPSHOT=".claude/agent-memory/architecture-snapshot.md"
  if [[ -f "$SNAPSHOT" ]] && ! grep -q "$VM_NAME" "$SNAPSHOT"; then
    echo "  🧠 Architecture tracking: registered $VM_NAME"
    echo "- $VM_NAME" >> "$SNAPSHOT" 2>/dev/null || true
  fi
fi

exit 0  # never block — warn only, let Claude self-correct
