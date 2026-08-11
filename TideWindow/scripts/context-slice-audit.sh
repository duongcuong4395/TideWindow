#!/bin/bash
# context-slice-audit.sh — iOS Claude Code Framework v26.7 (new)
# Standalone integrity check for the Context Slicing architecture.
# Usage: bash scripts/context-slice-audit.sh
# Exit code: 0 = pass, 1 = drift/missing slices found
#
# Meaningful even before any Swift code exists (right after /init-prd), so
# it's kept separate from ci-checks.sh (which assumes an Xcode project) —
# but ci-checks.sh calls it too when PROGRESS.md is present, per the "run
# it in both places" pattern already used for security-scan.sh vs
# ci-checks.sh in this framework.
#
# Three checks, all evidence-based (reads real files, no assumptions):
#   1. Pending-verification ledger is empty (scripts/lib/prd-slice-diff.sh) —
#      i.e. every PRD change flagged since the last resolution was actually
#      followed by a slice regeneration.
#   2. Every slice path listed in PROJECT_CONTEXT.md's index table exists
#      on disk (catches STEP 3 generation failures or accidental deletion).
#   3. Every non-"-" Context column value in PROGRESS.md's task tables
#      points at a file that exists (catches typos/drift between the two
#      files — they're written by different STEPs of /init-prd and can
#      diverge).

set -uo pipefail

RED='\033[0;31m'
YELLOW='\033[1;33m'
GREEN='\033[0;32m'
BLUE='\033[0;34m'
NC='\033[0m'

FAILURES=0
WARNINGS=0
pass() { echo -e "${GREEN}✅ $1${NC}"; }
fail() { echo -e "${RED}❌ $1${NC}"; FAILURES=$((FAILURES + 1)); }
warn() { echo -e "${YELLOW}⚠️  $1${NC}"; WARNINGS=$((WARNINGS + 1)); }
header() { echo -e "\n${BLUE}━━━ $1 ━━━${NC}"; }

if [ ! -d ".claude/context" ]; then
  echo "ℹ️  No .claude/context/ directory — project predates v24.10 Context Slicing, or /init-prd hasn't run yet. Nothing to audit."
  exit 0
fi

header "1. Pending-verification ledger"
if [ -f "scripts/lib/prd-slice-diff.sh" ]; then
  source scripts/lib/prd-slice-diff.sh
  if report_pending; then
    pass "No unresolved PRD-change advisories"
  else
    fail "Unresolved PRD-change advisories above — regenerate the listed slice(s), or if they're already current, the ledger entry is stale (rare — check .claude/context/.prd-snapshot/pending-verification.log manually)"
  fi
else
  warn "scripts/lib/prd-slice-diff.sh not found — skipping ledger check"
fi

header "2. PROJECT_CONTEXT.md index vs disk"
if [ -f "PROJECT_CONTEXT.md" ]; then
  MISSING=0
  # Every ".claude/context/...md" token in the index table
  while IFS= read -r ref; do
    [ -z "$ref" ] && continue
    if [[ "$ref" == *"*"* ]]; then
      # glob entry (e.g. features/*.md) — pass if the directory has ≥1 match
      dir=$(dirname "$ref")
      if ! ls "$dir"/*.md >/dev/null 2>&1; then
        fail "PROJECT_CONTEXT.md references ${ref} but ${dir}/ has no .md files"
        MISSING=$((MISSING + 1))
      fi
    elif [ ! -f "$ref" ]; then
      fail "PROJECT_CONTEXT.md references ${ref} but it does not exist"
      MISSING=$((MISSING + 1))
    fi
  done < <(grep -oE '\.claude/context/[a-zA-Z0-9_/*.-]+\.md' PROJECT_CONTEXT.md | sort -u)
  [ "$MISSING" -eq 0 ] && pass "All PROJECT_CONTEXT.md slice references exist on disk"
else
  warn "PROJECT_CONTEXT.md not found — run /init-prd first"
fi

header "3. PROGRESS.md Context column vs disk"
if [ -f "PROGRESS.md" ]; then
  MISSING=0
  CHECKED=0
  while IFS= read -r ref; do
    [ -z "$ref" ] && continue
    CHECKED=$((CHECKED + 1))
    if [ ! -f ".claude/${ref}" ]; then
      fail "PROGRESS.md Context column references ${ref} but .claude/${ref} does not exist"
      MISSING=$((MISSING + 1))
    fi
  done < <(grep -oE 'context/[a-zA-Z0-9_/-]+\.md' PROGRESS.md | sort -u)
  if [ "$CHECKED" -eq 0 ]; then
    warn "No Context column entries found in PROGRESS.md — either a pre-v24.10 project, or /init-prd STEP 4 hasn't populated Phase 4 yet"
  elif [ "$MISSING" -eq 0 ]; then
    pass "All ${CHECKED} PROGRESS.md Context references exist on disk"
  fi
else
  warn "PROGRESS.md not found — run /init-prd first"
fi

header "Summary"
echo ""
if [ "$FAILURES" -eq 0 ] && [ "$WARNINGS" -eq 0 ]; then
  echo -e "${GREEN}🎉 Context Slicing is in sync — index, ledger, and task references all match disk.${NC}"
  exit 0
elif [ "$FAILURES" -eq 0 ]; then
  echo -e "${YELLOW}✅ No failures · $WARNINGS warning(s) to review${NC}"
  exit 0
else
  echo -e "${RED}🚫 $FAILURES failure(s) · $WARNINGS warning(s)${NC}"
  echo -e "${RED}   Context slices are out of sync with the PRD or with PROGRESS.md — fix before continuing /go.${NC}"
  exit 1
fi
