#!/bin/bash
# design-vocabulary-check.sh — FW-GATE-19 enforcement (v26.2, P2-10, NEW)
# ═══════════════════════════════════════════════════════════════════════════
# WHY THIS EXISTS
#
# FW-19 is the framework's only GENERATIVE gate: Phase 3.5 builds two compiling
# compositions per screen, renders them, dispatches @ui-reviewer against
# .claude/gates/prompts/vocabulary-lock.md, and emits
# `.claude/context/design-vocabulary.md` — the contract Phase 4 obeys.
#
# `grep -rn design-vocabulary scripts/` returned ZERO. The binding output of the
# one gate that can produce a distinctive app was asserted by registry prose and
# read by three gate prompts, and verified by nothing. Meanwhile its sibling
# artifact, design-direction.md, has had design-direction-check.sh since v25.0.
#
# So the framework could tell you a mood board was a mood board, and could not
# tell you whether the document that actually governs every screen existed, was
# filled in, or was a copy of the template.
#
# This file is deliberately design-direction-check.sh's structure: same fail/pass
# helpers, same placeholder scan, same "counted rows, not keywords" shape. The
# two documents are checked the same way because they fail the same way.
#
# WHAT MAKES THIS DOCUMENT REAL (PHASE_3.5.md TASK_3.5.4)
#   FALSIFIABLE  you can look at a render and say the rule was broken
#   CARRIES      2-4 portable decisions per screen, from the winning composition
#   REJECTED     every losing decision, verbatim, so it cannot creep back
#
# Usage:  bash scripts/design-vocabulary-check.sh [<doc>]
# Exit :  0 PASS · 1 FAIL · 78 INCONCLUSIVE (Phase 3.5 has not run — no
#         simulator host, so no renders, so no verdicts. Never a PASS.)
# ═══════════════════════════════════════════════════════════════════════════

set -uo pipefail

DOC="${1:-.claude/context/design-vocabulary.md}"
RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; NC='\033[0m'
FAILS=0
fail() { printf "${RED}❌ %s${NC}\n" "$1"; FAILS=$((FAILS+1)); }
pass() { printf "${GREEN}✅ %s${NC}\n" "$1"; }
warn() { printf "${YELLOW}⚠️  %s${NC}\n" "$1"; }

echo "━━━ FW-GATE-19: Visual Language Locked ━━━"

# ── 0. Absent is INCONCLUSIVE, not FAIL ─────────────────────────────────────
# Phase 3.5 needs a simulator to render the alternatives it decides between.
# On a host without one the phase records INCONCLUSIVE and Phase 4 proceeds on
# the direction alone (CLAUDE.md, Phase 3.5 completion criteria). Reporting that
# as FAIL would make every CI box without Xcode look like a design failure —
# the v26.1 F-07 mistake, in a new gate.
if [ ! -f "$DOC" ]; then
  printf "${YELLOW}⊘ INCONCLUSIVE: no %s${NC}\n" "$DOC"
  echo "   Phase 3.5 (TASK_3.5.4) emits this file from the rendered alternatives."
  echo "   If Phase 3.5 ran and recorded INCONCLUSIVE for want of a simulator,"
  echo "   that is the correct state and Phase 4 proceeds on design-direction.md."
  echo "   This is NOT a pass. Record it as INCONCLUSIVE in CHECKPOINT.md."
  exit 78
fi

# ── 1. Required sections (TASK_3.5.4's structure) ───────────────────────────
for H in "Composition" "Depth & grouping" "Density" "Type & emphasis" \
         "Motion" "Empty & sparse" "Rejected" "Provenance"; do
  if grep -qiF "## $H" "$DOC"; then pass "section present: $H"
  else fail "missing required section: ## $H"; fi
done

# ── 2. No placeholders left ─────────────────────────────────────────────────
# Same scan design-direction-check.sh uses. TASK_3.5.4's structure block ships
# `[e.g. "One dominant element per screen…"]` as illustration; a document that
# still contains those is the template, pasted.
PH=$(grep -cE '\[placeholder\]|\[TODO|\[fill|\[e\.g\.|\[N\]pt|\[name\]|\[which |\[every |\[screen ' "$DOC" || true)
if [ "${PH:-0}" -gt 0 ]; then
  fail "$PH unfilled placeholder(s) — the TASK_3.5.4 template was copied, not completed"
  grep -nE '\[placeholder\]|\[TODO|\[fill|\[e\.g\.|\[N\]pt|\[name\]|\[which |\[every |\[screen ' "$DOC" | head -4
else pass "no unfilled placeholders"; fi

# ── 3. Rules must be FALSIFIABLE, not adjectives ────────────────────────────
# The vocabulary-lock rubric bans exactly these as verdicts ("never 'cleaner',
# 'more modern', 'better balanced' — those are restatements of preference").
# A rule you cannot break is not a rule; "generous spacing" cannot be violated.
VAGUE=""
for w in cleaner modern clean sleek generous balanced tasteful elegant premium beautiful polished; do
  grep -qiw "$w" "$DOC" && VAGUE="$VAGUE $w"
done
if [ -n "$VAGUE" ]; then
  fail "non-falsifiable word(s) in the vocabulary:$VAGUE"
  echo "   TASK_3.5.4 requires every rule to be FALSIFIABLE — you can look at a"
  echo "   render and say it was broken. 'Generous spacing' cannot be broken."
  echo "   Give the pt value, the token, or the modifier instead."
else pass "no non-falsifiable adjectives"; fi

# ── 4. Density must carry measured numbers ──────────────────────────────────
# "measured off the winning render, not chosen from the direction's adjective."
# Numbers are what make this section survive contact with a Phase 4 author.
DENS=$(awk '/^## *[Dd]ensity/{f=1;next} /^## /{f=0} f' "$DOC" | grep -cE '[0-9]+ *(pt|px)' || true)
if [ "${DENS:-0}" -lt 2 ]; then
  fail "Density has ${DENS:-0} measured pt value(s), need >=2 (rowHeight · sectionGap · margin)"
else pass "Density carries $DENS measured pt value(s)"; fi

# ── 5. Motion must name real AppMotion presets ──────────────────────────────
# "which AppMotion preset each interaction class uses, decided once here."
# A Motion section that names no preset has decided nothing, and FW-14 has
# nothing to fail a screen against.
MOT=$(awk '/^## *[Mm]otion/{f=1;next} /^## /{f=0} f' "$DOC" | grep -cE 'AppMotion\.|AppSpring\.|AppDuration\.' || true)
if [ "${MOT:-0}" -lt 1 ]; then
  fail "Motion names no AppMotion/AppSpring/AppDuration token — nothing was decided"
  echo "   Phase 4 resolves motion against this section first. Empty here means"
  echo "   every screen re-decides, which is the drift Phase 3.5 exists to stop."
else pass "Motion names $MOT motion token(s)"; fi

# ── 6. REJECTED — the highest-value section, per TASK_3.5.4 ─────────────────
# "This section is the highest-value part of the file: it is what a reviewer and
# the FW-13/FW-14 prompt-hooks can fail a screen against." A vocabulary that
# rejects nothing constrains nothing — the same test design-direction-check.sh
# applies to the Reference Set.
# Counted like design-direction-check.sh section 5: bullets, ordered items and
# table data rows, with the header row discounted and empty / bare `[ ]` cells
# ignored, so a pasted template cannot score.
REJ=$(awk '
  /^## *[Rr]ejected/ {f=1; next}
  /^## /             {f=0}
  !f                 {next}
  /^[[:space:]]*\|[[:space:]:|-]+\|[[:space:]]*$/ { if (prev) { n--; prev=0 } next }
  /^[[:space:]]*\|/ {
      cells=split($0,c,"|"); best=""
      for (i=2;i<=cells;i++) { g=c[i]
          gsub(/^[[:space:]]+|[[:space:]]+$/,"",g)
          if (length(g) > length(best)) best=g }
      if (best ~ /^\[?[[:space:]]*\]?$/) { prev=0; next }
      n++; prev=1; next }
  /^[[:space:]]*([-*]|[0-9]+\.)[[:space:]]+[^[:space:]]/ {
      g=$0; sub(/^[[:space:]]*([-*]|[0-9]+\.)[[:space:]]+/,"",g)
      if (g ~ /^\[?[[:space:]]*\]?$/) { prev=0; next }
      n++; prev=0; next }
  {prev=0}
  END {print n+0}
' "$DOC")
if [ "${REJ:-0}" -lt 1 ]; then
  fail "Rejected has ${REJ:-0} entries — a vocabulary that rejects nothing constrains nothing"
  echo "   TASK_3.5.3 requires a REJECTED line per screen, recorded verbatim so a"
  echo "   later refactor cannot silently reintroduce the losing composition."
else pass "Rejected records $REJ losing decision(s)"; fi

# ── 7. Provenance — screen → winner, so a disagreement can find the evidence ─
PROV=$(awk '/^## *[Pp]rovenance/{f=1;next} /^## /{f=0} f' "$DOC" \
       | grep -ciE '(A|B)\b.*(win|→|->)|(win|→|->).*(A|B)\b' || true)
if [ "${PROV:-0}" -lt 1 ]; then
  warn "Provenance names no screen → winner pair — a later disagreement cannot find the renders"
else pass "Provenance: $PROV screen→winner record(s)"; fi

# ── 8. CARRIES must be portable ─────────────────────────────────────────────
# "CARRIES items must be portable. 'The hero image is 240pt' is not portable."
# Cheapest mechanical proxy: the rules must not be about one named prototype
# screen only. A vocabulary scoped to the three screens it was derived from
# governs nothing on screen four.
TOTAL_RULES=$(grep -cE '^[[:space:]]*[-*][[:space:]]+[^[:space:]]' "$DOC" || true)
if [ "${TOTAL_RULES:-0}" -lt 6 ]; then
  fail "only ${TOTAL_RULES:-0} rule bullet(s) in total, need >=6 (2-4 CARRIES per prototyped screen)"
else pass "$TOTAL_RULES rules recorded"; fi

echo ""
if [ "$FAILS" -eq 0 ]; then
  printf "${GREEN}✅ FW-GATE-19 PASSED — design-vocabulary.md is a contract. Phase 4 may proceed.${NC}\n"; exit 0
else
  printf "${RED}🚫 FW-GATE-19 FAILED — %s issue(s). Phase 4 would inherit a vocabulary that decides nothing.${NC}\n" "$FAILS"; exit 1
fi
