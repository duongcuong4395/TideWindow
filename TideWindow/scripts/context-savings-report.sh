#!/bin/bash
# context-savings-report.sh — iOS Claude Code Framework v26.7 (new)
# Usage: bash scripts/context-savings-report.sh
#
# v24.10/v24.11 justified Context Slicing entirely by architectural
# reasoning ("avoids re-reading the whole PRD") with no instrumentation to
# confirm it in a real project. /go STEP 0.1b now appends one log line per
# slice-load decision to .claude/agent-memory/session-log.md (format below);
# this script tallies those lines into a real read-vs-avoided total.
#
# Expected log line format (written by /go STEP 0.1b):
#   [context-slice] TASK=<id> SLICE=<path|-> ACTION=<read|reuse|skip> SLICE_LINES=<n> PRD_LINES=<n>
#
# Not present in a project until /go has run at least once under v24.12 —
# this reports "no data yet" rather than failing, since older sessions
# never wrote these lines.

LOG=".claude/agent-memory/session-log.md"

# ── v26.2 (P2-12): the denominator is computed, never trusted from the log ───
# /go STEP 0.1b also emits `[workflow-slice] … MONOLITH_LINES=<n>` lines, and
# until v26.2 both go.md and BUILD_WORKFLOW.md instructed it to write the
# LITERAL 1523 — a hand-maintained total that had drifted 409 lines behind the
# actual 1932. So the metric v25.2 added specifically so the Context Slicing
# claim would be measured was computed against a wrong denominator, in the
# direction that flatters the claim.
#
# Any MONOLITH_LINES in a historical log line is now ignored in favour of the
# real figure, so old logs written under the stale constant re-tally correctly.
monolith_lines() {
  if [ -x scripts/gen-slice-index.sh ] || [ -f scripts/gen-slice-index.sh ]; then
    bash scripts/gen-slice-index.sh --total 2>/dev/null && return
  fi
  cat docs/workflow/PHASE_*.md 2>/dev/null | wc -l | tr -d ' '
}
MONOLITH_LINES="$(monolith_lines)"
MONOLITH_LINES="${MONOLITH_LINES:-0}"

if [ ! -f "$LOG" ] || ! grep -qE '^\[(context|workflow)-slice\]' "$LOG" 2>/dev/null; then
  echo "ℹ️  No [context-slice] log lines found in ${LOG} yet."
  echo "   These are written by /go STEP 0.1b starting in v24.12 — run a few"
  echo "   /go sessions, then re-run this report."
  exit 0
fi

TOTAL_EVENTS=0
READ_EVENTS=0
REUSE_EVENTS=0
SLICE_LINES_SUM=0
PRD_LINES_SUM=0
FULL_READ_EQUIVALENT_SUM=0   # what pre-v24.10 behavior would have cost: PRD_LINES per event

while IFS= read -r line; do
  [ -z "$line" ] && continue
  TOTAL_EVENTS=$((TOTAL_EVENTS + 1))

  action=$(echo "$line" | grep -oE 'ACTION=[a-z]+' | cut -d= -f2)
  slice_lines=$(echo "$line" | grep -oE 'SLICE_LINES=[0-9]+' | cut -d= -f2)
  prd_lines=$(echo "$line" | grep -oE 'PRD_LINES=[0-9]+' | cut -d= -f2)

  slice_lines=${slice_lines:-0}
  prd_lines=${prd_lines:-0}

  case "$action" in
    read) READ_EVENTS=$((READ_EVENTS + 1)); SLICE_LINES_SUM=$((SLICE_LINES_SUM + slice_lines)) ;;
    reuse) REUSE_EVENTS=$((REUSE_EVENTS + 1)) ;;  # reuse = 0 lines actually re-read from disk
  esac
  FULL_READ_EQUIVALENT_SUM=$((FULL_READ_EQUIVALENT_SUM + prd_lines))
done < <(grep '^\[context-slice\]' "$LOG")

echo "📊 Context Slicing — measured savings (from ${LOG})"
echo ""
echo "   Slice-load events logged     : ${TOTAL_EVENTS}"
echo "   — actually read from disk    : ${READ_EVENTS}"
echo "   — reused from session context: ${REUSE_EVENTS}"
echo ""
echo "   Lines actually read (slices) : ${SLICE_LINES_SUM}"
echo "   Lines a pre-v24.10 full-PRD"
echo "   read would have cost, summed : ${FULL_READ_EQUIVALENT_SUM}"
if [ "$FULL_READ_EQUIVALENT_SUM" -gt 0 ]; then
  SAVED=$((FULL_READ_EQUIVALENT_SUM - SLICE_LINES_SUM))
  PCT=$(( SAVED * 100 / FULL_READ_EQUIVALENT_SUM ))
  echo "   Lines avoided                : ${SAVED} (~${PCT}% of the pre-v24.10 baseline)"
fi
echo ""
# ── Workflow-slice half of the ledger (v26.2, P2-12) ────────────────────────
# Same question, different document: what would reading the whole phase spec
# have cost, versus the one slice /go actually read?
WF_EVENTS=0; WF_READ=0; WF_LINES=0
while IFS= read -r line; do
  [ -z "$line" ] && continue
  WF_EVENTS=$((WF_EVENTS + 1))
  a=$(echo "$line" | grep -oE 'ACTION=[a-z]+' | cut -d= -f2)
  sl=$(echo "$line" | grep -oE 'SLICE_LINES=[0-9]+' | cut -d= -f2)
  [ "$a" = "read" ] && { WF_READ=$((WF_READ + 1)); WF_LINES=$((WF_LINES + ${sl:-0})); }
done < <(grep '^\[workflow-slice\]' "$LOG" 2>/dev/null)

if [ "$WF_EVENTS" -gt 0 ]; then
  echo ""
  echo "📐 Workflow slicing — measured against the REAL monolith total"
  echo ""
  echo "   Slice-load events logged     : ${WF_EVENTS}"
  echo "   — actually read from disk    : ${WF_READ}"
  echo "   Slice lines actually read    : ${WF_LINES}"
  echo "   Whole phase spec, computed   : ${MONOLITH_LINES} lines"
  echo "                                  (bash scripts/gen-slice-index.sh --total)"
  WF_FULL=$((WF_READ * MONOLITH_LINES))
  if [ "$WF_FULL" -gt 0 ]; then
    WF_SAVED=$((WF_FULL - WF_LINES))
    WF_PCT=$(( WF_SAVED * 100 / WF_FULL ))
    echo "   Pre-slicing equivalent       : ${WF_FULL} (${WF_READ} × ${MONOLITH_LINES})"
    echo "   Lines avoided                : ${WF_SAVED} (~${WF_PCT}%)"
  fi
  echo ""
  echo "ℹ️  MONOLITH_LINES is recomputed here, not read from the log lines."
  echo "   Until v26.2 /go was instructed to log the literal 1523 against an"
  echo "   actual ${MONOLITH_LINES} — a denominator wrong in the flattering direction."
fi

echo ""
echo "ℹ️  This counts lines, a rough token proxy — not exact token counts. It's"
echo "   still a real, checkable number instead of an architectural claim."
