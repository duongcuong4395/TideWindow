#!/bin/bash
# design-direction-check.sh — FW-GATE-15 enforcement (v25.0, NEW)
# Verifies .claude/context/design-direction.md is a real decision document and
# not a mood board. Exit 0 = gate passes.
set -uo pipefail

DOC="${1:-.claude/context/design-direction.md}"
RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; NC='\033[0m'
FAILS=0
fail() { printf "${RED}❌ %s${NC}\n" "$1"; FAILS=$((FAILS+1)); }
pass() { printf "${GREEN}✅ %s${NC}\n" "$1"; }
warn() { printf "${YELLOW}⚠️  %s${NC}\n" "$1"; }

echo "━━━ FW-GATE-15: Design Direction Locked ━━━"

if [ ! -f "$DOC" ]; then
  fail "No $DOC — Phase 3 is blocked."
  echo "   Fix: run /design-direction (skill: .claude/skills/ui/design-direction/)"
  echo "   This is the artifact that satisfies PRD-G-14. Without it the build"
  echo "   produces checklist compliance, not a designed app."
  exit 1
fi

# ── 1. Required headings ────────────────────────────────────────────────────
for H in "Visual Thesis" "Reference Set" "Type & Density Decision" \
         "Signature Moment" "Anti-Patterns" "HIG Anchors"; do
  if grep -qF "## $H" "$DOC"; then pass "section present: $H"
  else fail "missing required section: ## $H"; fi
done

# ── 2. No placeholders left ─────────────────────────────────────────────────
PH=$(grep -cE '\[placeholder\]|\[TODO|\[fill|\[e\.g\.|\[one\]|\[app\]' "$DOC" || true)
if [ "${PH:-0}" -gt 0 ]; then
  fail "$PH unfilled placeholder(s) — the template was copied, not completed"
  grep -nE '\[placeholder\]|\[TODO|\[fill|\[e\.g\.|\[one\]|\[app\]' "$DOC" | head -4
else pass "no unfilled placeholders"; fi

# ── 3. Visual Thesis must not be an adjective salad ─────────────────────────
THESIS=$(awk '/^## Visual Thesis/{f=1;next} /^## /{f=0} f' "$DOC" | grep -v '^\s*$' | head -3 || true)
if [ -z "$THESIS" ]; then
  fail "Visual Thesis is empty"
else
  BANNED=""
  for w in modern beautiful clean sleek intuitive seamless elegant premium; do
    printf '%s' "$THESIS" | grep -qiw "$w" && BANNED="$BANNED $w"
  done
  if [ -n "$BANNED" ]; then
    fail "Visual Thesis uses banned non-word(s):$BANNED"
    echo "   These describe nothing and are exactly what PRD-G-14 forbids."
    echo "   A thesis needs an opposite. 'Calm, not sparse.' 'In control, not supervised.'"
  else pass "Visual Thesis is substantive"; fi
fi

# ── 4. Reference Set: >=3 refs and >=1 rejection ────────────────────────────
REFROWS=$(awk '/^## Reference Set/{f=1;next} /^## /{f=0} f' "$DOC" | grep -cE '^\|.*\|.*\|' || true)
REFROWS=$(( REFROWS > 2 ? REFROWS - 2 : 0 ))   # discount header + separator
if [ "$REFROWS" -lt 3 ]; then fail "Reference Set has $REFROWS entries, need >=3"
else pass "Reference Set has $REFROWS entries"; fi
if awk '/^## Reference Set/{f=1;next} /^## /{f=0} f' "$DOC" | grep -qi 'REJECT'; then
  pass "Reference Set names a rejected approach"
else warn "No ❌ REJECTED row — a direction that rejects nothing constrains nothing"; fi

# ── 5. Anti-Patterns: >=5, and not restatements of existing gates ───────────
# ── v26.1 (F-11): this counted `^\s*[-*]` only — bullets. ────────────────────
# But `/design-direction` STEP 1b merges PRD Section 0.5.7 into this document,
# and 0.5.7 ships as a TABLE (`| # | Prohibition | Why it's wrong for THIS app |`).
# A direction produced by the PRD-merge path therefore scored 0 and was told
# "need >=5" while displaying six prohibitions on screen. Reproduced: the same
# six prohibitions scored 6/PASS as bullets and 0/FAIL as table rows.
# Counted here: bullets (`-`/`*`), ordered items (`1.`) and table data rows.
# A table's header is the row immediately before its separator, so it is
# discounted by rewinding the count when the separator is seen — no keyword
# list, and it works for several tables in one section. Cells that are empty
# or a bare `[ ]` are the unfilled PRD 0.5.7 template, not prohibitions; without
# that guard this widening would have made a wholesale template copy PASS.
AP=$(awk '
  /^## Anti-Patterns/ {f=1; next}
  /^## /             {f=0}
  !f                 {next}
  /^[[:space:]]*\|[[:space:]:|-]+\|[[:space:]]*$/ {      # table separator row
      if (prev) { n--; prev=0 }                          # ...so the row above it was a header
      next }
  /^[[:space:]]*\|/ {                                    # table data row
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
if [ "${AP:-0}" -lt 5 ]; then
  fail "Anti-Patterns has ${AP:-0} entries, need >=5 — this is the only section with teeth"
  echo "   Counted: '- ' bullets, '1.' items and table data rows. Empty cells and"
  echo "   bare [ ] are the unfilled PRD 0.5.7 template and do not count."
else pass "Anti-Patterns has $AP entries"; fi
DUPE=$(awk '/^## Anti-Patterns/{f=1;next} /^## /{f=0} f' "$DOC" \
       | grep -ciE 'hardcoded (color|font)|force.?unwrap|44 ?pt|accessibilityLabel' || true)
if [ "${DUPE:-0}" -gt 0 ]; then
  warn "$DUPE anti-pattern(s) restate an existing gate (GATE 11/12/UX-3) — say something new instead"
fi

# ── 6. Signature Moment: exactly one ────────────────────────────────────────
SM=$(awk '/^## Signature Moment/{f=1;next} /^## /{f=0} f' "$DOC" | grep -ciE '^\*\*Screen/interaction\*\*|^\*\*Screen' || true)
if [ "${SM:-0}" -gt 1 ]; then
  fail "Signature Moment nominates ${SM} moments — nominate exactly ONE"
elif [ "${SM:-0}" -eq 0 ]; then
  warn "Signature Moment has no **Screen/interaction** line"
else pass "Signature Moment: exactly one"; fi

# ── 7. HIG anchors present and cited ────────────────────────────────────────
HIGN=$(awk '/^## HIG Anchors/{f=1;next} /^## /{f=0} f' "$DOC" | grep -c 'developer.apple.com' || true)
if [ "${HIGN:-0}" -lt 3 ]; then
  if awk '/^## HIG Anchors/{f=1;next} /^## /{f=0} f' "$DOC" | grep -q 'UNVERIFIED'; then
    warn "HIG Anchors marked [UNVERIFIED — no network]; re-run when WebFetch is available"
  else
    fail "HIG Anchors has ${HIGN:-0} cited URLs, need >=3 (or an explicit [UNVERIFIED] marker)"
  fi
else pass "HIG Anchors: $HIGN cited"; fi

echo ""
if [ "$FAILS" -eq 0 ]; then
  printf "${GREEN}✅ FW-GATE-15 PASSED — Phase 3 may proceed.${NC}\n"; exit 0
else
  printf "${RED}🚫 FW-GATE-15 FAILED — %s issue(s). Phase 3 is blocked.${NC}\n" "$FAILS"; exit 1
fi
