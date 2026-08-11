#!/bin/bash
# sync-plugins.sh — v26.2 (P3-15)
# ═══════════════════════════════════════════════════════════════════════════
# plugins/*/skills/ and plugins/*/agents/ are GENERATED. They are .gitignored.
#
# v25.2 HISTORY (why a mirror existed at all)
# plugins/ duplicated 36 skills from .claude/skills/. In v24.14, THREE of them
# had already silently diverged one release after being introduced: v24.14
# added a "Gotchas" section to protocol-first, viewstate-pattern and
# swift-architecture in the canonical copies and missed the plugin copies.
# Nothing checked. v25.2 made .claude/skills/ canonical and added --check.
#
# ── v26.2 (P3-15): a guarded mirror is still a mirror ───────────────────────
# The committed tree was 237 files / 2.0 MB — 27% of the archive — and a second
# skill-discovery surface. --check guarded the 36 SKILL.md and NOTHING ELSE, so
# while those stayed byte-identical, the SIX agent copies drifted freely:
#
#     .claude/agents/ui-reviewer.md            105 lines
#     plugins/ios-core/agents/ui-reviewer.md    54 lines
#
# The plugin copy had lost `model: opus`, `effort: high`, `tools:`, `skills:`
# and `memory:` entirely — i.e. the plugin shipped an agent that could not do
# the job FW-18 dispatches it for. Two copies, one maintained: the exact bug
# the v25.2 guard was written to end, surviving in the half it did not cover.
#
# Generating removes the class instead of widening the guard.
#
#   bash scripts/sync-plugins.sh --build   # regenerate from canonical (CI, packaging)
#   bash scripts/sync-plugins.sh --check   # CI: every declared item still resolves
#   bash scripts/sync-plugins.sh --clean   # remove the generated trees
#   bash scripts/sync-plugins.sh           # alias for --build
#
# WHAT STAYS IN GIT: plugins/MANIFEST.json (what each package contains),
# plugins/*/.claude-plugin/plugin.json, and the install/uninstall/update/verify
# scripts. Only the mirrored content is generated.
#
# Exit: 0 ok · 1 a declared item has no canonical source (or drift, under --check)
# ═══════════════════════════════════════════════════════════════════════════
set -uo pipefail

MODE="${1:-mode-default}"
[ "$MODE" = "mode-default" ] && MODE="--build"
RED='\033[0;31m'; GRN='\033[0;32m'; YEL='\033[1;33m'; DIM='\033[2m'; NC='\033[0m'
MANIFEST="plugins/MANIFEST.json"

[ -d plugins ] || { echo "ℹ️  no plugins/ — nothing to do"; exit 0; }
if [ ! -f "$MANIFEST" ]; then
  printf "${RED}🚫 %s is missing — it is the only record of what each package contains${NC}\n" "$MANIFEST" >&2
  echo "   (plugins/*/skills/ and plugins/*/agents/ are generated and .gitignored)" >&2
  exit 1
fi
command -v python3 >/dev/null 2>&1 || { echo "⊘ python3 required" >&2; exit 1; }

# pkg<TAB>kind<TAB>name — one line per declared item
entries() {
  python3 - "$MANIFEST" <<'PY'
import json, sys
d = json.load(open(sys.argv[1], encoding="utf-8"))
for pkg, c in d.get("packages", {}).items():
    for s in c.get("skills", []): print("%s\tskill\t%s" % (pkg, s))
    for a in c.get("agents", []): print("%s\tagent\t%s" % (pkg, a))
PY
}

# Canonical source for a declared item. Skills may live in either tree: the
# opt-in tree is still canonical, it is just not auto-loaded (v26.2, P1-5).
canonical() {  # canonical <kind> <name>
  case "$1" in
    skill) find .claude/skills .claude/skills-optional -type d -name "$2" 2>/dev/null | head -1 ;;
    agent) [ -f ".claude/agents/$2" ] && printf '.claude/agents/%s' "$2" ;;
  esac
}

if [ "$MODE" = "--clean" ]; then
  n=0
  for d in plugins/*/skills plugins/*/agents; do
    [ -d "$d" ] && { rm -rf "$d"; n=$((n+1)); }
  done
  printf "${GRN}✅ removed %s generated tree(s)${NC}\n" "$n"
  exit 0
fi

MISSING=0; BUILT=0; DRIFT=0; CHECKED=0

while IFS=$'\t' read -r pkg kind name; do
  [ -z "${pkg:-}" ] && continue
  SRC="$(canonical "$kind" "$name")"
  if [ -z "$SRC" ]; then
    printf "${RED}❌ %s declares %s '%s' — no canonical source${NC}\n" "$pkg" "$kind" "$name"
    echo "   Looked in .claude/skills, .claude/skills-optional, .claude/agents."
    echo "   It was renamed or removed and $MANIFEST was not updated."
    MISSING=$((MISSING + 1)); continue
  fi

  case "$kind" in
    skill) DEST="plugins/$pkg/skills/$name" ;;
    agent) DEST="plugins/$pkg/agents/$name" ;;
  esac

  if [ "$MODE" = "--check" ]; then
    CHECKED=$((CHECKED + 1))
    # After --build the trees match by construction, so --check's real job is
    # the resolution above. It still compares anything present, so a hand-edit
    # of a generated tree cannot survive unnoticed.
    if [ -e "$DEST" ]; then
      if [ "$kind" = "agent" ]; then
        cmp -s "$SRC" "$DEST" || { printf "${RED}❌ DRIFT: %s differs from %s${NC}\n" "$DEST" "$SRC"; DRIFT=$((DRIFT+1)); }
      else
        diff -rq "$SRC" "$DEST" >/dev/null 2>&1 || { printf "${RED}❌ DRIFT: %s differs from %s${NC}\n" "$DEST" "$SRC"; DRIFT=$((DRIFT+1)); }
      fi
    fi
    continue
  fi

  # --build
  case "$kind" in
    skill) rm -rf "$DEST"; mkdir -p "$(dirname "$DEST")"; cp -R "$SRC" "$DEST" ;;
    agent) mkdir -p "$(dirname "$DEST")"; cp "$SRC" "$DEST" ;;
  esac
  BUILT=$((BUILT + 1))
done < <(entries)

echo ""
if [ "$MODE" = "--check" ]; then
  if [ "$MISSING" -gt 0 ] || [ "$DRIFT" -gt 0 ]; then
    printf "${RED}🚫 %s unresolvable · %s drifted (of %s declared)${NC}\n" "$MISSING" "$DRIFT" "$CHECKED"
    echo "   Fix: update $MANIFEST, or bash scripts/sync-plugins.sh --build"
    exit 1
  fi
  printf "${GRN}✅ all %s declared plugin item(s) resolve to a canonical source${NC}\n" "$CHECKED"
  printf "${DIM}   plugins/*/skills and plugins/*/agents are generated — see --build${NC}\n"
  exit 0
fi

if [ "$MISSING" -gt 0 ]; then
  printf "${RED}🚫 built %s item(s); %s could not be resolved${NC}\n" "$BUILT" "$MISSING"
  exit 1
fi
printf "${GRN}✅ generated %s plugin item(s) from the canonical trees${NC}\n" "$BUILT"
printf "${DIM}   plugins/*/skills and plugins/*/agents are .gitignored build output.${NC}\n"
