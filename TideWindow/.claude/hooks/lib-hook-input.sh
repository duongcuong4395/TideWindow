#!/bin/bash
# lib-hook-input.sh — resolve the file path a PostToolUse hook is about (v25.0)
#
# WHY THIS EXISTS
# Claude Code delivers hook context as a JSON object on STDIN. Prior to v25.0
# this repo's settings.json invoked its PostToolUse hooks as
#     bash .claude/hooks/post-edit.sh "$CLAUDE_TOOL_FILE"
# but `$CLAUDE_TOOL_FILE` is set by NOTHING — not by this repo (grep confirms
# it appears only in settings.json and in comments), and it is not a variable
# Claude Code exports. It therefore expanded to the empty string, and
# post-edit.sh's line 7 guard (`[[ "$FILE" != *.swift ]] && exit 0`) fired
# immediately on every single invocation. The force-unwrap check, the PII
# check and the secrets check have never run.
#
# CHANGELOG.md v24.12 documents finding this exact bug class in file-changed.sh
# and fixing how the value was READ, without noticing that the value being read
# was never PRODUCED. This library fixes the production side, for both hooks.
#
# RESOLUTION ORDER (first non-empty wins):
#   1. stdin JSON  .tool_input.file_path   (the real, documented channel)
#   2. stdin JSON  .tool_input.path / .tool_input.notebook_path (variants)
#   3. $1                                   (legacy positional, kept working)
#   4. $CLAUDE_TOOL_FILE / $CLAUDE_CHANGED_FILE (legacy env, kept working)
#
# Sets: HOOK_FILE (may be empty), HOOK_INPUT_RAW (the raw stdin, for reuse)
#
# ───────────────────────────────────────────────────────────────────────────
# v26.1 (F-22) — READ STDIN WITHOUT coreutils `timeout`
#
# Both stdin reads below were `$(timeout 2 cat 2>/dev/null || true)`.
# **macOS ships no `timeout` binary** (and no `gtimeout` unless coreutils is
# installed by hand). So on the only platform an iOS framework can run on, that
# expression was `command not found` → the `|| true` swallowed it → every hook
# read the empty string → every field resolved empty → every guard fell through
# its `[ -z ... ] && exit 0` line.
#
# Measured before the fix, on macOS 15 / bash 3.2:
#   `timeout 2 cat`  <<< '{"a":1}'  -> ''        (len 0)
#   `cat`            <<< '{"a":1}'  -> '{"a":1}' (len 7)
#   bash lib-hook-input.sh --selftest-fields     -> SELFTEST: FAIL, all fields ''
#   bash-guard.sh fed `rm -rf /`                 -> rc 0 (allowed)
#
# That makes the v25.0 fix and the v25.2 generic resolver — both of which are
# documented in this very file as having repaired the hook layer — no-ops here.
# The lesson is the one this framework keeps relearning: `|| true` on a command
# that may not exist converts "broken" into "silently empty".
#
# `read -t` is a bash BUILTIN with a timeout, so it needs no external binary and
# keeps the original 2-second intent. Integer timeouts only, which is all bash
# 3.2 supports — fine, the original was `timeout 2`.
hook_slurp_stdin() {
  local line out="" rc=0
  while IFS= read -r -t 2 line; do out="$out$line
"; done || rc=$?
  # A final line with no trailing newline leaves its content in $line and a
  # non-zero read status; without this, the last byte of a compact JSON payload
  # would be dropped.
  [ -n "${line:-}" ] && out="$out$line"
  printf '%s' "$out"
  return 0
}

resolve_hook_file() {
  local argv1="${1:-}"
  HOOK_FILE=""
  HOOK_INPUT_RAW=""

  # Read stdin only if it is not a TTY and has data available.
  if [ ! -t 0 ]; then
    HOOK_INPUT_RAW="$(hook_slurp_stdin)"   # v26.1 F-22: was `timeout 2 cat`, absent on macOS
  fi

  if [ -n "$HOOK_INPUT_RAW" ]; then
    if command -v jq >/dev/null 2>&1; then
      HOOK_FILE="$(printf '%s' "$HOOK_INPUT_RAW" | jq -r '
        .tool_input.file_path // .tool_input.path // .tool_input.notebook_path // empty
      ' 2>/dev/null || true)"
    fi
    if [ -z "$HOOK_FILE" ] && command -v python3 >/dev/null 2>&1; then
      HOOK_FILE="$(printf '%s' "$HOOK_INPUT_RAW" | python3 -c '
import json,sys
try:
    d = json.load(sys.stdin)
except Exception:
    sys.exit(0)
ti = d.get("tool_input") or {}
print(ti.get("file_path") or ti.get("path") or ti.get("notebook_path") or "")
' 2>/dev/null || true)"
    fi
  fi

  [ -z "$HOOK_FILE" ] && HOOK_FILE="$argv1"
  [ -z "$HOOK_FILE" ] && HOOK_FILE="${CLAUDE_TOOL_FILE:-}"
  [ -z "$HOOK_FILE" ] && HOOK_FILE="${CLAUDE_CHANGED_FILE:-}"
  export HOOK_FILE HOOK_INPUT_RAW
}

# Self-test: `bash .claude/hooks/lib-hook-input.sh --selftest` should print the
# path from a synthetic payload. Run this after any change to hook wiring —
# a hook that silently no-ops is indistinguishable from a hook that passes.
if [ "${1:-}" = "--selftest" ]; then
  echo '{"tool_name":"Write","tool_input":{"file_path":"Demo/UI/FooView.swift"}}' \
    | { resolve_hook_file ""; echo "resolved: '${HOOK_FILE}'"; }
fi

# ═══════════════════════════════════════════════════════════════════════════
# v25.2 — generic field resolver
#
# WHY THIS EXISTS (second time)
# v25.0 built resolve_hook_file() after finding that $CLAUDE_TOOL_FILE is set
# by nothing. It wired the fix into exactly two hooks: post-edit.sh and
# file-changed.sh. Nine other hooks kept reading environment variables that
# Claude Code does not export either:
#
#   context-slice-guard.sh   $CLAUDE_TOOL_NAME / $CLAUDE_TOOL_INPUT
#   pre-tool-use.sh          $CLAUDE_TOOL_NAME / $CLAUDE_TOOL_INPUT
#   skill-usage-tracker.sh   $CLAUDE_TOOL_NAME / $CLAUDE_TOOL_INPUT
#   user-prompt-submit.sh    $CLAUDE_USER_PROMPT
#   notification.sh          $CLAUDE_NOTIFICATION_TYPE / _MESSAGE
#   permission-request.sh    $CLAUDE_PERMISSION_TYPE / _RESOURCE
#   subagent-start.sh        $CLAUDE_SUBAGENT_NAME / _TASK
#   subagent-stop.sh         $CLAUDE_SUBAGENT_NAME / _TASK
#   file-changed.sh          $CLAUDE_CHANGE_TYPE
#
# Consequences that undercut two prior releases: the v24.12 context-slice
# guard had never fired, and the v24.14 skill-usage tracker had never logged
# a line — so skill-usage-report.sh and config-staleness-check.sh's skill
# section were reporting on an empty file. "Measure, don't assert" was itself
# never measured.
#
# The real channel is a JSON object on stdin. Field names per the hooks
# reference: tool_name, tool_input.*, prompt, agent_type, agent_id,
# message, notification_type, permission_*, source, trigger.
#
# USAGE
#   source "$(dirname "${BASH_SOURCE[0]}")/lib-hook-input.sh"
#   hook_read_input                      # reads stdin ONCE into HOOK_INPUT_RAW
#   TOOL_NAME="$(hook_field tool_name)"
#   PROMPT="$(hook_field prompt)"
#   AGENT="$(hook_field agent_type)"
#
# hook_field accepts a dotted path and an optional fallback:
#   hook_field tool_input.file_path
#   hook_field agent_type unknown-agent
#
# IMPORTANT — stdin can only be consumed once, and $(...) runs in a subshell.
# A subshell cannot hand its cache back to the parent, so the FIRST
# $(hook_field ...) would eat stdin and every later call would see nothing.
# Therefore: every hook MUST call `hook_read_input` at top level, once,
# BEFORE the first $(hook_field ...). HOOK_INPUT_RAW is exported, so the
# subshells then all read from the parent's cache. This was caught by
# --selftest-fields; run it after touching this file.
# ═══════════════════════════════════════════════════════════════════════════

HOOK_INPUT_READ=0

hook_read_input() {
  [ "$HOOK_INPUT_READ" = "1" ] && return 0
  HOOK_INPUT_READ=1
  HOOK_INPUT_RAW=""
  if [ ! -t 0 ]; then
    HOOK_INPUT_RAW="$(hook_slurp_stdin)"   # v26.1 F-22: was `timeout 2 cat`, absent on macOS
  fi
  export HOOK_INPUT_RAW HOOK_INPUT_READ
  return 0
}

# hook_field <dotted.path> [fallback]
hook_field() {
  local path="$1" fallback="${2:-}" out=""
  hook_read_input

  if [ -n "${HOOK_INPUT_RAW:-}" ]; then
    if command -v jq >/dev/null 2>&1; then
      out="$(printf '%s' "$HOOK_INPUT_RAW" \
        | jq -r --arg p "$path" '
            reduce ($p | split(".")[]) as $k (.; if type=="object" then .[$k] else null end)
            | if . == null then empty
              elif type=="string" then .
              else tojson end
          ' 2>/dev/null || true)"
    fi
    if [ -z "$out" ] && command -v python3 >/dev/null 2>&1; then
      out="$(printf '%s' "$HOOK_INPUT_RAW" | HOOK_PATH="$path" python3 -c '
import json, os, sys
try:
    d = json.load(sys.stdin)
except Exception:
    sys.exit(0)
cur = d
for k in os.environ.get("HOOK_PATH", "").split("."):
    if isinstance(cur, dict) and k in cur:
        cur = cur[k]
    else:
        sys.exit(0)
if cur is None:
    sys.exit(0)
print(cur if isinstance(cur, str) else json.dumps(cur))
' 2>/dev/null || true)"
    fi
  fi

  # Legacy env fallbacks, so a host that does export these keeps working.
  if [ -z "$out" ]; then
    case "$path" in
      tool_name)              out="${CLAUDE_TOOL_NAME:-}" ;;
      tool_input)             out="${CLAUDE_TOOL_INPUT:-}" ;;
      tool_input.file_path)   out="${CLAUDE_TOOL_FILE:-${CLAUDE_CHANGED_FILE:-}}" ;;
      prompt)                 out="${CLAUDE_USER_PROMPT:-}" ;;
      agent_type)             out="${CLAUDE_SUBAGENT_NAME:-}" ;;
      message)                out="${CLAUDE_NOTIFICATION_MESSAGE:-}" ;;
      notification_type)      out="${CLAUDE_NOTIFICATION_TYPE:-}" ;;
    esac
  fi

  [ -z "$out" ] && out="$fallback"
  printf '%s' "$out"
}

# Self-test for the generic resolver:
#   bash .claude/hooks/lib-hook-input.sh --selftest-fields
if [ "${1:-}" = "--selftest-fields" ]; then
  printf '%s' '{"tool_name":"Write","tool_input":{"file_path":"Demo/UI/FooView.swift"},"prompt":"create a new view","agent_type":"ui-reviewer"}' \
    | {
        hook_read_input   # MUST come first, at top level — see note above
        echo "tool_name            -> '$(hook_field tool_name)'"
        echo "tool_input.file_path -> '$(hook_field tool_input.file_path)'"
        echo "prompt               -> '$(hook_field prompt)'"
        echo "agent_type           -> '$(hook_field agent_type)'"
        echo "missing (fallback)   -> '$(hook_field nope.nothing fallback-ok)'"
        [ "$(hook_field tool_name)" = "Write" ] \
          && [ "$(hook_field tool_input.file_path)" = "Demo/UI/FooView.swift" ] \
          && [ "$(hook_field prompt)" = "create a new view" ] \
          && [ "$(hook_field agent_type)" = "ui-reviewer" ] \
          && [ "$(hook_field nope.nothing fallback-ok)" = "fallback-ok" ] \
          && echo "SELFTEST: PASS" || { echo "SELFTEST: FAIL"; exit 1; }
      }
fi
