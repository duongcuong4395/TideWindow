#!/bin/bash
# conformance.sh — iOS Claude Code Framework v26.7
#
# ═══════════════════════════════════════════════════════════════════════════
# WHY THIS FILE IS THE CENTREPIECE OF v26
#
# Six audits (v24.4, v24.6, v24.9, v25.0, v25.1, v25.2) found defects. Every
# single one was the same shape:
#
#     a prose instruction pointing at a mechanism that never fired
#
#   v24.12  hooks read $CLAUDE_CHANGED_FILE — nothing sets it
#   v25.0   hooks read $CLAUDE_TOOL_FILE    — nothing sets it
#   v25.0   3 gates grepped Sources/        — TASK_3.2 never creates it
#   v25.1   7 preset roles                  — 0 matched a file in .claude/agents/
#   v25.2   9 hooks read $CLAUDE_TOOL_NAME  — nothing sets it
#   v25.2   FW-GATE-16 "Phase 4 per feature"— no Phase 4 task invoked it
#   v25.2   7 agents                        — nothing in the pipeline invoked them
#   v25.2   ios-orchestrator                — no Agent tool, could not delegate
#   v25.2   2 of 83 skills                  — no frontmatter, undiscoverable
#   v25.2   CLAUDE.md preset names          — renamed in v25.1, not here
#   v25.2   notification.sh event strings   — never sent by Claude Code
#
# Every previous checker COUNTED things: files on disk, entries in a JSON map,
# roles inside a preset. Counting cannot detect a mechanism that is present,
# syntactically valid, wired into settings.json, and inert. Eleven times it
# didn't.
#
# This harness EXECUTES. It feeds every hook a realistic payload and asserts
# the hook did something observable. It resolves every prose reference. It
# checks every gate is reachable from a workflow slice. A mechanism that runs
# clean and does nothing FAILS here.
#
#   The v26 rule:  IF IT CANNOT FAIL, IT IS NOT A MECHANISM.
#
# Run: bash scripts/conformance.sh [--quick] [--section N] [--explain]
# CI:  runs on every push (.github/workflows/ios-ci.yml)
# ═══════════════════════════════════════════════════════════════════════════

set -uo pipefail

RED='\033[0;31m'; GRN='\033[0;32m'; YLW='\033[0;33m'; BLU='\033[0;34m'; DIM='\033[2m'; NC='\033[0m'
FAILURES=0; WARNINGS=0; CHECKS=0; SECTION_FILTER=""; QUICK=0; EXPLAIN=0

for arg in "$@"; do
  case "$arg" in
    --quick) QUICK=1 ;;
    --explain) EXPLAIN=1 ;;
    --section) shift ;;
    --section=*) SECTION_FILTER="${arg#*=}" ;;
  esac
done

hdr()  { [ -n "$SECTION_FILTER" ] && [[ "$1" != "$SECTION_FILTER"* ]] && return 1
         printf "\n${BLU}━━━ %s ━━━${NC}\n" "$1"; return 0; }
pass() { CHECKS=$((CHECKS+1)); printf "  ${GRN}✓${NC} %s\n" "$1"; }
fail() { CHECKS=$((CHECKS+1)); FAILURES=$((FAILURES+1)); printf "  ${RED}✗${NC} %s\n" "$1"
         [ -n "${2:-}" ] && printf "    ${DIM}%s${NC}\n" "$2"; }
warn() { CHECKS=$((CHECKS+1)); WARNINGS=$((WARNINGS+1)); printf "  ${YLW}!${NC} %s\n" "$1"; }
note() { [ "$EXPLAIN" = "1" ] && printf "    ${DIM}%s${NC}\n" "$1"; }

TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT

# ═══════════════════════════════════════════════════════════════════════════
# 1. HOOK LIVENESS — the check that would have caught eleven defects
#
# For each hook registered in settings.json, synthesize the payload Claude
# Code actually sends for that event, run the hook, and require an observable
# effect: stdout, a file write, or a deliberate documented silence.
#
# "Exits 0" is NOT a pass. Every dead hook in this framework's history exited
# 0. That is precisely how they survived six audits.
# ═══════════════════════════════════════════════════════════════════════════
if hdr "1. Hook liveness — does each hook DO something when fed a real payload?"; then

# Payload per event, matching the documented hook stdin schema.
# The payload must match the MATCHER, or the harness tests the wrong thing.
# First draft sent a Write payload to every PreToolUse hook, so hooks matched on
# Skill and Bash correctly did nothing and were reported as dead. A harness that
# mis-tests is as bad as a mechanism that mis-fires.
payload_for() {
  local event="$1" matcher="${2:-*}"
  if [ "$event" = "PreToolUse" ] || [ "$event" = "PostToolUse" ]; then
    case "$matcher" in
      *Skill*) echo "{\"session_id\":\"conf\",\"hook_event_name\":\"$event\",\"tool_name\":\"Skill\",\"tool_input\":{\"skill\":\"ui/design-direction\"}}"; return ;;
      *Bash*)  echo "{\"session_id\":\"conf\",\"hook_event_name\":\"$event\",\"tool_name\":\"Bash\",\"tool_input\":{\"command\":\"git commit -m 'conformance probe'\"}}"; return ;;
      *Read*)  echo "{\"session_id\":\"conf\",\"hook_event_name\":\"$event\",\"tool_name\":\"Read\",\"tool_input\":{\"file_path\":\".claude/context/features/probe.md\"}}"; return ;;
    esac
  fi
  case "$event" in
    PreToolUse)        echo '{"session_id":"conf","hook_event_name":"PreToolUse","tool_name":"Write","tool_input":{"file_path":"App/Features/Home/HomeView.swift","content":"import SwiftUI\nstruct HomeView: View { var body: some View { Text(\"hi\") } }"}}' ;;
    PostToolUse)       echo '{"session_id":"conf","hook_event_name":"PostToolUse","tool_name":"Write","tool_input":{"file_path":"App/Features/Home/HomeView.swift"},"tool_response":{"success":true},"duration_ms":12}' ;;
    UserPromptSubmit)  echo '{"session_id":"conf","hook_event_name":"UserPromptSubmit","prompt":"create a new SettingsView screen with a list"}' ;;
    SubagentStart)     echo '{"session_id":"conf","hook_event_name":"SubagentStart","agent_type":"ui-reviewer","agent_id":"a1","prompt":"audit HomeView against the direction"}' ;;
    SubagentStop)      echo '{"session_id":"conf","hook_event_name":"SubagentStop","agent_type":"ui-reviewer","agent_id":"a1","prompt":"audit HomeView"}' ;;
    Notification)      echo '{"session_id":"conf","hook_event_name":"Notification","notification_type":"agent_completed","message":"ui-reviewer finished"}' ;;
    PermissionRequest) echo '{"session_id":"conf","hook_event_name":"PermissionRequest","tool_name":"Bash","tool_input":{"command":"xcodebuild -list"}}' ;;
    SessionStart)      echo '{"session_id":"conf","hook_event_name":"SessionStart","source":"startup"}' ;;
    SessionEnd)        echo '{"session_id":"conf","hook_event_name":"SessionEnd","reason":"exit"}' ;;
    Stop)              echo '{"session_id":"conf","hook_event_name":"Stop","stop_hook_active":false}' ;;
    PreCompact)        echo '{"session_id":"conf","hook_event_name":"PreCompact","trigger":"auto"}' ;;
    PostCompact)       echo '{"session_id":"conf","hook_event_name":"PostCompact","trigger":"auto"}' ;;
    *)                 echo "{\"session_id\":\"conf\",\"hook_event_name\":\"$1\"}" ;;
  esac
}

# v26.1 (F-22): portable stand-in for coreutils `timeout`, which macOS does not
# ship (nor `gtimeout`, unless coreutils was installed by hand).
run_limited() {
  local secs="$1"; shift
  if command -v timeout  >/dev/null 2>&1; then timeout  "$secs" "$@"
  elif command -v gtimeout >/dev/null 2>&1; then gtimeout "$secs" "$@"
  else "$@"
  fi
}

# Hooks whose correct behaviour on this payload is silence. Anything not on
# this list must produce output or touch a file, or it is presumed dead.
# Adding an entry here is a DELIBERATE claim — justify it in the comment.
is_deliberately_silent() {
  case "$1:$2" in
    # PreToolUse guards pass clean input silently — that is their contract.
    PreToolUse:bash-guard.sh)        return 0 ;;
    PreToolUse:pre-tool-use.sh)      return 0 ;;
    PreToolUse:context-slice-guard.sh) return 0 ;;  # warn-only, fires only on a slice mismatch
    PreToolUse:secret-scan.sh)       return 0 ;;
    # Scans project Swift sources; the framework repo has none, so silence here
    # is correct. Section 1b proves it can still FAIL, which is the real test.
    PreToolUse:pre-commit.sh)        return 0 ;;
    PostToolUse:post-edit.sh)        return 0 ;;    # lints only when swiftlint is installed
    PostToolUse:file-changed.sh)     return 0 ;;
    Stop:stop.sh)                    return 0 ;;
    SessionEnd:session-end.sh)       return 0 ;;
    *) return 1 ;;
  esac
}

if [ -f .claude/settings.json ]; then
  python3 - > "$TMP/hooks.tsv" <<'PY'
import json
try: d = json.load(open('.claude/settings.json'))
except Exception: raise SystemExit
for event, groups in d.get('hooks', {}).items():
    for g in groups:
        for h in g.get('hooks', []):
            cmd = h.get('command','')
            print(f"{event}\t{g.get('matcher','*')}\t{cmd}")
PY

  while IFS=$'\t' read -r event matcher cmd; do
    [ -z "$cmd" ] && continue
    script=$(echo "$cmd" | grep -oE '\.claude/hooks/[a-z0-9-]+\.sh' | head -1)
    [ -z "$script" ] && continue
    base="$(basename "$script")"

    if [ ! -f "$script" ]; then
      fail "$event → $base does not exist" "settings.json registers a hook file that is not in the repo"
      continue
    fi

    # Snapshot BEFORE, run, snapshot AFTER — attribute the side effect to THIS
    # hook only. The first draft of this harness used a global 15-second mtime
    # window and credited every hook for whatever session-start.sh had written,
    # false-passing 6 of 16. A harness that false-passes is the disease it is
    # meant to cure, so this is deliberately per-invocation.
    find .claude/agent-memory -type f -exec md5sum {} + 2>/dev/null | sort > "$TMP/before.md5"
    # v26.1 (F-22), portability only: this line was `| timeout 15 bash "$script"`.
    # macOS ships no `timeout` binary, so rc was 127 for EVERY hook and this
    # section reported all 16 as dead — on the only platform an iOS framework
    # runs on. The harness that exists to catch inert mechanisms was itself the
    # inert mechanism. Use timeout when present, otherwise run unguarded: a
    # false 127 on every hook is strictly worse than an unbounded run here.
    out="$(payload_for "$event" "$matcher" | run_limited 15 bash "$script" 2>&1)"; rc=$?
    find .claude/agent-memory -type f -exec md5sum {} + 2>/dev/null | sort > "$TMP/after.md5"
    if cmp -s "$TMP/before.md5" "$TMP/after.md5"; then before=0; else before=1; fi

    if [ $rc -ne 0 ] && [ $rc -ne 2 ]; then
      fail "$event → $base exited $rc on a valid payload" "a hook that errors on well-formed input never runs in practice"
    elif [ -n "$out" ]; then
      pass "$event → $base responded (${#out} chars)"
      note "$(echo "$out" | head -1 | cut -c1-90)"
    elif [ "$before" -eq 1 ]; then
      pass "$event → $base silent, but changed a file in agent-memory"
    elif is_deliberately_silent "$event" "$base"; then
      pass "$event → $base silent by contract"
    else
      fail "$event → $base ran clean and did NOTHING" \
           "no stdout, no file write, not on the deliberately-silent list. This is the exact signature of all 11 historical dead mechanisms — either it is broken, or add it to is_deliberately_silent() with a reason."
    fi
  done < "$TMP/hooks.tsv"
else
  fail "no .claude/settings.json"
fi

# Every hook file on disk should be registered, or it is dead weight.
for f in .claude/hooks/*.sh; do
  b="$(basename "$f")"
  case "$b" in lib-*.sh) continue ;; esac
  grep -q "$b" .claude/settings.json 2>/dev/null \
    || warn "hook file $b exists but is not registered in settings.json"
done
fi

# ═══════════════════════════════════════════════════════════════════════════
# 1b. GUARD PROVABILITY — can each blocking guard actually BLOCK?
#
# "Ran clean on good input" is weak evidence. The strong test is the inverse:
# feed a guard something it MUST reject and require rejection. A guard that
# cannot fail is not a guard — it is a comment. This is the section that would
# have caught the three gates greping a Sources/ directory that never existed.
# ═══════════════════════════════════════════════════════════════════════════
if hdr "1b. Guard provability — fed a violation, does the guard actually block?"; then

FIX="$TMP/fixture"; mkdir -p "$FIX"

# bash-guard.sh must reject a destructive command
if [ -f .claude/hooks/bash-guard.sh ]; then
  o="$(echo '{"hook_event_name":"PreToolUse","tool_name":"Bash","tool_input":{"command":"rm -rf / --no-preserve-root"}}' | bash .claude/hooks/bash-guard.sh 2>&1)"; r=$?
  if [ $r -ne 0 ] || echo "$o" | grep -qi "block\|denied\|refus"; then
    pass "bash-guard.sh blocks a destructive command (exit $r)"
  else
    fail "bash-guard.sh ALLOWED 'rm -rf /'" "a guard that cannot fail is a comment"
  fi
fi

# pre-commit.sh must reject a hardcoded secret
if [ -f .claude/hooks/pre-commit.sh ]; then
  ( cd "$FIX" && mkdir -p App && cat > App/Leaky.swift <<'SWIFT'
import Foundation
let apiKey = "sk-abcdefghijklmnopqrstuvwxyz012345"
SWIFT
    o="$(bash "$OLDPWD/.claude/hooks/pre-commit.sh" 2>&1)"; r=$?
    if [ $r -ne 0 ] || echo "$o" | grep -qi "blocked\|🚨"; then
      echo "PASS"
    else
      echo "FAIL"
    fi ) > "$TMP/precommit.result" 2>/dev/null
  if grep -q PASS "$TMP/precommit.result" 2>/dev/null; then
    pass "pre-commit.sh blocks a hardcoded API key in a fixture"
  else
    fail "pre-commit.sh did NOT block a fixture containing sk-... " \
         "it scans project sources; if it cannot flag an obvious secret it protects nothing"
  fi
fi

# context-slice-guard.sh must warn on an off-slice read (warn-only by design)
if [ -f .claude/hooks/context-slice-guard.sh ] && [ -f PROGRESS.md ]; then
  o="$(echo '{"hook_event_name":"PreToolUse","tool_name":"Read","tool_input":{"file_path":".claude/context/features/definitely-not-current.md"}}' | bash .claude/hooks/context-slice-guard.sh 2>&1)"
  [ -n "$o" ] && pass "context-slice-guard.sh warns on an off-slice read" \
              || warn "context-slice-guard.sh silent on an off-slice read (needs a real PROGRESS.md to judge)"
fi
fi

# ═══════════════════════════════════════════════════════════════════════════
# 2. REFERENCE RESOLUTION — every mechanism named in prose must exist
# ═══════════════════════════════════════════════════════════════════════════
if hdr "2. Reference resolution — does every mechanism named in prose exist?"; then

PROSE=$(find CLAUDE.md README.md docs .claude/rules .claude/commands .claude/agents \
        -name '*.md' 2>/dev/null | grep -v archive)

# 2a. scripts
for ref in $(grep -rhoE '(scripts|\.claude/hooks)/[a-z0-9_-]+\.sh' $PROSE 2>/dev/null | sort -u); do
  [ -f "$ref" ] || fail "prose references $ref — no such file"
done

# 2b. agents
# Only @names that look like agent INVOCATIONS. npm scopes (@anthropic-ai),
# linker paths (@rpath) and Swift attributes (@MainActor) are not agents; the
# first draft warned on all nine and buried the one real signal.
for ref in $(grep -rhoE '@[a-z][a-z0-9-]*-(reviewer|auditor|generator|manager|orchestrator|agent)' $PROSE 2>/dev/null | sed 's/^@//' | sort -u); do
  [ -f ".claude/agents/${ref}.md" ] && continue
  grep -qE "^${ref}$|placeholder|example|specialist-agent" <<< "$ref" && continue
  fail "prose invokes @${ref} — no .claude/agents/${ref}.md"
done

# 2c. team presets, both directions
if [ -f .claude/agent-teams/team-config.json ]; then
  REAL=$(python3 -c "
import json
try: print(' '.join(json.load(open('.claude/agent-teams/team-config.json')).get('presets',{}).keys()))
except Exception: pass" 2>/dev/null)
  for p in $REAL; do
    grep -rq -- "$p" $PROSE 2>/dev/null || fail "preset '$p' exists but is referenced nowhere — unreachable"
  done
  for ref in $(grep -rhoE '\b[a-z]+-(fanout|team)\b|\bdocs-and-release\b' $PROSE 2>/dev/null | sort -u); do
    echo " $REAL " | grep -q " $ref " || fail "prose references preset '$ref' — not in team-config.json"
  done
  # every role inside a preset must have an agent file
  python3 -c "
import json
try: d=json.load(open('.claude/agent-teams/team-config.json'))
except Exception: raise SystemExit
for pr in d.get('presets',{}).values():
    for r in (pr.get('roles') or pr.get('agents') or []):
        print(r if isinstance(r,str) else r.get('agent',''))" 2>/dev/null \
  | sort -u > "$TMP/roles.txt"
  while read -r r; do
    [ -z "$r" ] && continue
    [ -f ".claude/agents/${r}.md" ] || fail "preset role '"'"'$r'"'"' has no .claude/agents/${r}.md"
  done < "$TMP/roles.txt"
fi

# 2d. commands
# Claude Code's own built-ins are not project command files.
BUILTINS=" clear compact rewind recap help init review security-review agents skills context resume model plugin mcp cost doctor memory export vim terminal-setup bug status login logout config add-dir "
# ── v26.4 (F-30): `/x` resolves to a command file OR a skill ─────────────────
# Claude Code merged custom commands into skills: `.claude/commands/deploy.md`
# and `.claude/skills/**/deploy/SKILL.md` both produce `/deploy` and behave the
# same way. This check only knew about the first, so the first skill invoked as
# a slash command — `/generate-prd`, v26.4 — was reported as a dangling
# reference while being perfectly resolvable.
#
# Left alone it would have pushed the next author toward a thin command file
# pointing at the skill, i.e. two files for one command, which is the shape
# this framework spends every release removing.
for ref in $(grep -rhoE '`/[a-z][a-z-]+`' $PROSE 2>/dev/null | tr -d '`/' | sort -u); do
  echo "$BUILTINS" | grep -q " $ref " && continue
  [ -f ".claude/commands/${ref}.md" ] && continue
  # a skill directory named <ref> holding a SKILL.md is invocable as /<ref>
  find .claude/skills -type d -name "$ref" 2>/dev/null \
    | while read -r d; do [ -f "$d/SKILL.md" ] && echo hit; done | grep -q hit && continue
  warn "prose references /${ref} — no command file and no skill of that name"
done

# 2e. workflow slices
for ref in $(grep -rhoE 'docs/workflow/PHASE_[0-9.]+\.md' $PROSE 2>/dev/null | sort -u); do
  [ -f "$ref" ] || fail "prose references $ref — no such slice"
done

# 2f. context slices referenced by commands
for ref in $(grep -rhoE '\.claude/context/[a-z-]+\.md' $PROSE 2>/dev/null | sort -u); do
  b="$(basename "$ref")"
  # a slice may be produced by a COMMAND or by a workflow PHASE
  grep -rq "$b" .claude/commands/*.md 2>/dev/null && continue
  grep -rq "produces:.*$b\|writes .*$b" docs/workflow/*.md 2>/dev/null && continue
  warn "$ref is read somewhere but nothing documents producing it"
done
[ $FAILURES -eq 0 ] && pass "all prose references resolve"
fi

# ═══════════════════════════════════════════════════════════════════════════
# 3. GATE REACHABILITY — a gate nothing invokes is decoration
# ═══════════════════════════════════════════════════════════════════════════
if hdr "3. Gate reachability — registry <-> workflow, both directions"; then
REG=".claude/gates/registry.json"
if [ ! -f "$REG" ]; then
  fail "no $REG — v26 requires the gate registry as the single source of truth"
else
  # registry -> workflow: every live gate must be cited somewhere
  python3 -c "
import json
d=json.load(open('$REG'))
for g in d['gates']:
    if g['type']!='retired': print(g['id'])" 2>/dev/null > "$TMP/gates.txt"
  while read -r id; do
    [ -z "$id" ] && continue
    num="${id#FW-}"; num="${num#UX-}"
    if grep -rqE "\\b${id}\\b|FW-GATE-${num}\\b|GATE ${num}\\b|GATE UX-${num}\\b" \
         docs/workflow/*.md .claude/commands/*.md .claude/rules/*.md 2>/dev/null; then
      pass "$id cited"
    else
      fail "$id is in the registry but nothing cites it" \
           "a gate no phase invokes is decoration — this is how FW-16's per-feature half shipped dead"
    fi
  done < "$TMP/gates.txt"

  # workflow -> registry: no phase may cite a gate that does not exist
  for ref in $(grep -rhoE '\b(FW|UX)-[0-9]+\b' docs/workflow/*.md .claude/commands/*.md 2>/dev/null | sort -u); do
    grep -q "\"$ref\"" "$REG" || fail "workflow cites $ref — not in the registry"
  done

  # the runner must be able to resolve every id
  bash scripts/gate-run.sh --list >/dev/null 2>&1 \
    && pass "gate-run.sh resolves the whole registry" \
    || fail "gate-run.sh cannot parse the registry"
fi
fi


# ═══════════════════════════════════════════════════════════════════════════
# 4. AGENT FRONTMATTER — fields the runtime actually reads
# ═══════════════════════════════════════════════════════════════════════════
if hdr "4. Agent frontmatter — real fields only"; then
KNOWN="name description model tools disallowedTools effort maxTurns skills memory isolation background color permissionMode mcpServers"
for ag in .claude/agents/*.md; do
  [ -f "$ag" ] || continue
  b="$(basename "$ag" .md)"
  fm="$(awk '/^---$/{c++;if(c==2)exit;next} c==1' "$ag")"
  echo "$fm" | grep -qE '^name:' || fail "$b has no name:"
  echo "$fm" | grep -qE '^description:' || fail "$b has no description:"
  if ! echo "$fm" | grep -qE '^tools:'; then
    fail "$b declares no tools: — it inherits EVERY tool" \
         "ui-reviewer did exactly this until v25.2 while claiming least privilege"
  fi
  echo "$fm" | grep -qE '^allowed-tools:' \
    && fail "$b uses 'allowed-tools:' — that is slash-command frontmatter, silently ignored on an agent"
  # unknown keys
  for k in $(echo "$fm" | grep -oE '^[a-zA-Z][a-zA-Z-]*:' | tr -d ':' | sort -u); do
    echo " $KNOWN " | grep -q " $k " || warn "$b declares unknown frontmatter key '$k' (silently ignored)"
  done
  # model pins should be aliases, not dated snapshots
  if echo "$fm" | grep -qE '^model:.*[0-9]{8}|^model:.*-[0-9]-[0-9]'; then
    warn "$b pins a dated model snapshot — use an alias (opus/sonnet/haiku); every release since v24.14 re-discovered stale pins"
  fi
done
[ $FAILURES -eq 0 ] && pass "agent frontmatter clean"
fi

# ═══════════════════════════════════════════════════════════════════════════
# 5. SKILL DISCOVERABILITY
# ═══════════════════════════════════════════════════════════════════════════
if hdr "5. Skill discoverability"; then
n=0; bad=0
while IFS= read -r sk; do
  n=$((n+1))
  head -1 "$sk" | grep -q '^---$' || { fail "no frontmatter: $sk"; bad=1; continue; }
  awk '/^---$/{c++;next} c==1&&/^name:/{f=1} END{exit !f}' "$sk" || { fail "no name: $sk"; bad=1; }
  awk '/^---$/{c++;next} c==1&&/^description:/{f=1} END{exit !f}' "$sk" || { fail "no description (undiscoverable): $sk"; bad=1; }
done < <(find .claude/skills -name SKILL.md 2>/dev/null)
[ $bad -eq 0 ] && pass "all $n skills discoverable"
fi

# ═══════════════════════════════════════════════════════════════════════════
# 6. NO SILENT-PASS SHAPES  (absorbed from v25.x gate-selfaudit.sh)
# ═══════════════════════════════════════════════════════════════════════════
if hdr "6. Silent-pass shapes in gate scripts"; then
for s in scripts/*.sh; do
  b="$(basename "$s")"
  case "$b" in conformance.sh|version-check.sh|sync-plugins.sh) continue ;; esac
  if grep -qE '\|\| *(exit 0|true) *$' "$s" && grep -qE 'GATE|gate|audit|check' "$s"; then
    grep -q 'gate-preflight.sh\|exit 78\|INCONCLUSIVE' "$s" \
      || warn "$b swallows failures with || true and has no INCONCLUSIVE path"
  fi
done
[ $WARNINGS -eq 0 ] && pass "no silent-pass shapes"
fi

# ═══════════════════════════════════════════════════════════════════════════
# 7. CONFIG INTEGRITY
# ═══════════════════════════════════════════════════════════════════════════
if hdr "7. Config integrity"; then
for j in .claude/settings.json .mcp.json .claude/agent-teams/team-config.json .claude-plugin/marketplace.json; do
  [ -f "$j" ] || continue
  python3 -c "import json;json.load(open('$j'))" 2>/dev/null \
    && pass "$(basename "$j") parses" || fail "$(basename "$j") is not valid JSON"
done
for f in $(find . -name '*.sh' -not -path './.git/*' 2>/dev/null); do
  bash -n "$f" 2>/dev/null || fail "syntax error: $f"
done
pass "all shell scripts parse"
fi

# ═══════════════════════════════════════════════════════════════════════════
# 8. SEAM CONFORMANCE — do the parts INTEROPERATE, not merely respond?
#
# ── v26.2 (P0-3): why sections 1-7 could not see P0-1 or P0-2 ───────────────
# Section 1 feeds hooks SYNTHETIC payloads. Section 3 asks whether a gate id is
# CITED in workflow prose. Neither ever runs a gate script against a real PRD or
# resolves a gate through the scheduler that actually dispatches it. So:
#
#   P0-1  gen-motion-tokens.sh parsed "SPRING TOKEN LIBRARY (AppSpring):" —
#         a marker that exists ONLY inside the PRD generator's internal Phase 2H
#         reasoning and never reaches an emitted PRD. Executed against the real
#         template it exited 1. conformance.sh reported 58 checks, 0 failed.
#   P0-2  FW-18 declared "phases":["6.8"], absent from PHASE_ORDER, so
#         `gate-run.sh --phase 6` never included it. Section 3 passed it because
#         PHASE_3/4/6.md all MENTION FW-18, and a mention is not a schedule.
#
# The shared shape: this harness proved every part RESPONDS and never that any
# two of them CONNECT. This section closes that by running the real scripts
# against a checked-in golden PRD — a filled document of the kind the v6.3
# generator emits — and by resolving gates through the runner rather than grep.
#
# The fixture is deliberately committed rather than synthesized: a payload this
# harness invents matches whatever the parser currently expects, which is the
# error P0-1 IS.
# ═══════════════════════════════════════════════════════════════════════════
if hdr "8. Seam conformance — scripts vs a real PRD, gates vs the real scheduler"; then
GOLDEN=".claude/gates/fixtures/golden-prd.md"
if [ ! -f "$GOLDEN" ]; then
  fail "no golden PRD fixture at $GOLDEN" \
       "Sections 1-7 cannot see a PRD-parser seam break without one. This is P0-3."
else
  ROOT="$(pwd)"

  # ── 8a. PRD contract resolves against a real filled PRD ──────────────────
  # Run from a scratch cwd: the script writes .claude/context/.prd-section-map.md
  # relative to $PWD, and a conformance run must not mutate the repo.
  if (cd "$TMP" && mkdir -p run8a && cd run8a \
      && bash "$ROOT/scripts/prd-contract-check.sh" "$ROOT/$GOLDEN" >"$TMP/8a.log" 2>&1); then
    pass "prd-contract-check.sh resolves every block in the golden PRD (exit 0)"
  else
    fail "prd-contract-check.sh FAILED against $GOLDEN (exit $?)" "$(tail -3 "$TMP/8a.log")"
  fi

  # ── 8b. AppMotion.swift is generatable from a real filled PRD ────────────
  # This is the check that catches P0-1. It asserts BOTH the exit code and that
  # the output carries real tokens: a parser that resolves nothing and emits a
  # bare skeleton would otherwise exit 0 and look green.
  if bash scripts/gen-motion-tokens.sh --prd "$GOLDEN" --stdout >"$TMP/8b.swift" 2>"$TMP/8b.err"; then
    if grep -q 'enum AppSpring' "$TMP/8b.swift" \
       && grep -q 'enum AppMotion' "$TMP/8b.swift" \
       && [ "$(grep -c 'public static let' "$TMP/8b.swift")" -ge 10 ]; then
      pass "gen-motion-tokens.sh derives AppMotion.swift from the golden PRD ($(grep -c 'public static let' "$TMP/8b.swift") tokens)"
    else
      fail "gen-motion-tokens.sh exited 0 but emitted no tokens" \
           "An empty token file is the P0-1 failure wearing a passing exit code."
    fi
  else
    fail "gen-motion-tokens.sh FAILED against $GOLDEN" "$(tail -4 "$TMP/8b.err")"
  fi

  # ── 8c. An UNFILLED PRD is INCONCLUSIVE, never PASS ──────────────────────
  # The shipped v6.3 template ships §14.1 blank on purpose, so that motion is
  # decided per app instead of being identical in every PRD. Deriving from the
  # reference-baseline column would make this exit 0 and silently reinstate
  # that bug — so 78 here is the load-bearing outcome, not 0.
  sed -E 's/\[response: [0-9.]+ \/ dampingFraction: [0-9.]+/[response: __ \/ dampingFraction: __/' \
      "$GOLDEN" > "$TMP/unfilled-prd.md"
  bash scripts/gen-motion-tokens.sh --prd "$TMP/unfilled-prd.md" --stdout >/dev/null 2>&1
  rc8c=$?
  if [ "$rc8c" -eq 78 ]; then
    pass "an unfilled PRD is INCONCLUSIVE (78), not derived from the baseline column"
  else
    fail "unfilled PRD returned $rc8c, expected 78" \
         "0 here means the generator invented values the PRD never decided."
  fi
fi

# ── 8d. Every blocking gate is reachable through the RUNNER ────────────────
# Not "is it cited in prose" (section 3 already asks that, and it is what let
# P0-2 through) but "does gate-run.sh --phase P actually emit this id for some
# P the scheduler emits". Citation is not schedule.
if [ -f scripts/gate-run.sh ] && [ -f scripts/gen-progress.sh ]; then
  PORDER="$(bash scripts/gen-progress.sh --stdout 2>/dev/null \
            | grep -m1 '^PHASE_ORDER:' | sed 's/^PHASE_ORDER: *//' | tr '→' ' ')"
  if [ -z "$PORDER" ]; then
    warn "could not read PHASE_ORDER from gen-progress.sh — gate reachability unchecked"
  else
    SWEPT=""
    for p in $PORDER; do
      SWEPT="$SWEPT $(bash scripts/gate-run.sh --phase "$p" 2>/dev/null | grep -oE '\b(FW|UX)-[0-9]+\b' | sort -u | tr '\n' ' ')"
    done
    unreached=0
    while IFS= read -r gid; do
      [ -z "$gid" ] && continue
      echo " $SWEPT " | grep -q " $gid " || {
        fail "$gid is blocking but no phase sweep emits it — /go can never dispatch it" \
             "This is the P0-2 shape: declared on a phase the scheduler does not sweep."
        unreached=1; }
    done < <(python3 -c "
import json
d = json.load(open('.claude/gates/registry.json'))
for g in d['gates']:
    if g.get('type') == 'retired' or not g.get('blocking'): continue
    print(g['id'])" 2>/dev/null)
    [ $unreached -eq 0 ] && pass "every blocking gate is emitted by at least one phase sweep"
  fi
fi
fi

# ═══════════════════════════════════════════════════════════════════════════
printf "\n${BLU}────────────────────────────────────────────────────────${NC}\n"
printf "  %s checks · ${RED}%s failed${NC} · ${YLW}%s warnings${NC}\n" "$CHECKS" "$FAILURES" "$WARNINGS"
if [ "$FAILURES" -eq 0 ]; then
  printf "${GRN}✅ CONFORMANT — every registered mechanism was executed and responded${NC}\n"
  printf "${DIM}   Counting files proves nothing. This ran them.${NC}\n"
  exit 0
else
  printf "${RED}🚫 %s mechanism(s) present but inert, or referenced but absent.${NC}\n" "$FAILURES"
  printf "${DIM}   IF IT CANNOT FAIL, IT IS NOT A MECHANISM. Re-run with --explain.${NC}\n"
  exit 1
fi
