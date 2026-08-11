#!/bin/bash
# gate-selfaudit.sh — v25.2, NEW · the meta-check
# ═══════════════════════════════════════════════════════════════════════════
# This framework shipped five separate gates that could not fail, across four
# releases, and nothing noticed. The pattern was always the same: the gate
# scanned something that did not exist, matched nothing, and reported PASS.
#
#   GATE 4/11/12   grepped Sources/          — a dir TASK_3.2 never creates
#   GATE 3         exit 0 on no coverage rpt — zero tests passed an 80% gate
#   GATE 9         swift build, no Package.swift
#   security-scan  Release-iphonesimulator that CI never built
#   ios-ci.yml     | xcpretty masked xcodebuild's exit code
#
# The fix for each was easy. The fix for the CLASS is this script: audit the
# gates themselves for the shapes that produce silent passes, and run it in CI
# so the next one is caught at authoring time.
set -uo pipefail
RED='\033[0;31m'; GRN='\033[0;32m'; YEL='\033[1;33m'; BLU='\033[0;34m'; NC='\033[0m'
ISSUES=0
bad()  { printf "${RED}❌ %s${NC}\n" "$1"; ISSUES=$((ISSUES+1)); }
warn() { printf "${YEL}⚠️  %s${NC}\n" "$1"; }
ok()   { printf "${GRN}✅ %s${NC}\n" "$1"; }
hdr()  { printf "\n${BLU}━━━ %s ━━━${NC}\n" "$1"; }

hdr "1. Gates scanning hardcoded paths the build spec never creates"
# Any literal directory in a gate's grep must appear in BUILD_WORKFLOW's folder spec.
for lit in "Sources/" "Source/" "App/Sources"; do
  if grep -rn "grep.*[\"' ]${lit}" .claude/rules/*.md scripts/*.sh 2>/dev/null \
       | grep -v "gate-selfaudit" | grep -vE ':[0-9]+:\s*#' | grep -q .; then
    bad "a gate greps hardcoded '${lit}' — verify BUILD_WORKFLOW.md actually creates it"
    grep -rn "grep.*[\"' ]${lit}" .claude/rules/*.md scripts/*.sh 2>/dev/null \
      | grep -v "gate-selfaudit" | grep -vE ':[0-9]+:\s*#' | head -3
  fi
done
[ "$ISSUES" -eq 0 ] && ok "no gate greps a hardcoded source dir"

hdr "2. Scripts that exit 0 on 'could not evaluate'"
while IFS= read -r f; do
  # exit 0 within ~3 lines of a skip/not-found message
  if grep -B3 "exit 0" "$f" 2>/dev/null | grep -qiE "skipping|not found|no .* found|unavailable"; then
    if ! grep -q "gate-preflight\|GATE_INCONCLUSIVE\|exit 78" "$f"; then
      bad "$f exits 0 after a 'could not evaluate' branch — should exit 78 (INCONCLUSIVE)"
    fi
  fi
  # Reporting/utility scripts are not gates — they are allowed to exit 0 when
  # there is nothing to report. Only gates must distinguish PASS from UNKNOWN.
done < <(ls scripts/*.sh 2>/dev/null | grep -vE "gate-selfaudit|sync-plugins|context-savings-report|doc-discovery|new-worktree|context-slice-audit|config-staleness-check|session-watchdog|safe-launch|start|bootstrap|ensure-session|uikit-inventory|version-check|prd-contract-check|ui-visual-capture")
[ "$ISSUES" -eq 0 ] && ok "no script treats 'could not evaluate' as a pass"

hdr "3. Pipelines that mask a real exit code"
# xcodebuild|swift piped into a formatter without pipefail in scope
for f in $(ls scripts/*.sh .github/workflows/*.yml 2>/dev/null); do
  if grep -qE "(xcodebuild|swift (build|test)).*\|.*(xcpretty|xcbeautify|tee)" "$f" 2>/dev/null; then
    grep -q "pipefail\|PIPESTATUS\|gate_pipestatus" "$f" || \
      bad "$f pipes xcodebuild into a formatter with no pipefail/PIPESTATUS — build failures will read as success"
  fi
done
grep -q "pipefail" .github/workflows/ios-ci.yml 2>/dev/null && ok "CI workflow sets pipefail"

hdr "4. Gates referencing tooling the project doesn't use"
if grep -qn "swift build" .claude/rules/quality-gates.md 2>/dev/null; then
  if ! ls Package.swift >/dev/null 2>&1 && ! grep -rq "Package.swift" docs/workflow/ 2>/dev/null; then
    bad "quality-gates.md calls 'swift build' but nothing in the build spec creates a Package.swift"
  fi
fi

hdr "5. Referenced scripts that don't exist"
while IFS= read -r ref; do
  [ -f "$ref" ] || bad "referenced but missing: $ref"
done < <(grep -rhoE "scripts/[a-z0-9-]+\.sh" .claude/rules/*.md .claude/commands/*.md CLAUDE.md docs/BUILD_WORKFLOW.md docs/workflow/*.md 2>/dev/null | sort -u)

hdr "6. Agent roles referenced by team-config that have no agent file"
if [ -f .claude/agent-teams/team-config.json ]; then
  for r in $(python3 -c "
import json;d=json.load(open('.claude/agent-teams/team-config.json'))
rs=set()
for p in d.get('presets',{}).values():
    for a in p.get('agents',[]): rs.add(a['role'])
print(' '.join(sorted(rs)))" 2>/dev/null); do
    [ -f ".claude/agents/${r}.md" ] || bad "team-config preset references role '$r' with no .claude/agents/${r}.md"
  done
fi

hdr "7. Hooks invoking variables nothing sets"
while IFS= read -r v; do
  n=$(grep -rl "$v" .claude/hooks/*.sh scripts/*.sh 2>/dev/null | xargs -r grep -l "${v#\$}=" 2>/dev/null | wc -l | tr -d ' ')
  [ "${n:-0}" -eq 0 ] && bad "settings.json hook uses ${v} but no script in the repo assigns it"
done < <(python3 -c "
import json,re
try: d=json.load(open('.claude/settings.json'))
except Exception: raise SystemExit
cmds=[h['command'] for g in d.get('hooks',{}).values() for e in g for h in e.get('hooks',[])]
seen=set()
for c in cmds:
    for m in re.findall(r'\\\$([A-Z_][A-Z0-9_]*)', c):
        if m not in ('PATH','HOME','PWD','CLAUDE_PROJECT_DIR') and m not in seen:
            seen.add(m); print('\$'+m)" 2>/dev/null)

hdr "8. Skills with missing or malformed frontmatter (undiscoverable)"
# v25.2: two of the 83 SKILL.md files had NO frontmatter at all — no ---, no
# name:, no description:. Claude Code discovers skills by reading the
# description, so both were invisible: unmatched to any task, unlistable, and
# impossible to preload via a subagent's `skills:` field. Both were still
# counted in the "83 skills" claim and registered in settings.json. Five prior
# audits missed it because every check counted FILES and none ever validated
# their contents.
while IFS= read -r sk; do
  head -1 "$sk" | grep -q '^---$' || { bad "skill has no frontmatter block: $sk"; continue; }
  awk '/^---$/{c++;next} c==1&&/^name:/{f=1} END{exit !f}' "$sk" \
    || bad "skill frontmatter has no name: $sk"
  awk '/^---$/{c++;next} c==1&&/^description:/{f=1} END{exit !f}' "$sk" \
    || bad "skill frontmatter has no description (undiscoverable): $sk"
done < <(find .claude/skills -name SKILL.md 2>/dev/null)

hdr "9. Agent frontmatter using a field name the runtime ignores"
# v25.2: `tools:` is the subagent allowlist field. `allowed-tools:` is
# slash-command frontmatter and is silently dropped on an agent — so v25.1's
# "least privilege on 6 agents" never took effect, and ui-reviewer, which had
# only `allowed-tools:`, inherited EVERY tool. Misspelled frontmatter fails
# silently, which is why this needs a check rather than a convention.
for ag in .claude/agents/*.md; do
  [ -f "$ag" ] || continue
  awk '/^---$/{c++;if(c==2)exit;next} c==1&&/^allowed-tools:/{f=1} END{exit !f}' "$ag" \
    && bad "agent uses 'allowed-tools:' (ignored by the runtime) — use 'tools:': $ag"
  awk '/^---$/{c++;if(c==2)exit;next} c==1&&/^tools:/{f=1} END{exit !f}' "$ag" \
    || bad "agent declares no tools: — it inherits every tool: $ag"
done

hdr "10. Preset names referenced in prose that do not exist in team-config.json"
# v25.2: CLAUDE.md line 186 — the one file loaded on EVERY turn — pointed at
# presets 'full-build-team' and 'quality-team'. Neither existed: v25.1 renamed
# them to review-fanout / feature-fanout / docs-and-release and updated
# team-config.json and WORKING-EFFICIENTLY.md but not CLAUDE.md. Section 6
# above validates roles INSIDE presets; nothing validated preset names
# referenced from outside. Same blind-spot-one-level-up pattern ANALYSIS.md
# already flags as recurring — 5th occurrence.
if [ -f .claude/agent-teams/team-config.json ]; then
  REAL_PRESETS=$(python3 -c "
import json
try: d=json.load(open('.claude/agent-teams/team-config.json'))
except Exception: raise SystemExit
print(' '.join(d.get('presets',{}).keys()))" 2>/dev/null)
  for p in $REAL_PRESETS; do
    grep -rq -- "$p" CLAUDE.md docs/*.md .claude/commands/*.md 2>/dev/null \
      || bad "preset '$p' exists in team-config.json but is referenced nowhere — unreachable"
  done
  while IFS= read -r ref; do
    echo " $REAL_PRESETS " | grep -q " $ref " \
      || bad "prose references preset '$ref', which does not exist in team-config.json"
  done < <(grep -rhoE '\b(full-build-team|quality-team|[a-z]+-fanout|docs-and-release)\b' \
             CLAUDE.md docs/*.md .claude/commands/*.md 2>/dev/null | sort -u)
fi

hdr "11. Gates whose phase the scheduler never emits (v26.1, F-17)"
# conformance.sh section 3 asks "is this gate id CITED in workflow prose?" — and
# a citation is not a schedule. /go SECTION 2.1 takes its next task from
# PROGRESS.md, so a gate whose phase has no row there cannot run no matter how
# many files mention it. That is precisely how FW-18 (TASK_6.8, the only gate a
# screen can fail for being generic) and FW-19 (Phase 3.5, the only generative
# gate) shipped unreachable while conformance reported 60/60 green.
#
# F-01 made scripts/gen-progress.sh the single generator, so the question is now
# answerable mechanically: generate a PROGRESS.md and look for each gate's phase.
# The fix belongs here rather than in conformance.sh section 3 — that file is
# frozen, and this is the "silent-pass shape" audit, which is what an
# unreachable-but-green gate is.
if [ -f scripts/gen-progress.sh ] && [ -f .claude/gates/registry.json ]; then
  GENP="$(mktemp -t progress-audit.XXXXXX)"
  if bash scripts/gen-progress.sh --stdout >"$GENP" 2>/dev/null && [ -s "$GENP" ]; then
    ORDER=$(grep -m1 '^PHASE_ORDER:' "$GENP" | sed 's/^PHASE_ORDER: *//')
    while IFS='|' read -r gid phase; do
      [ -z "$gid" ] && continue
      [ "$phase" = "all" ] && continue          # not phase-scheduled by design
      # a top-level phase must be in PHASE_ORDER; a sub-phase (6.8) must exist
      # as a task row, because that is the granularity /go schedules at
      if echo " $ORDER " | grep -qE "[ →] ?${phase} ?[ →]"; then
        :
      elif grep -qE "^\| *${phase} \|" "$GENP"; then
        :
      else
        bad "$gid declares phase $phase — gen-progress.sh emits no row for it, so /go can never schedule it (cited in prose is not the same as reachable)"
      fi
    done < <(python3 -c "
import json
d = json.load(open('.claude/gates/registry.json'))
for g in d['gates']:
    if g.get('type') == 'retired': continue
    for p in g.get('phases', []):
        print(f\"{g['id']}|{p}\")" 2>/dev/null)
    ok=1
  else
    bad "gen-progress.sh could not produce a PROGRESS.md — gate reachability is unverifiable, which is not the same as verified"
  fi
  rm -f "$GENP"
fi

echo ""
if [ "$ISSUES" -eq 0 ]; then
  printf "${GRN}✅ gate self-audit clean — no silent-pass shapes detected${NC}\n"; exit 0
else
  printf "${RED}🚫 %s gate integrity issue(s). A gate that cannot fail is worse than no gate.${NC}\n" "$ISSUES"; exit 1
fi
