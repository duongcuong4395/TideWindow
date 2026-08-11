#!/bin/bash
# user-prompt-submit.sh — UserPromptSubmit hook — INFORMATIONAL
# stdout on exit 0 is prepended to the prompt as context.
#
# v25.2 — TWO bugs fixed here, both silent:
#
# 1. It read $CLAUDE_USER_PROMPT, a variable Claude Code does not export.
#    The real channel is the `prompt` field of the stdin JSON. The grep below
#    therefore ran against an empty string on every invocation and the
#    reminder had never once fired. Same bug class as $CLAUDE_TOOL_FILE
#    (v25.0) and $CLAUDE_CHANGED_FILE (v24.12) — see lib-hook-input.sh.
#
# 2. Even had it fired, it pointed Claude at "the SKILLS TABLE in CLAUDE.md",
#    which v23.0 deleted (CLAUDE.md now says explicitly that there is no
#    lookup table and skills are auto-discovered by description). The
#    reminder would have sent Claude looking for a section that isn't there.
#
# Anything echoed here is paid on EVERY matching turn, so keep it short and
# keep the trigger narrow. Two lines max.

source "$(dirname "${BASH_SOURCE[0]}")/lib-hook-input.sh"
hook_read_input   # consume stdin ONCE, at top level, before any $(hook_field)

USER_PROMPT="$(hook_field prompt)"
[ -n "$USER_PROMPT" ] || exit 0

# Only fire for prompts that will actually author UI code outside /go (a /go
# run already loads the direction via the Phase 4 template). Narrow on
# purpose: a false positive costs tokens on every turn for the whole session.
if echo "$USER_PROMPT" | grep -qiE "(create|implement|build|write|add|make).*(view|screen|component|swiftui)"; then
  if [ -f ".claude/context/design-direction.md" ]; then
    echo "⚡ Before writing any View: read .claude/context/design-direction.md (visual thesis, anti-patterns, signature moment) and .claude/rules/ui-patterns.md. Resolve unspecified visual decisions against the direction, not against the nearest checklist item."
  else
    echo "⛔ No .claude/context/design-direction.md — FW-GATE-15 is unmet. Run /design-direction before authoring UI, or the output will converge on generic."
  fi
fi

exit 0
