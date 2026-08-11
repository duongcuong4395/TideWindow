#!/bin/bash
# version-check.sh — Fails if version strings drift across framework files.
# Added 2026-07-05 after audit found settings.json frozen 3 major versions
# behind CLAUDE.md/README/CHANGELOG (see ANALYSIS.md, "Expert Audit — 2026-07-05").
#
# Usage: bash scripts/version-check.sh
# Exit code: 0 = all versions match, 1 = drift detected

set -euo pipefail

RED='\033[0;31m'
GREEN='\033[0;32m'
NC='\033[0m'

FAILURES=0

# Source of truth: CLAUDE.md first line / title
CLAUDE_VERSION=$(grep -m1 -oE 'v[0-9]+\.[0-9]+[A-Za-z0-9.-]*' CLAUDE.md | head -1 || true)

if [ -z "$CLAUDE_VERSION" ]; then
  echo -e "${RED}✗ Could not extract a version string from CLAUDE.md${NC}"
  exit 1
fi

echo "Source of truth (CLAUDE.md): $CLAUDE_VERSION"
echo ""

check_file() {
  local file="$1"
  local pattern="$2"
  if [ ! -f "$file" ]; then
    echo "  (skip, not found: $file)"
    return
  fi
  if grep -qE "$pattern" "$file"; then
    echo -e "  ${GREEN}✓${NC} $file matches $CLAUDE_VERSION"
  else
    echo -e "  ${RED}✗${NC} $file does NOT contain $CLAUDE_VERSION"
    FAILURES=$((FAILURES + 1))
  fi
}

check_file "README.md" "$CLAUDE_VERSION"
check_file "CHANGELOG.md" "$CLAUDE_VERSION"

# ── v26.6 (F-32): the sweep matched a brand name, not a concept ─────────────
# The pattern required the literal "iOS Claude Code Framework". Four files say
# "iOS Framework" instead and were invisible to it for releases at a time:
#   .claude/rules/ux-hig-enforcement.md   v26.0, hand-fixed twice, drifted twice
#   scripts/check-prerequisites.sh         v25.1  (4 releases stale)
#   scripts/doc-discovery.sh               v26.0  (5 releases stale)
#   .claude/skills/docs/generate-docs/SKILL.md  v4.4-ULTIMATE — the oldest
#                                          version string in the tree
# A drift checker keyed to one spelling of the product's name is a drift
# checker with a blind spot the size of the other spelling.
#
# ─── v25.2: cover the files that actually drifted ───────────────────────────
# Up to v24.14 this script inspected exactly TWO files (README, CHANGELOG),
# and was wired into CI as a blocking job. Meanwhile:
#     docs/BUILD_WORKFLOW.md   said v24.8-OPTIMAL   (SIX versions stale — and
#                              it is the file /go reads on EVERY task)
#     scripts/ci-checks.sh     said v24.8-OPTIMAL
#     scripts/test-coverage.sh said v24.8-OPTIMAL
#     scripts/security-scan.sh said v24.8-OPTIMAL
#     .gitignore               said v21.0-ULTIMATE
# The drift detector was green because it was not looking. Now it scans every
# tracked .md and .sh that carries a version banner.
echo ""
echo "▶ Scanning all version-bannered files (v25.1)"
STALE=0
while IFS= read -r f; do
  FOUND=$(grep -m1 -hoE '(iOS Claude Code Framework|iOS Framework|Auto-Driver|Phase Spec)[^"]*v[0-9]+\.[0-9]+[A-Za-z0-9.-]*' "$f" 2>/dev/null | grep -oE 'v[0-9]+\.[0-9]+[A-Za-z0-9.-]*' | head -1 || true)
  [ -z "$FOUND" ] && continue
  if [ "$FOUND" != "$CLAUDE_VERSION" ]; then
    echo "  ⚠️  $f declares $FOUND (CLAUDE.md: $CLAUDE_VERSION)"
    STALE=$((STALE + 1))
  fi
done < <(grep -rlE '(Framework|Auto-Driver|Phase Spec|\.gitignore).*v[0-9]+\.[0-9]+' \
           --include="*.md" --include="*.sh" --include=".gitignore" \
           . 2>/dev/null | grep -vE '/(docs/archive|plugins|CHANGELOG\.md|node_modules)/' | grep -v 'CHANGELOG.md' | sort -u)
if [ "$STALE" -gt 0 ]; then
  echo "  ❌ $STALE file(s) carry a stale version banner"
  echo "     A version-drift checker that skips the drifted files is not a checker."
  FAILURES=$((FAILURES + 1))
else
  echo "  ✅ all version banners consistent"
fi

# settings.json needs a JSON-aware check
if [ -f ".claude/settings.json" ]; then
  SETTINGS_VERSION=$(python3 -c "import json;print(json.load(open('.claude/settings.json')).get('version',''))" 2>/dev/null || true)
  if [ "$SETTINGS_VERSION" = "$CLAUDE_VERSION" ]; then
    echo -e "  ${GREEN}✓${NC} .claude/settings.json version field matches ($SETTINGS_VERSION)"
  else
    echo -e "  ${RED}✗${NC} .claude/settings.json version field is '$SETTINGS_VERSION', expected '$CLAUDE_VERSION'"
    FAILURES=$((FAILURES + 1))
  fi

  # Skill count sanity check: registered list vs actual SKILL.md files on disk
  REGISTERED_COUNT=$(python3 -c "import json;print(len(json.load(open('.claude/settings.json'))['skills']['registered']))" 2>/dev/null || echo "0")
  ACTUAL_COUNT=$(find .claude/skills -name "SKILL.md" | wc -l | tr -d ' ')
  if [ "$REGISTERED_COUNT" = "$ACTUAL_COUNT" ]; then
    echo -e "  ${GREEN}✓${NC} skills.registered ($REGISTERED_COUNT) matches SKILL.md files on disk ($ACTUAL_COUNT)"
  else
    echo -e "  ${RED}✗${NC} skills.registered ($REGISTERED_COUNT) != SKILL.md files on disk ($ACTUAL_COUNT)"
    FAILURES=$((FAILURES + 1))
  fi

  # Command count sanity check
  CMD_REGISTERED=$(python3 -c "import json;print(len(json.load(open('.claude/settings.json'))['commands']))" 2>/dev/null || echo "0")
  CMD_ACTUAL=$(find .claude/commands -name "*.md" ! -name "README.md" | wc -l | tr -d ' ')
  if [ "$CMD_REGISTERED" = "$CMD_ACTUAL" ]; then
    echo -e "  ${GREEN}✓${NC} commands map ($CMD_REGISTERED) matches command files on disk ($CMD_ACTUAL)"
  else
    echo -e "  ${RED}✗${NC} commands map ($CMD_REGISTERED) != command files on disk ($CMD_ACTUAL)"
    FAILURES=$((FAILURES + 1))
  fi

  # Hook count sanity check (added v24.8 — CLAUDE.md footer said "12 hooks"
  # while 13 .sh files actually existed under .claude/hooks/, uncaught by
  # any prior check)
  HOOKS_ACTUAL=$(find .claude/hooks -name "*.sh" 2>/dev/null | wc -l | tr -d ' ')
  HOOKS_CLAIMED=$( (grep -ohE '[0-9]+ hooks' CLAUDE.md 2>/dev/null || true) | head -1 | grep -oE '[0-9]+' || true)
  if [ -z "$HOOKS_CLAIMED" ]; then
    echo "  (skip hooks-count claim check — no 'N hooks' string found in CLAUDE.md)"
  elif [ "$HOOKS_CLAIMED" = "$HOOKS_ACTUAL" ]; then
    echo -e "  ${GREEN}✓${NC} CLAUDE.md hooks claim ($HOOKS_CLAIMED) matches .claude/hooks/*.sh on disk ($HOOKS_ACTUAL)"
  else
    echo -e "  ${RED}✗${NC} CLAUDE.md claims $HOOKS_CLAIMED hooks, but $HOOKS_ACTUAL .sh files exist"
    FAILURES=$((FAILURES + 1))
  fi

  # Permissions count sanity check (added v24.8 — same class of claim-vs-reality
  # drift as hooks, found in the same footer line)
  PERM_ACTUAL=$(python3 -c "
import json
d = json.load(open('.claude/settings.json'))
p = d.get('permissions', {})
print(len(p.get('allow', [])), len(p.get('deny', [])))
" 2>/dev/null || echo "0 0")
  PERM_ALLOW_ACTUAL=$(echo "$PERM_ACTUAL" | cut -d' ' -f1)
  PERM_DENY_ACTUAL=$(echo "$PERM_ACTUAL" | cut -d' ' -f2)
  PERM_CLAIMED=$( (grep -ohE '[0-9]+ allow \+ [0-9]+ deny' CLAUDE.md README.md 2>/dev/null || true) | head -1)
  if [ -z "$PERM_CLAIMED" ]; then
    echo "  (skip permissions-count claim check — no 'N allow + N deny' string found)"
  else
    PERM_ALLOW_CLAIMED=$( (echo "$PERM_CLAIMED" | grep -oE '^[0-9]+') || true)
    PERM_DENY_CLAIMED=$( (echo "$PERM_CLAIMED" | grep -oE '[0-9]+ deny' | grep -oE '^[0-9]+') || true)
    if [ "$PERM_ALLOW_CLAIMED" = "$PERM_ALLOW_ACTUAL" ] && [ "$PERM_DENY_CLAIMED" = "$PERM_DENY_ACTUAL" ]; then
      echo -e "  ${GREEN}✓${NC} permissions claim ($PERM_ALLOW_CLAIMED allow + $PERM_DENY_CLAIMED deny) matches settings.json"
    else
      echo -e "  ${RED}✗${NC} permissions claim says $PERM_ALLOW_CLAIMED allow + $PERM_DENY_CLAIMED deny, settings.json actually has $PERM_ALLOW_ACTUAL allow + $PERM_DENY_ACTUAL deny"
      FAILURES=$((FAILURES + 1))
    fi
  fi

  # metadata.* self-check (added v24.9, closes the exact gap that let
  # metadata.permissions_allow sit at a stale 54 while the real permissions.allow
  # array had grown to 56 and every other check above still passed — nothing
  # before this validated the metadata block against reality, only against
  # CLAUDE.md/README.md claims, which is a different comparison).
  # v26: README.md in .claude/rules/ is documentation about the rules, not a rule.
  RULES_ACTUAL=$(find .claude/rules -name "*.md" ! -name "README.md" 2>/dev/null | wc -l | tr -d ' ')
  AGENTS_ACTUAL=$(find .claude/agents -type f 2>/dev/null | wc -l | tr -d ' ')
  # v26.1 (F-19): metadata carried scripts/workflow_slices/gates that nothing
  # compared against reality — 25 vs 30, 12 vs 13, and the CLAUDE.md footer
  # repeated both. Three numbers in a self-audit block that were never audited.
  SCRIPTS_ACTUAL=$(find scripts -maxdepth 1 -name "*.sh" 2>/dev/null | wc -l | tr -d ' ')
  SLICES_ACTUAL=$(find docs/workflow -name "PHASE_*.md" 2>/dev/null | wc -l | tr -d ' ')
  GATES_ACTUAL=$(python3 -c "import json;print(len(json.load(open('.claude/gates/registry.json'))['gates']))" 2>/dev/null || echo 0)
  python3 -c "
import json, sys
d = json.load(open('.claude/settings.json'))
m = d.get('metadata', {})
actual = {
    'version': '$CLAUDE_VERSION',
    'skills': $ACTUAL_COUNT,
    'commands': $CMD_ACTUAL,
    'hooks': $HOOKS_ACTUAL,
    'rules': $RULES_ACTUAL,
    'agents': $AGENTS_ACTUAL,
    'permissions_allow': $PERM_ALLOW_ACTUAL,
    'permissions_deny': $PERM_DENY_ACTUAL,
    'scripts': $SCRIPTS_ACTUAL,
    'workflow_slices': $SLICES_ACTUAL,
    'gates': $GATES_ACTUAL,
}
failures = 0
for key, real_value in actual.items():
    claimed = m.get(key)
    if claimed is None:
        print(f'  (skip metadata.{key} — not present in metadata block)')
        continue
    if str(claimed) == str(real_value):
        print(f'  \033[0;32m\u2713\033[0m metadata.{key} ({claimed}) matches reality ({real_value})')
    else:
        print(f'  \033[0;31m\u2717\033[0m metadata.{key} says {claimed}, reality is {real_value}')
        failures += 1
sys.exit(1 if failures else 0)
" || FAILURES=$((FAILURES + 1))
fi

# ── v26.1 (F-15 + F-19): prose claims, not just the metadata block ───────────
# metadata.* was the only thing being validated against reality, so every count
# written in ENGLISH drifted freely. At v26.0 the CLAUDE.md footer said "25
# scripts / 12 workflow slices / 10 rules (7 path-scoped)" against 30 / 13 / 9,
# and .claude/commands/README.md line 1 said "19 variants, 12 base commands"
# against 14 files on disk — omitting /design-direction (a BLOCKING gate) and
# /rollback (the only undo). A claim no script reads is a comment, not a fact.
echo ""
echo "▶ Prose claim checks (v26.1)"

claim_check() {                     # <label> <regex with one capture> <file> <actual>
  local label="$1" pattern="$2" file="$3" actual="$4"
  local claimed
  claimed=$( (grep -ohE "$pattern" "$file" 2>/dev/null || true) | head -1 | grep -oE '[0-9]+' | head -1 || true)
  if [ -z "$claimed" ]; then
    echo "  (skip $label — claim string not found in $file)"
  elif [ "$claimed" = "$actual" ]; then
    echo -e "  ${GREEN}✓${NC} $label claims $claimed, reality is $actual"
  else
    echo -e "  ${RED}✗${NC} $label claims $claimed, reality is $actual  ($file)"
    FAILURES=$((FAILURES + 1))
  fi
}

SCRIPTS_ACTUAL=$(find scripts -maxdepth 1 -name "*.sh" 2>/dev/null | wc -l | tr -d ' ')
SLICES_ACTUAL=$(find docs/workflow -name "PHASE_*.md" 2>/dev/null | wc -l | tr -d ' ')
SCOPED_ACTUAL=$(grep -l '^paths:' .claude/rules/*.md 2>/dev/null | wc -l | tr -d ' ')
CMD_BASE_ACTUAL=$(find .claude/commands -name "*.md" ! -name "README.md" 2>/dev/null | wc -l | tr -d ' ')
SKILLS_ACTUAL=$(find .claude/skills -name "SKILL.md" 2>/dev/null | wc -l | tr -d ' ')

claim_check "CLAUDE.md scripts"        '[0-9]+ scripts'            CLAUDE.md "$SCRIPTS_ACTUAL"
claim_check "CLAUDE.md workflow slices" '[0-9]+ workflow slices'   CLAUDE.md "$SLICES_ACTUAL"
claim_check "CLAUDE.md path-scoped rules" '\([0-9]+ path-scoped\)' CLAUDE.md "$SCOPED_ACTUAL"
claim_check "CLAUDE.md skills"         '[0-9]+ skills'             CLAUDE.md "$SKILLS_ACTUAL"
claim_check "commands/README base count" '[0-9]+ base commands'    .claude/commands/README.md "$CMD_BASE_ACTUAL"
claim_check "rules/README path-scoped"  '[0-9]+ of [0-9]+ path-scoped' .claude/rules/README.md "$SCOPED_ACTUAL"

# Every command file must have its own TABLE ROW in the README — a correct total
# with a missing row is the failure mode that hid /design-direction and /rollback.
# Must be an anchored row (`| `/name` |`), not a bare mention: the first draft of
# this check used `grep -F` and passed after the row was deleted, because the
# prose paragraph above the table still named the command. A check satisfied by
# prose is not checking the table.
MISSING=""
while IFS= read -r f; do
  name="/$(basename "$f" .md)"
  grep -qE "^\| *\`${name}\` *\|" .claude/commands/README.md || MISSING="$MISSING $name"
done < <(find .claude/commands -name "*.md" ! -name "README.md" | sort)
if [ -n "$MISSING" ]; then
  echo -e "  ${RED}✗${NC} commands/README.md does not document:$MISSING"
  FAILURES=$((FAILURES + 1))
else
  echo -e "  ${GREEN}✓${NC} every .claude/commands/*.md has a row in commands/README.md"
fi

# ── v26.3 (F-27): README's "Numbers at a Glance" table ───────────────────────
# The table sat at v24.14 numbers through v25.0 and v25.1, was recounted by hand
# at v25.2 with a footnote reading "if you edit it again, recount" — and drifted
# again through v26.0, v26.1 and v26.2. At v26.2 it claimed 25 scripts (35 on
# disk), 12 workflow slices (13), 84 skills in a directory holding 59, 250
# CLAUDE.md lines (209), and two fractional phases out of three.
#
# Every release of that drift was green, because this script validated the
# CLAUDE.md footer and never read the table. A note asking the next editor to
# recount is not a mechanism; this is. Same lesson as F-15/F-19, one file over.
echo ""
echo "▶ README 'Numbers at a Glance' table (v26.3)"

# Exact-match the row label so parentheses and asterisks in labels need no
# regex escaping, then pull the nth **<number>** out of the value cell.
table_check() {                     # <label> <actual> [nth-bold-number]
  local label="$1" actual="$2" nth="${3:-1}" cell claimed
  cell=$(awk -F'|' -v lbl="$label" '
    NF > 2 {
      l = $2; gsub(/\*/, "", l); gsub(/^[ \t]+|[ \t]+$/, "", l)
      if (l == lbl) { print $3; exit }
    }' README.md)
  if [ -z "$cell" ]; then
    echo -e "  ${RED}✗${NC} no row labelled '$label' in the table"
    echo "     A deleted row is drift that reads as agreement. Restore it or drop this check."
    FAILURES=$((FAILURES + 1))
    return
  fi
  claimed=$(printf '%s' "$cell" | grep -oE '\*\*[0-9]+' | tr -d '*' | sed -n "${nth}p")
  if [ -z "$claimed" ]; then
    echo -e "  ${RED}✗${NC} '$label' has no bolded number #$nth to check"
    FAILURES=$((FAILURES + 1))
  elif [ "$claimed" = "$actual" ]; then
    echo -e "  ${GREEN}✓${NC} $label claims $claimed, reality is $actual"
  else
    echo -e "  ${RED}✗${NC} $label claims $claimed, reality is $actual  (README.md)"
    FAILURES=$((FAILURES + 1))
  fi
}

OPTIONAL_ACTUAL=$(find .claude/skills-optional -name "SKILL.md" 2>/dev/null | wc -l | tr -d ' ')
RULES_ACTUAL=$(find .claude/rules -name "*.md" ! -name "README.md" 2>/dev/null | wc -l | tr -d ' ')
AGENTS_ACTUAL=$(find .claude/agents -name "*.md" 2>/dev/null | wc -l | tr -d ' ')
HOOKS_ACTUAL=$(find .claude/hooks -name "*.sh" 2>/dev/null | wc -l | tr -d ' ')
LIBS_ACTUAL=$(find scripts/lib -name "*.sh" 2>/dev/null | wc -l | tr -d ' ')
GATES_ACTUAL=$(python3 -c "import json;print(len(json.load(open('.claude/gates/registry.json'))['gates']))" 2>/dev/null || echo "")
PLUGINS_ACTUAL=$(find plugins -maxdepth 1 -mindepth 1 -type d 2>/dev/null | wc -l | tr -d ' ')
CLAUDEMD_LINES=$(wc -l < CLAUDE.md | tr -d ' ')
# Phases come from CLAUDE.md's own PHASE COMPLETION CRITERIA list, so the table
# cannot disagree with the loop's definition of what a phase is.
PHASES_WHOLE=$(awk '/^## PHASE COMPLETION CRITERIA/,/^## TECH RULES/' CLAUDE.md \
  | grep -cE '^- \*\*[0-9]+\*\*' || true)
PHASES_FRAC=$(awk '/^## PHASE COMPLETION CRITERIA/,/^## TECH RULES/' CLAUDE.md \
  | grep -cE '^- \*\*[0-9]+\.[0-9]+\*\*' || true)
COVERAGE_ACTUAL=$(grep -oE 'COVERAGE_THRESHOLD:-[0-9]+' scripts/test-coverage.sh 2>/dev/null \
  | grep -oE '[0-9]+' | head -1 || true)
ENTERPRISE_ACTUAL=$(grep -ohE 'ENTERPRISE[^0-9]*\(([0-9]+) files' \
  .claude/skills/docs/generate-docs/SKILL.md 2>/dev/null | grep -oE '[0-9]+' | head -1 || true)

table_check "Skills, resident"       "$SKILLS_ACTUAL"
table_check "Skills, opt-in"         "$OPTIONAL_ACTUAL"
table_check "Rule files"             "$RULES_ACTUAL"
table_check "Slash commands"         "$CMD_BASE_ACTUAL"
table_check "Specialist agents"      "$AGENTS_ACTUAL"
table_check "Build phases"           "$PHASES_WHOLE"
table_check "Build phases"           "$PHASES_FRAC" 2
table_check "Workflow slices"        "$SLICES_ACTUAL"
table_check "Lifecycle hooks"        "$HOOKS_ACTUAL"
table_check "Scripts"                "$SCRIPTS_ACTUAL"
table_check "Scripts"                "$LIBS_ACTUAL" 2
[ -n "$GATES_ACTUAL" ]      && table_check "Quality gates"          "$GATES_ACTUAL"
[ -n "$COVERAGE_ACTUAL" ]   && table_check "Coverage threshold"     "$COVERAGE_ACTUAL"
[ -n "$ENTERPRISE_ACTUAL" ] && table_check "Doc files (ENTERPRISE)" "$ENTERPRISE_ACTUAL"
table_check "Installable plugins"    "$PLUGINS_ACTUAL"
table_check "CLAUDE.md size"         "$CLAUDEMD_LINES"

echo ""
if [ "$FAILURES" -eq 0 ]; then
  echo -e "${GREEN}All version/count checks passed.${NC}"
else
  echo -e "${RED}$FAILURES check(s) failed. Fix drift before tagging a release.${NC}"
fi

# ── Repo-wide stale version string sweep ─────────────────────────────────────
# Added v24.6, extended v24.8. History: v24.6 found ~15 files (scripts/*.sh,
# .claude/rules/*.md, .claude/commands/*.md) with hardcoded old version
# strings the checks above never looked at, and added a .sh/.md sweep to
# catch that class going forward. v24.8's merge audit then found the SAME
# bug class again in file types that .sh/.md sweep didn't cover — .mcp.json
# (was frozen at "v16.0-PRODUCTION") and .github/workflows/ios-ci.yml (header
# comment frozen at "v15.1-PRODUCTION") — see CHANGELOG.md v24.8 entry.
# (v24.9 correction: this comment previously claimed the string found was
# "v24.8-OPTIMAL" in both files, contradicting the CHANGELOG entry above and
# making no sense as a description of staleness — self-inconsistency caught
# in a follow-up review, not by this script itself.)
# — proving the sweep itself needed to widen, not just the fixes. Extended
# here to .json/.yml/.yaml too. Historical logs (CHANGELOG.md, ANALYSIS.md,
# STRUCTURE.md) and the archived HUONG-DAN-SU-DUNG-*.md guides under
# docs/archive/ are excluded on purpose — old version numbers there are
# correct history, not drift. This file (scripts/version-check.sh) is
# excluded for the same reason as of v24.9: its own comments cite specific
# old version strings (v16.0-PRODUCTION, v15.1-PRODUCTION, v22.0-STRUCTURE)
# as documented examples of past drift it caught — those are history, not a
# live claim about the current version, exactly like CHANGELOG.md's entries.
echo ""
echo "Repo-wide stale version string sweep (excluding historical logs/archive):"
CANDIDATES=$(grep -rlE 'v1[0-9]\.[0-9]+-[A-Z]+|v2[0-3]\.[0-9]+-[A-Z]+' \
  --include="*.sh" --include="*.md" --include="*.json" --include="*.yml" --include="*.yaml" \
  --exclude-dir=".git" . 2>/dev/null \
  | grep -v -e "CHANGELOG.md" -e "ANALYSIS.md" -e "STRUCTURE.md" -e "docs/archive/" -e "scripts/version-check.sh" || true)

# A candidate is only genuinely STALE if it mentions an old version but NEVER
# mentions the current one anywhere — files that explain lineage ("v24.8 = "
# "v22.0-STRUCTURE-FIX + ...") legitimately contain both and are not drift.
STALE=""
for f in $CANDIDATES; do
  if ! grep -qF "$CLAUDE_VERSION" "$f" 2>/dev/null; then
    STALE="${STALE}${f}\n"
  fi
done

if [ -z "$STALE" ]; then
  echo -e "  ${GREEN}✓${NC} No files frozen on a stale version outside historical logs/archive"
else
  echo -e "  ${RED}✗${NC} File(s) with an old version string and NO mention of $CLAUDE_VERSION anywhere:"
  echo -e "$STALE" | sed '/^$/d;s/^/      /'
  FAILURES=$((FAILURES + 1))
fi

echo ""
if [ "$FAILURES" -eq 0 ]; then
  echo -e "${GREEN}All checks passed.${NC}"
  exit 0
else
  echo -e "${RED}$FAILURES check(s) failed total. Fix drift before tagging a release.${NC}"
  exit 1
fi
