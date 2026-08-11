#!/bin/bash
# context-slice-guard.sh — PreToolUse hook, matcher: Read (v24.12, new)
#
# /go STEP 0.1b tells Claude to read ONLY the .claude/context/ slice(s)
# listed in the "Context" column of PROGRESS.md's CURRENT_TASK — but nothing
# checked that this was actually followed. Every other piece of enforcement
# in this framework (swift-forbidden.md, quality-gates.md, security-scan.sh)
# is backed by a script; Context Slicing's own compliance was prose-only.
#
# This hook is WARN-ONLY, not blocking — it prints a note, it doesn't exit
# non-zero. Reasons:
#   - PROGRESS.md table parsing here is best-effort text matching, not a
#     real parser — false positives are expected (e.g. a task legitimately
#     touching two features, or a /review pass reading several slices).
#   - Reading extra context is wasteful, not unsafe — a hard block would
#     risk stopping a legitimate read over a heuristic mismatch, which is a
#     worse failure mode than the token cost it's trying to prevent.
# Only checked for `.claude/context/features/*.md` reads — the general
# slices (domain-model/design-system/nfr-security/ux-behavior/interaction)
# are intentionally read every Phase 4+ feature per go.md, so flagging
# those would just be noise.
#
# Fails open on any parsing uncertainty: says nothing rather than guessing.

source "$(dirname "${BASH_SOURCE[0]}")/lib-hook-input.sh"
hook_read_input   # v25.2: consume stdin ONCE, at top level, before any $(hook_field)

TOOL_NAME="$(hook_field tool_name unknown)"
# The Read tool's path lives in tool_input.file_path; keep the whole blob too
# so the grep below still works if a host shapes the payload differently.
TOOL_INPUT="$(hook_field tool_input.file_path)"
[ -n "$TOOL_INPUT" ] || TOOL_INPUT="$(hook_field tool_input)"

[ "$TOOL_NAME" = "Read" ] || exit 0
echo "$TOOL_INPUT" | grep -qE "\.claude/context/features/.*\.md$" || exit 0
[ -f "PROGRESS.md" ] || exit 0

TARGET_SLICE=$(echo "$TOOL_INPUT" | grep -oE "\.claude/context/features/[a-zA-Z0-9_-]+\.md")
[ -n "$TARGET_SLICE" ] || exit 0
TARGET_REL="${TARGET_SLICE#.claude/}"   # PROGRESS.md's Context column omits the .claude/ prefix (e.g. context/features/f-003-payment.md)
TARGET_REL="${TARGET_REL}"

CURRENT_TASK=$(grep -m1 "CURRENT_TASK" PROGRESS.md 2>/dev/null | awk -F': ' '{print $2}' | tr -d '[:space:]')
[ -n "$CURRENT_TASK" ] || exit 0

# Find the PROGRESS.md table row for CURRENT_TASK and pull its Context
# column (last non-empty "context/..." token on that line).
ROW=$(grep -F "$CURRENT_TASK" PROGRESS.md 2>/dev/null | grep "|" | head -1)
[ -n "$ROW" ] || exit 0
EXPECTED=$(echo "$ROW" | grep -oE "context/[a-zA-Z0-9_/-]+\.md" | head -1)
[ -n "$EXPECTED" ] || exit 0  # row has no slice reference we can parse — fail open

if [ "$TARGET_REL" != "$EXPECTED" ]; then
  echo "ℹ️  [ContextSliceGuard] Reading ${TARGET_SLICE}, but PROGRESS.md's CURRENT_TASK (${CURRENT_TASK}) Context column points at ${EXPECTED}. If this task genuinely needs both, ignore — otherwise /go STEP 0.1b says read only the listed slice."
fi

exit 0
