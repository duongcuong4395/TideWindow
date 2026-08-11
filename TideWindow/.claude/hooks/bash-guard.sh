#!/bin/bash
# bash-guard.sh — PreToolUse(Bash) boundary · v25.1, NEW
# ═══════════════════════════════════════════════════════════════════════════
# WHY THE OLD DENY LIST BOUGHT NOTHING
#
# settings.json denied four LITERAL strings:
#     Bash(rm -rf /)  Bash(sudo *)  Bash(curl * | bash)  Bash(wget * | sh)
# while allowing, with wildcards:
#     Bash(python3 *)  Bash(sed *)  Bash(awk *)  Bash(chmod *)  Bash(open *)
#
# `python3 -c "import os; os.system('...')"` subsumes all four deny rules.
# `open *` launches arbitrary apps and URL schemes on macOS. The config read
# as defense-in-depth and provided none.
#
# An autonomous iOS build agent genuinely needs a broad allow-list — the fix
# is not to lock it down, it is to stop pretending. This hook inspects the
# ACTUAL command string (which prefix matching cannot) and blocks the small
# set of operations that are never part of an iOS build.
#
# Exit 2 = block the tool call and return the message to Claude.
# Exit 0 = allow.
# ═══════════════════════════════════════════════════════════════════════════
set -uo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# v26.1 (F-22): was `timeout 2 cat 2>/dev/null || true`. macOS ships no
# `timeout` binary, so that read returned the empty string, $CMD stayed empty,
# and line 40's deliberate fail-open fired on EVERY invocation — this guard
# returned 0 for `rm -rf /`, `sudo rm -rf /` and everything else it lists.
# Verified before the fix: rc=0, no output, for all three. The fail-open is
# still correct policy for genuinely absent input; it just must not be reached
# because the reader itself is broken. hook_slurp_stdin is the shared portable
# reader (bash `read -t` builtin, no external binary).
if [ -f "$SCRIPT_DIR/lib-hook-input.sh" ]; then
  . "$SCRIPT_DIR/lib-hook-input.sh"
  INPUT="$(hook_slurp_stdin)"
else
  # A security guard must not silently disappear because a library moved.
  echo "🛑 bash-guard: $SCRIPT_DIR/lib-hook-input.sh is missing — cannot read the" >&2
  echo "   tool payload, so this guard cannot inspect the command. Refusing." >&2
  exit 2
fi
CMD=""
if [ -n "$INPUT" ]; then
  if command -v jq >/dev/null 2>&1; then
    CMD="$(printf '%s' "$INPUT" | jq -r '.tool_input.command // empty' 2>/dev/null || true)"
  fi
  if [ -z "$CMD" ] && command -v python3 >/dev/null 2>&1; then
    CMD="$(printf '%s' "$INPUT" | python3 -c '
import json,sys
try: d=json.load(sys.stdin)
except Exception: sys.exit(0)
print((d.get("tool_input") or {}).get("command",""))' 2>/dev/null || true)"
  fi
fi
[ -z "$CMD" ] && exit 0   # nothing to inspect — fail open, this is a guard not a gate

block() { echo "🛑 BLOCKED by bash-guard: $1" >&2; echo "   Command: ${CMD:0:160}" >&2; exit 2; }

# ── 1. Destructive filesystem outside the project ──────────────────────────
case "$CMD" in
  *"rm -rf /"*|*"rm -rf ~"*|*"rm -rf \$HOME"*|*"rm -fr /"*)
    block "recursive delete of a filesystem root or home directory" ;;
  *"rm -rf .."*|*"rm -rf ../"*)
    block "recursive delete above the project root" ;;
  *":(){"*|*":|:&"*)
    block "fork bomb pattern" ;;
esac

# ── 2. Privilege escalation ────────────────────────────────────────────────
case "$CMD" in
  sudo\ *|*" sudo "*|*"|sudo "*|doas\ *)
    block "privilege escalation — no iOS build step requires sudo" ;;
esac

# ── 3. Fetch-and-execute (the pattern the old deny list gestured at) ───────
if printf '%s' "$CMD" | grep -qE '(curl|wget)[^|;]*\|[[:space:]]*(bash|sh|zsh|python3?|ruby|perl)'; then
  block "pipe-to-shell from the network"
fi
if printf '%s' "$CMD" | grep -qE '(curl|wget)[^;]*-o[[:space:]]*[^;]*&&[[:space:]]*(bash|sh|chmod \+x)'; then
  block "download-then-execute"
fi

# ── 4. Interpreters used as a shell escape ─────────────────────────────────
# This is the hole the literal deny list left wide open.
if printf '%s' "$CMD" | grep -qE '(python3?|ruby|perl|node)[[:space:]]+-(c|e)[[:space:]]'; then
  if printf '%s' "$CMD" | grep -qE 'os\.system|subprocess|popen|exec[lv]|child_process|`|system\('; then
    block "interpreter one-liner spawning a subshell — bypasses every Bash permission rule"
  fi
fi

# ── 5. Credential exfiltration ─────────────────────────────────────────────
if printf '%s' "$CMD" | grep -qE '(cat|grep|cp|tar|zip)[^;]*(\.ssh/|\.aws/|\.netrc|id_rsa|id_ed25519|Keychain|login\.keychain)'; then
  block "reading SSH keys / AWS credentials / keychain"
fi
if printf '%s' "$CMD" | grep -qE '(security[[:space:]]+(find|dump)-(generic|internet)-password)'; then
  block "macOS keychain password extraction"
fi

# ── 6. Git history destruction ─────────────────────────────────────────────
case "$CMD" in
  *"git push --force"*|*"git push -f"*)
    block "force push — use --force-with-lease, and not from an autonomous loop" ;;
  *"git reset --hard"*)
    # The loop has no rollback of its own; /rollback wraps this safely.
    block "git reset --hard — use /rollback, which stashes and tags first" ;;
  *"filter-branch"*|*"git reflog expire"*|*"git gc --prune=now"*)
    block "history rewrite / reflog destruction — this is the loop's only undo" ;;
esac

# ── 7. Warn (not block) on things that are usually a mistake ───────────────
case "$CMD" in
  *"--no-verify"*)
    echo "ℹ️  bash-guard: --no-verify skips the pre-commit gate (secrets, force-unwraps, compile)." >&2
    echo "   The framework's own automation does this by design; a manual commit probably shouldn't." >&2 ;;
  *"pod install"*|*"carthage "*)
    echo "ℹ️  bash-guard: this project uses SwiftPM via project.yml. Confirm you meant CocoaPods/Carthage." >&2 ;;
esac

exit 0
