#!/bin/bash
# skills-optional.sh — v26.2 (P1-5), NEW
# ═══════════════════════════════════════════════════════════════════════════
# Move skills between the RESIDENT set (.claude/skills/, auto-discovered by
# Claude Code, frontmatter loaded into every session) and the OPT-IN set
# (.claude/skills-optional/, present on disk and costing nothing).
#
# WHY THIS EXISTS
# 84 resident skills carried ~33 KB of always-loaded frontmatter, of which 48
# were cited by no workflow slice, command, agent or rule. Deleting them would
# have thrown away genuinely useful tooling; leaving them resident taxed every
# session for inventory /go never reaches. This is the third option.
#
#   bash scripts/skills-optional.sh --list
#   bash scripts/skills-optional.sh --enable  <skill-name>
#   bash scripts/skills-optional.sh --disable <skill-name>
#   bash scripts/skills-optional.sh --enable-all
#
# Exit: 0 ok · 1 refused / not found · 2 usage
# ═══════════════════════════════════════════════════════════════════════════

set -uo pipefail

RED='\033[0;31m'; GRN='\033[0;32m'; YEL='\033[1;33m'; DIM='\033[2m'; NC='\033[0m'
RESIDENT=".claude/skills"
OPTIONAL=".claude/skills-optional"

[ -d "$RESIDENT" ] || { echo "run from the repo root (no $RESIDENT here)" >&2; exit 2; }
mkdir -p "$OPTIONAL"

# Relative path of a skill dir within a tree, e.g. release/asc-notarization
find_skill() {  # find_skill <tree> <name>
  find "$1" -type d -name "$2" -not -path '*/.git/*' 2>/dev/null | head -1
}

# ── settings.json skills.registered — version-check.sh compares its length to
# the SKILL.md count on disk, so every move has to update it or the next
# version-check fails for a reason that has nothing to do with versions.
resync_registered() {
  python3 - <<'PY'
import json, os, glob
p = ".claude/settings.json"
d = json.load(open(p, encoding="utf-8"))
names = sorted(os.path.basename(os.path.dirname(f))
               for f in glob.glob(".claude/skills/*/*/SKILL.md"))
d.setdefault("skills", {})["registered"] = names
# v26.7 (F-33): metadata.skills is a FIFTH copy of the same number, and
# version-check.sh compares it to disk. Missing it left --enable one error
# short of green after the prose and table were already resynced.
if "metadata" in d and "skills" in d["metadata"]:
    d["metadata"]["skills"] = len(names)
json.dump(d, open(p, "w", encoding="utf-8"), indent=2, ensure_ascii=False)
open(p, "a", encoding="utf-8").write("\n")
print("  settings.json skills.registered → %d" % len(names))
PY
}

# -- v26.7 (F-33): resyncing ONE of four count claims is not resyncing --------
# resync_registered() updated settings.json and stopped there. The same two
# numbers are also asserted in CLAUDE.md's SKILLS heading, CLAUDE.md's footer
# and README.md's "Numbers at a Glance" table -- all four policed by
# version-check.sh since v26.4.
#
# So the documented way to enable a skill left the tree failing its own release
# gate with four errors, for doing exactly what the script is for. Reproduced:
# `--enable skill-creator` -> "Skills, resident claims 60, reality is 61".
#
# A move operation that updates a quarter of the state it invalidates is the
# same defect shape as everything else in this changelog, in a helper's clothes.
resync_counts() {
  local res opt
  res=$(find "$RESIDENT" -name SKILL.md 2>/dev/null | wc -l | tr -d ' ')
  opt=$(find "$OPTIONAL" -name SKILL.md 2>/dev/null | wc -l | tr -d ' ')
  if [ -f CLAUDE.md ]; then
    sed -i '' "s/^## SKILLS — [0-9]* resident, auto-discovered · [0-9]* opt-in/## SKILLS — ${res} resident, auto-discovered · ${opt} opt-in/" CLAUDE.md
    sed -i '' "s/[0-9]* skills resident (all with valid frontmatter) + [0-9]* opt-in/${res} skills resident (all with valid frontmatter) + ${opt} opt-in/" CLAUDE.md
  fi
  if [ -f README.md ]; then
    sed -i '' "s/^| Skills, resident | \*\*[0-9]*\*\* under/| Skills, resident | **${res}** under/" README.md
    sed -i '' "s/^| Skills, opt-in | \*\*[0-9]*\*\* under/| Skills, opt-in | **${opt}** under/" README.md
  fi
  printf "  prose + table counts → %s resident · %s opt-in
" "$res" "$opt"
}

cited_by() {  # cited_by <skill-name>; prints citing files, empty if none
  # Deliberately NOT `... || true`: conformance.sh section 6 flags that shape in
  # any script mentioning check/gate/audit, and it is right to — a swallowed
  # failure here would mean "no citations found" and "the search broke" look
  # identical, which is exactly how a load-bearing skill gets moved out.
  grep -rl "$1" docs/workflow .claude/commands .claude/agents .claude/rules 2>/dev/null
  return 0
}

case "${1:-}" in
  --list)
    printf "${DIM}── opt-in (not loaded; enable to use) ──${NC}\n"
    find "$OPTIONAL" -name SKILL.md 2>/dev/null | sed "s|$OPTIONAL/||;s|/SKILL.md||" | sort | sed 's/^/  /'
    printf "\n${DIM}── resident (%s skills, frontmatter loaded every session) ──${NC}\n" \
      "$(find "$RESIDENT" -name SKILL.md | wc -l | tr -d ' ')"
    find "$RESIDENT" -name SKILL.md | sed "s|$RESIDENT/||;s|/SKILL.md||" | sort | sed 's/^/  /'
    ;;

  --enable)
    NAME="${2:-}"; [ -z "$NAME" ] && { echo "usage: --enable <skill-name>" >&2; exit 2; }
    SRC="$(find_skill "$OPTIONAL" "$NAME")"
    if [ -z "$SRC" ]; then
      printf "${RED}✗ no opt-in skill named '%s'${NC}\n" "$NAME"
      echo "  bash scripts/skills-optional.sh --list"
      exit 1
    fi
    REL="${SRC#$OPTIONAL/}"
    mkdir -p "$RESIDENT/$(dirname "$REL")"
    mv "$SRC" "$RESIDENT/$REL"
    printf "${GRN}✓ enabled %s${NC}\n" "$REL"
    resync_registered
    resync_counts
    printf "${YEL}  Restart the session — Claude Code scans .claude/skills/ at launch.${NC}\n"
    ;;

  --enable-all)
    n=0
    while IFS= read -r sk; do
      d="$(dirname "$sk")"; REL="${d#$OPTIONAL/}"
      mkdir -p "$RESIDENT/$(dirname "$REL")"
      mv "$d" "$RESIDENT/$REL"; n=$((n+1))
      printf "${GRN}✓ enabled %s${NC}\n" "$REL"
    done < <(find "$OPTIONAL" -name SKILL.md 2>/dev/null)
    [ "$n" -eq 0 ] && { echo "nothing to enable — all skills are already resident"; exit 0; }
    resync_registered
    resync_counts
    printf "${YEL}  Restart the session. Note this re-adds ~%s tokens of resident frontmatter.${NC}\n" \
      "$(find "$RESIDENT" -name SKILL.md -exec awk '/^---$/{c++} c<2{print} c==2{exit}' {} \; | wc -c | awk '{print int($1/4)}')"
    ;;

  --disable)
    NAME="${2:-}"; [ -z "$NAME" ] && { echo "usage: --disable <skill-name>" >&2; exit 2; }
    SRC="$(find_skill "$RESIDENT" "$NAME")"
    if [ -z "$SRC" ]; then
      printf "${RED}✗ no resident skill named '%s'${NC}\n" "$NAME"; exit 1
    fi
    # Refuse to break a live citation. A skill named by a workflow slice,
    # command, agent or rule is load-bearing; moving it out is exactly the
    # "prose instruction pointing at a mechanism that is not there" shape that
    # scripts/conformance.sh exists to catch, and it should never be created
    # deliberately by a convenience script.
    CITES="$(cited_by "$NAME")"
    if [ -n "$CITES" ]; then
      printf "${RED}✗ refusing: '%s' is cited by${NC}\n" "$NAME"
      printf '%s\n' "$CITES" | sed 's/^/    /'
      echo "  Moving it out would leave those files pointing at a skill that is"
      echo "  not discoverable. Remove the citations first if that is the intent."
      exit 1
    fi
    REL="${SRC#$RESIDENT/}"
    mkdir -p "$OPTIONAL/$(dirname "$REL")"
    mv "$SRC" "$OPTIONAL/$REL"
    printf "${GRN}✓ disabled %s${NC} ${DIM}(still on disk, in %s)${NC}\n" "$REL" "$OPTIONAL"
    resync_registered
    resync_counts
    ;;

  *)
    sed -n '2,20p' "$0"
    exit 2 ;;
esac
