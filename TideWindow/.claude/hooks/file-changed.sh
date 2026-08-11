#!/bin/bash
# FileChanged Hook — INFORMATIONAL — PostToolUse on Write|Edit|str_replace|
# MultiEdit (see .claude/settings.json). Runs after EVERY file write Claude
# makes — including Claude's own edits, not just external ones.
#
# v24.12 fix: this hook used to read $CLAUDE_CHANGED_FILE (an env var) but
# settings.json invokes it with the changed file as $1
# ("bash .claude/hooks/file-changed.sh \"$CLAUDE_TOOL_FILE\""), the same
# convention post-edit.sh already used correctly. That mismatch meant
# CHANGED_FILE was always "unknown" and the PRD-diff block below never
# actually matched a real path in prior versions — found by comparing this
# hook's invocation in settings.json against its own body, not assumed.
# Fixed to read $1 (falls back to the old env var if some caller still sets
# it, so nothing regresses if wired differently elsewhere).

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib-hook-input.sh
source "$SCRIPT_DIR/lib-hook-input.sh"
resolve_hook_file "${1:-}"
# v25.0: v24.12 fixed how this value was READ ($1 instead of an env var) but
# not that settings.json produced it from an unset $CLAUDE_TOOL_FILE. Now
# resolved from the hook's stdin JSON, with both legacy paths as fallbacks.
CHANGED_FILE="${HOOK_FILE:-unknown}"
# v25.2: $CLAUDE_CHANGE_TYPE is not exported either — v25.0 fixed the file
# path in this hook and left the change type on the dead channel. The stdin
# payload carries the tool name, which is what actually distinguishes a
# create from an edit.
CHANGE_TYPE="$(hook_field tool_name modified)"
case "$CHANGE_TYPE" in Write) CHANGE_TYPE="created" ;; Edit|MultiEdit|str_replace) CHANGE_TYPE="modified" ;; esac

echo "📁 [FileChanged] ${CHANGE_TYPE}: ${CHANGED_FILE}"

LIB="scripts/lib/prd-slice-diff.sh"

# ---------------------------------------------------------------------------
# PRD delta detection (v24.11, fixed + ledgered in v24.12)
# ---------------------------------------------------------------------------
# Hashes the PRD section-by-section (split on "## " headings), diffs against
# a cached snapshot, and tells Claude exactly which section(s) changed and
# which .claude/context/*.md slice each one maps to — so only those slices
# need regenerating, not the whole tree. Each flagged slice is now also
# written to a pending-verification ledger (see scripts/lib/prd-slice-diff.sh)
# instead of just being printed and forgotten — v24.11's version had no way
# to tell whether the advisory was ever acted on.
# ---------------------------------------------------------------------------
if [ -f "$LIB" ] && echo "$CHANGED_FILE" | grep -qiE "PRD|requirements|.*-prd\.md" && [ -f "$CHANGED_FILE" ]; then
  # shellcheck source=scripts/lib/prd-slice-diff.sh
  source "$LIB"
  prd_diff_and_ledger "$CHANGED_FILE"
fi

# ---------------------------------------------------------------------------
# Slice regeneration → clear the matching ledger entry (v24.12, new)
# ---------------------------------------------------------------------------
# Closes the loop in real time: when Claude (re)writes a .claude/context/
# slice, check whether it was on the pending-verification ledger and, if so,
# mark it resolved immediately — instead of waiting for the next session
# start or a CI run to notice.
# ---------------------------------------------------------------------------
if [ -f "$LIB" ] && echo "$CHANGED_FILE" | grep -qE "^\.claude/context/.*\.md$" && ! echo "$CHANGED_FILE" | grep -q "\.prd-snapshot"; then
  # shellcheck source=scripts/lib/prd-slice-diff.sh
  source "$LIB"
  clear_pending_for_slice "$CHANGED_FILE"
fi

# If CLAUDE.local.md changed → reload settings
# v23.0 NOTE: this only fires for the legacy repo-local CLAUDE.local.md path.
# If you migrated to @~/.claude/<slug>.local.md (recommended, see
# .claude/templates/local-config.example.md), this hook cannot see edits to
# that file since it lives outside the repo's watched directory — Claude
# re-reads @imports fresh at the start of each new session regardless.
if echo "$CHANGED_FILE" | grep -q "CLAUDE.local.md"; then
  echo "⚙️  [FileChanged] Local config changed — new settings will apply on next task"
fi

# If any Swift file in Sources changed externally (e.g., Xcode edit)
if echo "$CHANGED_FILE" | grep -qE "Sources/.*\.swift$"; then
  echo "⚡ [FileChanged] Swift source modified externally — Claude will re-read before next edit"
fi

exit 0
