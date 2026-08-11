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

SCHEME="${SCHEME:-$(basename "$(find . -name "*.xcodeproj" | head -1)" .xcodeproj)}"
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

DESTINATION="${DESTINATION:-platform=iOS Simulator,name=iPhone 16 Pro,OS=latest}"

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
REPORT=$(find "$DERIVED_DATA" -name "*.xccovreport" 2>/dev/null | head -1)
if [ -z "$REPORT" ]; then
  gate_inconclusive "no .xccovreport under $DERIVED_DATA" \
    "tests ran but produced no coverage data — check -enableCodeCoverage and the scheme's test plan"
fi

COVERAGE=$(xcrun xccov view --report "$REPORT" 2>/dev/null \
  | grep "$SCHEME" | head -1 \
  | grep -oE '[0-9]+\.[0-9]+%' | head -1 \
  | tr -d '%' | cut -d. -f1 || true)
if [ -z "${COVERAGE:-}" ]; then
  gate_inconclusive "could not parse a coverage percentage for scheme '$SCHEME' from the report" \
    "run: xcrun xccov view --report \"$REPORT\"  and check the target name matches SCHEME"
fi

echo ""
echo "════════════════════════════════════════"
echo "  Coverage: ${COVERAGE}%  (threshold: ${THRESHOLD}%)"
if [ "${COVERAGE:-0}" -ge "$THRESHOLD" ]; then
  gate_pass "coverage ${COVERAGE}% >= ${THRESHOLD}%"
else
  gate_fail "coverage ${COVERAGE}% is below threshold ${THRESHOLD}% — add tests for uncovered ViewModels and Use Cases"
fi
echo "════════════════════════════════════════"
