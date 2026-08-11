#!/bin/bash
# gate-preflight.sh — v25.2, NEW
# ═══════════════════════════════════════════════════════════════════════════
# THE BUG CLASS THIS RETIRES
#
# Every gate in this framework had two outcomes: PASS and FAIL. It needed
# three. The missing one — COULD NOT EVALUATE — was silently collapsing into
# PASS, in at least five places:
#
#   1. quality-gates.md GATE 4/11/12  grepped Sources/, a dir TASK_3.2 never
#                                     creates → 0 matches → "Pass: Zero" ✅
#   2. test-coverage.sh:31            no .xccovreport → exit 0. A project with
#                                     ZERO tests passed the 80% coverage gate.
#   3. ios-ci.yml                     xcodebuild | xcpretty → xcpretty's exit
#                                     code wins → failing tests, green CI
#   4. quality-gates.md GATE 9        swift build with no Package.swift
#   5. security-scan.sh               looked for Release-iphonesimulator that
#                                     CI never builds
#
# Source this file at the top of any gate. Use gate_require_* to assert the
# preconditions, then run the check. If a precondition fails, the gate exits
# with GATE_INCONCLUSIVE (78) — never 0.
#
#   source "$(dirname "$0")/lib/gate-preflight.sh"
#   gate_begin "GATE 3 — Test Coverage"
#   gate_require_files "$APP_DIR" "*.swift" 1
#   gate_require_cmd xcodebuild
#   ...
#   gate_pass "coverage 84% >= 80%"
#
# Exit codes:  0 = PASS   1 = FAIL   78 = INCONCLUSIVE (precondition unmet)
# 78 is EX_CONFIG from sysexits.h — "configuration error", which is exactly
# what an unevaluatable gate is. CI must treat 78 as failure, never success.
# ═══════════════════════════════════════════════════════════════════════════

GATE_INCONCLUSIVE=78
_GATE_NAME="${_GATE_NAME:-gate}"

_g_red='\033[0;31m'; _g_grn='\033[0;32m'; _g_yel='\033[1;33m'; _g_blu='\033[0;34m'; _g_nc='\033[0m'

gate_begin() {
  _GATE_NAME="$1"
  printf "${_g_blu}━━━ %s ━━━${_g_nc}\n" "$_GATE_NAME"
}

gate_inconclusive() {
  printf "${_g_yel}⊘ INCONCLUSIVE — %s${_g_nc}\n" "$_GATE_NAME"
  printf "${_g_yel}  reason: %s${_g_nc}\n" "$1"
  [ -n "${2:-}" ] && printf "  fix: %s\n" "$2"
  echo "  This is NOT a pass. Record it as INCONCLUSIVE in CHECKPOINT.md."
  exit "$GATE_INCONCLUSIVE"
}

gate_pass() { printf "${_g_grn}✅ PASS — %s: %s${_g_nc}\n" "$_GATE_NAME" "${1:-}"; exit 0; }
gate_fail() { printf "${_g_red}❌ FAIL — %s: %s${_g_nc}\n" "$_GATE_NAME" "${1:-}"; exit 1; }

# ── Preconditions ───────────────────────────────────────────────────────────

# gate_require_cmd <command> [install hint]
gate_require_cmd() {
  command -v "$1" >/dev/null 2>&1 || \
    gate_inconclusive "required tool '$1' not on PATH" "${2:-install $1}"
}

# gate_require_dir <path>
gate_require_dir() {
  [ -d "$1" ] || gate_inconclusive "directory '$1' does not exist" \
    "a gate that scans a non-existent path matches nothing and looks green"
}

# gate_require_file <path> [hint]
gate_require_file() {
  [ -f "$1" ] || gate_inconclusive "file '$1' does not exist" "${2:-}"
}

# gate_require_files <dir> <glob> <min-count>
# The core guard: refuse to report on an empty scan set.
gate_require_files() {
  local dir="$1" pat="$2" min="${3:-1}" n
  [ -d "$dir" ] || gate_inconclusive "scan root '$dir' does not exist" \
    "set APP_DIR to the directory containing your Swift sources"
  n=$(find "$dir" -name "$pat" -not -path '*/.build/*' -not -path '*/DerivedData/*' 2>/dev/null | wc -l | tr -d ' ')
  if [ "${n:-0}" -lt "$min" ]; then
    gate_inconclusive "found $n file(s) matching '$pat' under '$dir', need >= $min" \
      "zero matches from an unscanned tree is not compliance"
  fi
  printf "  scope: %s file(s) matching %s under %s\n" "$n" "$pat" "$dir"
}

# gate_resolve_app_dir — canonical APP_DIR resolution, used everywhere
gate_resolve_app_dir() {
  if [ -z "${APP_DIR:-}" ]; then
    APP_DIR="$(find . -name '*.xcodeproj' -maxdepth 3 2>/dev/null | head -1 | xargs -r dirname)"
  fi
  APP_DIR="${APP_DIR:-.}"
  export APP_DIR
}

# gate_pipestatus <description> — use after a pipeline whose FIRST command matters
#   xcodebuild test ... | xcpretty
#   gate_pipestatus "xcodebuild test"
# Without this, xcpretty's exit code masks xcodebuild's. This is exactly how
# ios-ci.yml reported green on failing test suites.
gate_pipestatus() {
  local rc="${PIPESTATUS[0]}"
  [ "$rc" -eq 0 ] || gate_fail "$1 exited $rc (pipeline tail masked it)"
}
