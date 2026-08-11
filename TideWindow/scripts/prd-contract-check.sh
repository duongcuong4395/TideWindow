#!/bin/bash
# prd-contract-check.sh — v25.0, NEW
# ═══════════════════════════════════════════════════════════════════════════
# WHY THIS EXISTS
#
# Every "PRD Section N" reference in this framework is a hardcoded integer:
#   init-prd.md:203   "Data models, domain rules (PRD Section 3-4)"
#   init-prd.md:238   "[From PRD Section 13 — per screen: skeleton, appear...]"
#   init-prd.md:291   "[1-2 sentences from PRD Section 5]"
#   feature-algorithm.md:32-35, ux-hig-enforcement.md:172-174, architecture.md:67-68
#
# Against the shipped PRD_iOS_Ultimate template, 7 of 9 of those integers are
# WRONG. Section 3 is "Stakeholders & Team", not Domain Rules. Section 13 is
# the Component Catalog; the Motion Contract is Section 14. Section 5 is User
# Research, not feature descriptions.
#
# The PRD ships a "Section 0.1 Section Number Remapping" table to compensate —
# but NOTHING in the framework tells Claude to read it. Correctness currently
# depends on Claude happening to notice an unreferenced table while skimming.
#
# This script removes the guesswork: it resolves each required content block by
# HEADING TEXT, not by number, and writes a machine-readable map that
# /init-prd STEP 3 reads instead of trusting any hardcoded integer.
#
# Usage:  bash scripts/prd-contract-check.sh <path-to-PRD.md>
# Exit :  0 = every required block located · 1 = one or more unresolvable
# Output: .claude/context/.prd-section-map.md  (the resolved map)
# ═══════════════════════════════════════════════════════════════════════════

set -uo pipefail

PRD="${1:-}"
if [ -z "$PRD" ]; then
  PRD="$(find . docs -maxdepth 2 -name 'PRD*.md' -o -maxdepth 2 -name '*PRD*.md' 2>/dev/null | head -1)"
fi
if [ -z "$PRD" ] || [ ! -f "$PRD" ]; then
  echo "❌ prd-contract-check: no PRD found. Pass the path explicitly."
  exit 1
fi

OUT_DIR=".claude/context"
OUT="$OUT_DIR/.prd-section-map.md"
mkdir -p "$OUT_DIR"

RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; NC='\033[0m'

echo "━━━ PRD Contract Check ━━━"
echo "PRD: $PRD ($(wc -l < "$PRD" | tr -d ' ') lines)"

# ── Required content blocks: slice | regex that must match a heading ────────
# Keyed on words that survive renumbering and template revisions. Order is the
# order they appear in .claude/context/.
read -r -d '' CONTRACT << 'EOC' || true
domain-model|DOMAIN MODEL|Domain rules + entities
domain-model|DATA MODEL|@Model / persistence schema
features|FUNCTIONAL REQUIREMENT|Per-feature descriptions + acceptance criteria
design-system|COMPONENT CATALOG|Reusable component specs
design-system|MOTION LANGUAGE|Animation tokens + emotion contract
design-system|COLOR PALETTE|Color tokens (may live in Section 0.x)
ux-behavior|UX PSYCHOLOG|JTBD, cognitive load, target emotion
ux-behavior|UX & DESIGN REQUIREMENT|Design principles + HIG checklist
interaction|INTERACTION CHOREOGRAPHY|Gestures, transitions, haptics
interaction|NATIVE iOS INTEGRATION|Widgets, share sheet, Spotlight
nfr-security|NON-FUNCTIONAL REQUIREMENT|Performance targets, crash ceiling
nfr-security|ACCESSIBILITY|Accessibility specification
design-direction|PREMIUM AESTHETIC|PRD-G-14 direction (Phase 2M, required in v6.3+)
EOC

MISSING=0
FOUND_ROWS=""

# ── v26.2 (P2-14): is this a pre-v6.3 PRD? ──────────────────────────────────
# Until v26.2 the PREMIUM AESTHETIC row was labelled "(optional — see note)" and
# a missing §0.5 printed "PRD-G-14 is declared in the gate table but has no
# section… This is expected." That was true of v6.2, where Phase 2M was internal
# reasoning the generator discarded. In v6.3 Phase 2M became a WRITTEN
# deliverable — §0.5 — which /init-prd §3.6b slices and /design-direction STEP 1b
# ratifies. It is the one seam the two projects got right, and against a v6.3 PRD
# the reassuring message was simply false.
#
# Required by default; the optional path survives only for a PRD that actually
# identifies as pre-v6.3, so an old document still in flight does not hard-fail.
PRD_GEN_VERSION="$(grep -ohiE 'v6\.[0-9]' "$PRD" | sort -u | tail -1 || true)"
case "$PRD_GEN_VERSION" in
  v6.0|v6.1|v6.2) PREAESTHETIC_OPTIONAL=1 ;;
  *)              PREAESTHETIC_OPTIONAL=0 ;;
esac

while IFS='|' read -r slice pattern desc; do
  [ -z "${slice:-}" ] && continue
  # Search headings only (lines starting with #), case-insensitive
  HIT="$(grep -niE "^#{1,4} .*${pattern}" "$PRD" | head -1 || true)"
  if [ -n "$HIT" ]; then
    LNO="${HIT%%:*}"
    TITLE="$(printf '%s' "$HIT" | cut -d: -f2- | sed 's/^#* *//')"
    FOUND_ROWS="${FOUND_ROWS}| \`${slice}.md\` | ${TITLE} | line ${LNO} | ${desc} |
"
    printf "${GREEN}✅${NC} %-16s → %s (line %s)\n" "$slice" "$TITLE" "$LNO"
  else
    if [ "$slice" = "design-direction" ] && [ "$PREAESTHETIC_OPTIONAL" = "1" ]; then
      printf "${YELLOW}⚠️${NC}  %-16s → no '%s' heading, and this PRD self-identifies as\n" "$slice" "$pattern"
      echo "                     ${PRD_GEN_VERSION} — pre-v6.3, where Phase 2M was internal reasoning the"
      echo "                     generator discarded. /design-direction will author the direction"
      echo "                     from scratch instead of extracting it. Expected for this version;"
      echo "                     regenerate against v6.3+ to get §0.5 as a written deliverable."
    elif [ "$slice" = "design-direction" ]; then
      printf "${RED}❌${NC} %-16s → NO heading matching '%s'\n" "$slice" "$pattern"
      echo "                     v6.3 makes Phase 2M a WRITTEN deliverable (§0.5 Premium Aesthetic"
      echo "                     Direction). /init-prd §3.6b slices it and /design-direction STEP 1b"
      echo "                     ratifies it — that seam is the reason FW-15 can check a decision"
      echo "                     document instead of a mood board. Without §0.5 the direction is"
      echo "                     re-invented downstream and PRD-G-14 has no artifact."
      MISSING=$((MISSING + 1))
    else
      printf "${RED}❌${NC} %-16s → NO heading matching '%s'\n" "$slice" "$pattern"
      MISSING=$((MISSING + 1))
    fi
  fi
done <<< "$CONTRACT"

# ── Unfilled-placeholder scan (v26.2, P2-13) ────────────────────────────────
# Until v26.2 this script validated HEADINGS and never content, so a PRD whose
# §14 was entirely `[response: __ / dampingFraction: __]` and whose §0.3 palette
# was entirely `[e.g. 1B4F8A]` resolved all 13 blocks and exited 0. Confirmed by
# executing it against the shipped, unfilled template.
#
# That matters because /init-prd STEP 1.5 is the CHEAPEST place to catch an
# unfinished PRD. Every later gate — gen-motion-tokens (Phase 3), contrast-check
# (Phase 6), FW-18 (Phase 6.8) — pays a build, a render or a subagent to discover
# the same thing. The regex is the one design-direction-check.sh already uses,
# widened for the two placeholder shapes this template actually ships.
echo ""
echo "━━━ Unfilled Placeholders ━━━"
PLACEHOLDER_RE='\[e\.g\.|\[TODO|\[__|\[placeholder\]|\[fill|\[Add |: __|__ \]'
PH_HITS="$(grep -nE "$PLACEHOLDER_RE" "$PRD" || true)"
PH_COUNT="$(printf '%s' "$PH_HITS" | grep -c . || true)"
if [ "${PH_COUNT:-0}" -gt 0 ]; then
  printf "${RED}❌${NC} %s unfilled placeholder(s) — this PRD is a template, not a specification.\n" "$PH_COUNT"
  printf '%s\n' "$PH_HITS" | head -8 | sed 's/^/     /'
  [ "${PH_COUNT:-0}" -gt 8 ] && echo "     … $((PH_COUNT - 8)) more"
  echo "     Every one of these is a decision nobody made. Downstream they do not"
  echo "     fail loudly — they get interpreted, differently, by each phase that"
  echo "     reads them. Fill them before /init-prd writes the context slices."
  MISSING=$((MISSING + 1))
else
  printf "${GREEN}✅${NC} no unfilled placeholders\n"
fi

# ── Consistency checks on the PRD's own self-description ────────────────────
echo ""
echo ""
echo "━━━ Document Language ━━━"
# ── v26.4 (F-29): the language lock, as a mechanism ──────────────────────────
# The PRD generator carries an absolute "output in English" rule, and carries it
# because a Vietnamese PRD was produced and broke this pipeline: every section
# resolver above matches English heading text. The generator's own fix for that
# (v6.3.1) was to restate the rule more emphatically, in two places instead of
# one. By this framework's invariant, a rule that can only be obeyed is not a
# mechanism — and this is the one script positioned to observe the failure.
#
# Scope is deliberately narrow: SECTION HEADINGS only, and only letters. Body
# prose may legitimately contain non-ASCII — a persona name, a competitor, a
# currency symbol, a typographic dash — and this framework's own documents are
# full of em dashes and arrows. Punctuation and symbols are therefore ignored;
# only a non-ASCII *letter* in a heading is a finding.
# Detected by Unicode CATEGORY, not by byte range. The first draft of this check
# used awk with `[^\x00-\x7F]`, which BSD awk does not honour — it flagged every
# heading in the golden PRD including pure-ASCII ones. Categories are exact:
# `Lo`/`Ll`/`Lu` are letters, while an em dash (Pd), an arrow (Sm) and an emoji
# (So) are not, so this framework's own typography never trips it.
if command -v python3 >/dev/null 2>&1; then
  NONASCII_HEADS="$(python3 - "$PRD" <<'PY' || true
import io, sys, unicodedata
bad = []
for line in io.open(sys.argv[1], encoding="utf-8", errors="replace"):
    s = line.rstrip("\n")
    if not s.startswith("#"):
        continue
    if any(ord(c) > 127 and unicodedata.category(c).startswith("L") for c in s):
        bad.append(s)
print("\n".join(bad[:10]))
PY
)"
  NONASCII_COUNT="$(printf '%s' "$NONASCII_HEADS" | grep -c . || true)"
  if [ "${NONASCII_COUNT:-0}" -gt 0 ]; then
    printf "${RED}❌${NC} %s section heading(s) contain non-ASCII letters — the PRD is not in English.\n" \
           "$NONASCII_COUNT"
    printf '%s\n' "$NONASCII_HEADS" | sed 's/^/     /'
    echo "     Every section resolver above matches ENGLISH heading text. A PRD in"
    echo "     another language parses as 'section missing' all the way down, which"
    echo "     is the failure PRD generator v6.3.1 was written to prevent."
    echo "     Regenerate with the language lock honoured — do not hand-translate the"
    echo "     headings and leave the body in another language."
    MISSING=$((MISSING + 1))
  else
    printf "${GREEN}✅${NC} section headings are English\n"
  fi
else
  printf "${YELLOW}⚠️${NC}  no python3 — language lock not checked (not a pass)\n"
fi

echo ""
echo "━━━ PRD Self-Consistency ━━━"
DECLARED_SECTIONS="$(grep -oiE '[0-9]+ Sections' "$PRD" | head -1 | grep -oE '[0-9]+' || true)"
ACTUAL_SECTIONS="$(grep -cE '^#{1,2} Section [0-9]+' "$PRD" || true)"
if [ -n "$DECLARED_SECTIONS" ] && [ "${DECLARED_SECTIONS:-0}" -ne "${ACTUAL_SECTIONS:-0}" ]; then
  printf "${YELLOW}⚠️${NC}  PRD claims %s sections; %s '## Section N' headings actually present.\n" \
         "$DECLARED_SECTIONS" "$ACTUAL_SECTIONS"
fi
VERSIONS="$(grep -oiE 'v6\.[0-9]' "$PRD" | sort -u | tr '\n' ' ' || true)"
VCOUNT="$(printf '%s' "$VERSIONS" | wc -w | tr -d ' ')"
if [ "${VCOUNT:-0}" -gt 1 ]; then
  printf "${YELLOW}⚠️${NC}  PRD self-identifies as multiple versions: %s — pick one.\n" "$VERSIONS"
fi
GATES_DECLARED="$(grep -cE '^\| G-[0-9]+' "$PRD" || true)"
GATES_DEFINED=0
for g in $(grep -oE '^\| G-[0-9]+' "$PRD" | grep -oE 'G-[0-9]+' | sort -u); do
  # a gate is "defined" if it appears somewhere other than the overview table row
  CNT="$(grep -c "$g" "$PRD" || true)"
  [ "${CNT:-0}" -gt 1 ] && GATES_DEFINED=$((GATES_DEFINED + 1))
done
if [ "${GATES_DECLARED:-0}" -gt 0 ]; then
  echo "ℹ️  ${GATES_DECLARED} PRD gates declared · ${GATES_DEFINED} referenced outside the overview table."
  echo "   A gate that appears only once is a row in a table, not an enforced gate."
fi

# ── Emit the resolved map ──────────────────────────────────────────────────
{
  echo "# PRD Section Map — resolved by content, not by number"
  echo "> Generated by \`scripts/prd-contract-check.sh\` from \`$PRD\`"
  echo "> Generated: $(date '+%Y-%m-%d %H:%M:%S')"
  echo ""
  echo "**/init-prd STEP 3 MUST read this file and use these line numbers.**"
  echo "Do NOT use the hardcoded \"PRD Section N\" integers that still appear in"
  echo "prose in init-prd.md / feature-algorithm.md / ux-hig-enforcement.md —"
  echo "they are retained only as historical labels and are wrong for most PRDs."
  echo ""
  echo "| Target slice | Resolved PRD heading | Location | Content |"
  echo "|---|---|---|---|"
  printf '%s' "$FOUND_ROWS"
  echo ""
  echo "## Unresolved"
  if [ "$MISSING" -eq 0 ]; then
    echo "None — every required content block was located."
  else
    echo "$MISSING required block(s) could not be located. /init-prd must write"
    echo "\`[NEEDS CONFIRMATION]\` into the affected slice rather than pasting"
    echo "whatever happens to sit at a guessed section number."
  fi
} > "$OUT"

echo ""
if [ "$MISSING" -eq 0 ]; then
  printf "${GREEN}✅ PRD contract satisfied.${NC} Map written to %s\n" "$OUT"
  exit 0
else
  printf "${RED}🚫 %s required content block(s) unresolvable in this PRD.${NC}\n" "$MISSING"
  echo "   /init-prd will mark those slices [NEEDS CONFIRMATION] instead of guessing."
  echo "   Map (partial) written to $OUT"
  exit 1
fi
