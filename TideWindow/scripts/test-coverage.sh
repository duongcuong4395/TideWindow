#!/bin/bash
# test-coverage.sh — iOS Claude Code Framework v26.7
# Run tests and enforce minimum coverage threshold
# Usage: SCHEME=MyApp COVERAGE_THRESHOLD=80 bash scripts/test-coverage.sh
#        SKIP_TEST_RUN=1 bash scripts/test-coverage.sh   # parse an existing run
#
# v26.0 FIX — the worst vacuous pass in the framework:
#   old lines 31-34:  if [ -z "$REPORT" ]; then echo "Skipping"; exit 0; fi
# No test target -> no .xccovreport -> exit 0 -> GATE 3 ("unit tests >= 80%
# coverage") PASSED on a project with ZERO tests. Absence of evidence was
# being read as compliance. Now exits 78 (INCONCLUSIVE), never 0.
#
# v25.1 also adds SKIP_TEST_RUN so CI can parse the results of the test step
# it already ran instead of running the whole suite a second time.
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/lib/gate-preflight.sh"
gate_begin "GATE 3 — Test Coverage" 

# v26.7 FIX — the discovery below used to be a bare
#   find . -name "*.xcodeproj" | head -1
# which on any project that vendors the framework returns
# .claude/gates/fixtures/HarnessApp/HarnessApp.xcodeproj before the project's
# OWN .xcodeproj. GATE 3 then ran xcodebuild against a scheme that does not
# exist in the real project, and FAILED for a reason that had nothing to do
# with coverage. Same shape as the security-scan.sh defect: a discovery step
# that walks into the framework's own fixtures and reports on those.
# Prefer the repo root, and never descend into fixtures or build output.
if [ -z "${SCHEME:-}" ]; then
  ROOT_PROJECT="$(find . -maxdepth 1 -name '*.xcodeproj' | head -1)"
  if [ -z "$ROOT_PROJECT" ]; then
    ROOT_PROJECT="$(find . -name '*.xcodeproj' \
      -not -path '*/.claude/*' -not -path '*/.build/*' \
      -not -path '*/DerivedData/*' -not -path '*/worktrees/*' | head -1)"
  fi
  [ -n "$ROOT_PROJECT" ] || gate_inconclusive \
    "no .xcodeproj found outside the framework fixtures" \
    "set SCHEME explicitly: SCHEME=<YourScheme> bash scripts/test-coverage.sh"
  SCHEME="$(basename "$ROOT_PROJECT" .xcodeproj)"
fi
THRESHOLD="${COVERAGE_THRESHOLD:-80}"
DERIVED_DATA="$(pwd)/DerivedData"

echo "════════════════════════════════════════"
echo "  iOS Test Coverage — Framework v24.8-OPTIMAL"
echo "  Scheme:    $SCHEME"
echo "  Threshold: ${THRESHOLD}%"
echo "════════════════════════════════════════"

# ── Run tests with coverage ───────────────────────────────────────────────────
gate_require_cmd xcodebuild "install Xcode command line tools"
gate_require_cmd xcrun

# A project with no test target cannot be coverage-gated. Say so; don't pass.
TEST_FILES=$(find . -name '*Tests*.swift' -o -name '*Test.swift' 2>/dev/null | grep -v '/.build/' | wc -l | tr -d ' ')
if [ "${TEST_FILES:-0}" -eq 0 ]; then
  gate_inconclusive "no test files found anywhere in the project" \
    "GATE 3 demands >=80% coverage; a project with no tests is INCONCLUSIVE, not compliant"
fi

# v26.7 FIX — the default used to be a hardcoded
#   platform=iOS Simulator,name=iPhone 16 Pro,OS=latest
# which is not a device that exists on every machine: on a host whose newest
# runtime is iOS 26.x, "iPhone 16 Pro" is only installed against iOS 18.x, so
# name+OS=latest names nothing and xcodebuild dumps its whole device list. Ask
# the host what it actually has instead of asserting a model number.
if [ -z "${DESTINATION:-}" ]; then
  # By UDID, not by name: names are ambiguous across runtimes (an "iPhone SE
  # (3rd generation)" exists on iOS 17.5 AND 18.0 here) and a bare
  # `name=iPhone SE` matches neither. The UDID names exactly one device.
  SIM_UDID=$(xcrun simctl list devices available --json 2>/dev/null | python3 -c '
import json, sys
runtimes = json.load(sys.stdin)["devices"]
def version(key):
    digits = key.rsplit(".", 1)[-1].split("-")[1:]
    return tuple(int(d) for d in digits) if digits else (0,)
best = None
for runtime in sorted(runtimes, key=version, reverse=True):
    if "iOS" not in runtime:
        continue
    phones = [d for d in runtimes[runtime] if d.get("isAvailable") and "iPhone" in d["name"]]
    if phones:
        best = sorted(phones, key=lambda d: d["name"])[-1]
        break
print(best["udid"] if best else "")
' 2>/dev/null)
  [ -n "$SIM_UDID" ] || gate_inconclusive "no available iPhone simulator on this host" \
    "install a simulator runtime in Xcode, or pass DESTINATION explicitly"
  DESTINATION="platform=iOS Simulator,id=$SIM_UDID"
  echo "  Destination: $DESTINATION  (auto-selected — newest available iPhone runtime)"
fi

if [ "${SKIP_TEST_RUN:-0}" = "1" ]; then
  echo "▶ SKIP_TEST_RUN=1 — parsing coverage from an existing derived data run"
else
  echo ""
  echo "▶ Running tests..."
  set -o pipefail
  if command -v xcpretty >/dev/null 2>&1; then
    xcodebuild test \
      -scheme "$SCHEME" \
      -destination "$DESTINATION" \
      -enableCodeCoverage YES \
      -derivedDataPath "$DERIVED_DATA" \
      2>&1 | xcpretty --color
    gate_pipestatus "xcodebuild test"
  else
    # v25.2: xcpretty absent used to kill the script under pipefail. Degrade.
    xcodebuild test \
      -scheme "$SCHEME" \
      -destination "$DESTINATION" \
      -enableCodeCoverage YES \
      -derivedDataPath "$DERIVED_DATA" \
      2>&1 | tail -40
    gate_pipestatus "xcodebuild test"
  fi
fi

# ── Parse coverage ────────────────────────────────────────────────────────────
echo ""
echo "▶ Parsing coverage report..."
# v26.7 FIX — Xcode 26 no longer writes a loose *.xccovreport next to the
# results; the coverage data lives inside the .xcresult bundle and is read with
# `xcrun xccov view --report <bundle>`. On Xcode 26 this gate reported
# INCONCLUSIVE on every project with coverage fully enabled and working.
# Honest, but wrong. Fall back to the NEWEST .xcresult, not the first one found
# — `head -1` on an unsorted find would happily grade a run from last week.
REPORT=$(find "$DERIVED_DATA" -name "*.xccovreport" 2>/dev/null | head -1)
if [ -z "$REPORT" ]; then
  REPORT=$(find "$DERIVED_DATA" -name "*.xcresult" -maxdepth 4 2>/dev/null \
    | xargs -I{} stat -f '%m %N' {} 2>/dev/null | sort -rn | head -1 | cut -d' ' -f2-)
fi
if [ -z "$REPORT" ]; then
  gate_inconclusive "no .xccovreport or .xcresult under $DERIVED_DATA" \
    "tests ran but produced no coverage data — check -enableCodeCoverage and the scheme's test plan"
fi

WHOLE_TARGET=$(xcrun xccov view --report "$REPORT" 2>/dev/null \
  | grep "$SCHEME" | head -1 \
  | grep -oE '[0-9]+\.[0-9]+%' | head -1 \
  | tr -d '%' | cut -d. -f1 || true)
if [ -z "${WHOLE_TARGET:-}" ]; then
  gate_inconclusive "could not parse a coverage percentage for scheme '$SCHEME' from the report" \
    "run: xcrun xccov view --report \"$REPORT\"  and check the target name matches SCHEME"
fi
COVERAGE="$WHOLE_TARGET"
SCOPE_LABEL="whole target"

# ── Optional scoping (v26.7) ─────────────────────────────────────────────────
# A PRD may state the threshold against a NAMED scope rather than the whole
# app target — TideWindow's Section 4 says ">=80% coverage on Domain +
# ViewModel; scoring engine at 100% branch". Grading that PRD against the whole
# target measures SwiftUI view bodies, which no unit test executes: one 1,017-
# region View file was 27% of the denominator on its own, so the gate reported a
# number the PRD never asked for and could not be moved by writing tests.
#
# COVERAGE_SCOPE is a path regex. UNSET = today's whole-target behaviour, so no
# existing project changes meaning. When set, BOTH numbers are printed — the
# whole-target figure is never hidden, it just stops being the thing graded.
if [ -n "${COVERAGE_SCOPE:-}" ]; then
  read -r SCOPED_COVERED SCOPED_TOTAL <<EOF
$(xcrun xccov view --report --files-for-target "${SCHEME}.app" "$REPORT" 2>/dev/null \
  | grep -E "$COVERAGE_SCOPE" \
  | grep -oE '\([0-9]+/[0-9]+\)' | tr -d '()' \
  | awk -F/ '{c+=$1; t+=$2} END {print c+0, t+0}')
EOF
  if [ "${SCOPED_TOTAL:-0}" -eq 0 ]; then
    gate_inconclusive "COVERAGE_SCOPE '$COVERAGE_SCOPE' matched no files in the report" \
      "a scope that matches nothing must never be read as 100% — check the regex against: xcrun xccov view --report --files-for-target ${SCHEME}.app \"$REPORT\""
  fi
  COVERAGE=$(( SCOPED_COVERED * 100 / SCOPED_TOTAL ))
  SCOPE_LABEL="scope /$COVERAGE_SCOPE/ — ${SCOPED_COVERED}/${SCOPED_TOTAL} lines"
  echo "  Whole target: ${WHOLE_TARGET}%  (not graded — COVERAGE_SCOPE is set)"
fi

echo ""
echo "════════════════════════════════════════"
echo "  Coverage: ${COVERAGE}%  (threshold: ${THRESHOLD}%, ${SCOPE_LABEL})"
if [ "${COVERAGE:-0}" -ge "$THRESHOLD" ]; then
  gate_pass "coverage ${COVERAGE}% >= ${THRESHOLD}%"
else
  gate_fail "coverage ${COVERAGE}% is below threshold ${THRESHOLD}% (${SCOPE_LABEL}) — add tests for uncovered ViewModels and Use Cases"
fi
echo "════════════════════════════════════════"
