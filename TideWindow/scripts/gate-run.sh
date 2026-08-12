#!/bin/bash
# gate-run.sh — v26.0 — uniform runner for every gate in .claude/gates/registry.json
#
# Before v26, running a gate meant knowing which of three places defined it and
# what shape it took: a script invocation, a prose checklist restated inside a
# phase task, or a "manual" instruction to self-attest into CHECKPOINT.md.
# There was no single way to ask "did gate N pass?" — which is why nobody
# noticed that seven numbered gates were never invoked by number at all.
#
# Usage:
#   bash scripts/gate-run.sh FW-11              run one gate
#   bash scripts/gate-run.sh --phase 4          run every gate for a phase
#   bash scripts/gate-run.sh --list             show the registry
#   bash scripts/gate-run.sh --unreachable      gates no workflow slice cites
#
# Exit: 0 PASS · 1 FAIL · 78 INCONCLUSIVE (never collapses to PASS)

set -uo pipefail
REG=".claude/gates/registry.json"
RED='\033[0;31m'; GRN='\033[0;32m'; YLW='\033[0;33m'; DIM='\033[2m'; NC='\033[0m'
[ -f "$REG" ] || { echo "no $REG"; exit 78; }

q() { python3 -c "
import json,sys
d=json.load(open('$REG'))
$1" 2>/dev/null; }

case "${1:---list}" in
  --list)
    q "
for g in d['gates']:
    ph=','.join(g.get('phases',[])) or '-'
    print(f\"{g['id']:<7} {g['type']:<8} phase {ph:<10} {g['name']}\")"
    ;;
  --phase)
    P="${2:?need a phase}"
    # ── v26.1 (F-06): a phase sweep must be able to fail ────────────────────
    # This loop ended in `|| true`, so `--phase N` exited 0 unconditionally —
    # including the run above, where FW-17 returned FAIL. Every CI step and
    # every /go phase-completion check that asked "did this phase's gates
    # pass?" got yes, always. Reproduced: `gate-run.sh --phase 3` printed
    # `✗ FAIL` for FW-17 and returned 0.
    # Precedence: FAIL(1) > INCONCLUSIVE(78) > PASS(0). A known failure is
    # more actionable than an unevaluatable one, and 78 must never be masked
    # by a later PASS.
    N_PASS=0; N_FAIL=0; N_INC=0; WORST=0
    FAILED_IDS=""; INC_IDS=""
    for id in $(q "
for g in d['gates']:
    if '$P' in g.get('phases',[]) or 'all' in g.get('phases',[]): print(g['id'])"); do
      bash "$0" "$id"; grc=$?
      case $grc in
        0)  N_PASS=$((N_PASS+1)) ;;
        78) N_INC=$((N_INC+1));  INC_IDS="$INC_IDS $id"
            [ "$WORST" -eq 0 ] && WORST=78 ;;
        *)  N_FAIL=$((N_FAIL+1)); FAILED_IDS="$FAILED_IDS $id"
            WORST=1 ;;
      esac
    done
    echo
    printf "${DIM}── phase %s ──${NC}\n" "$P"
    printf "  %s passed · %s failed · %s inconclusive\n" "$N_PASS" "$N_FAIL" "$N_INC"
    [ -n "$FAILED_IDS" ] && printf "  ${RED}FAIL:${NC}%s\n" "$FAILED_IDS"
    [ -n "$INC_IDS" ]    && printf "  ${YLW}INCONCLUSIVE:${NC}%s — not passes\n" "$INC_IDS"
    case "$WORST" in
      0)  printf "  ${GRN}phase %s: all gates passed${NC}\n" "$P" ;;
      78) printf "  ${YLW}phase %s: INCONCLUSIVE — do not mark this phase DONE${NC}\n" "$P" ;;
      *)  printf "  ${RED}phase %s: FAILED${NC}\n" "$P" ;;
    esac
    exit "$WORST"
    ;;
  --unreachable)
    for id in $(q "
for g in d['gates']:
    if g['type']!='retired': print(g['id'])"); do
      grep -rq "$id\|${id/FW-/FW-GATE-}\|GATE ${id#FW-}" docs/workflow/*.md .claude/commands/*.md 2>/dev/null \
        || printf "${YLW}unreachable${NC} %s — defined but no workflow slice cites it\n" "$id"
    done
    ;;
  *)
    ID="$1"
    NAME=$(q "print(next((g['name'] for g in d['gates'] if g['id']=='$ID'),''))")
    [ -z "$NAME" ] && { echo "unknown gate: $ID"; exit 78; }
    TYPE=$(q "print(next((g['type'] for g in d['gates'] if g['id']=='$ID'),''))")
    CHECK=$(q "print(next((g.get('check','') for g in d['gates'] if g['id']=='$ID'),''))")
    # v26.7 FIX. A gate may declare a SECOND, authoritative command. FW-16 has
    # carried `"verify"` since v26.2 and NOTHING IN THIS RUNNER EVER READ IT —
    # so every `gate-run.sh FW-16` ran the capture alone and exited 0 on four
    # PNGs nobody had opened. That is precisely the P1-4 defect the registry's
    # own note says was fixed: an unread capture and a read one were
    # indistinguishable to every caller.
    #
    # Worse in practice: FW-16's `check` RE-CAPTURES, and the capture used to
    # overwrite MANIFEST.md — so running the gate DESTROYED the verdict table
    # that is the gate, then reported PASS. Two commits in this project recorded
    # "FW-16 PASSED" over a blank manifest because of it.
    #
    # When `verify` exists it is the outcome. `check` still runs first (it is
    # what produces the artifact), but its exit code no longer decides anything.
    VERIFY=$(q "print(next((g.get('verify','') for g in d['gates'] if g['id']=='$ID'),''))")

    printf "${DIM}▶ %s — %s (%s)${NC}\n" "$ID" "$NAME" "$TYPE"
    case "$TYPE" in
      retired)
        SUP=$(q "print(next((g.get('superseded_by','') for g in d['gates'] if g['id']=='$ID'),''))")
        printf "  ${DIM}retired — superseded by %s${NC}\n" "$SUP"; exit 0 ;;
      script)
        [ -z "$CHECK" ] && { printf "  ${YLW}⊘ INCONCLUSIVE${NC} no check defined\n"; exit 78; }

        # ── v26.1 (F-08): check strings are TEMPLATES ────────────────────────
        # FW-16's is  `bash scripts/ui-visual-capture.sh $SCHEME $SCREEN`.
        # This file runs under `set -u`, so eval'ing that with SCHEME unset is
        # a FATAL shell error: gate-run.sh died on the spot with exit 1 and
        # printed NOTHING — not even the FAIL line, because the case below
        # never ran. Reproduced: `bash scripts/gate-run.sh FW-16` emitted one
        # dim header and returned 1. Indistinguishable from a failing UI.
        # A gate that was never told which screen to look at is unevaluatable.
        MISSING=""
        for v in $(printf '%s\n' "$CHECK" \
                   | grep -oE '\$\{?[A-Za-z_][A-Za-z0-9_]*\}?' | tr -d '${}' | sort -u); do
          eval "_val=\${$v:-}"
          [ -z "$_val" ] && MISSING="$MISSING $v"
        done
        if [ -n "$MISSING" ]; then
          printf "  ${YLW}⊘ INCONCLUSIVE${NC} — the check needs%s, which is unset.\n" "$MISSING"
          printf "  check: %s\n" "$CHECK"
          printf "  fix:  "
          for v in $MISSING; do printf "%s=<value> " "$v"; done
          printf "bash scripts/gate-run.sh %s\n" "$ID"
          printf "  ${DIM}Not a FAIL — the gate was never told what to look at.${NC}\n"
          exit 78
        fi

        # v26.1: capture instead of discarding. `>/dev/null 2>&1` meant every
        # FAIL was a bare exit code with no diagnosis, which is why nobody
        # noticed the seven ci-checks.sh flags all ran the same full sweep.
        LOG="$(mktemp -t gate-run.XXXXXX)"
        # The SUBSHELL is load-bearing. A bare `eval "$CHECK"` runs the check
        # string in THIS shell, so any check that ends in `exit N` terminates
        # gate-run.sh on the spot — skipping the case below, printing no verdict
        # line, printing no captured log, and leaking $LOG in $TMPDIR. Since
        # `exit 78` is the documented way for a script gate to report
        # INCONCLUSIVE, the runner silently swallowed exactly the outcome this
        # release exists to make visible: FW-17 emitted a 56-byte header, rc=78,
        # and not one word about why. Reproduced before fixing. (v26.1)
        # shellcheck disable=SC2086
        ( eval "$CHECK" ) >"$LOG" 2>&1; rc=$?
        if [ -n "$VERIFY" ]; then
          # The check produced the artifact; the verify decides. A check that
          # cannot even run (78) still short-circuits — there is nothing to
          # verify.
          if [ "$rc" -ne 78 ]; then
            ( eval "$VERIFY" ) >>"$LOG" 2>&1; rc=$?
          fi
        fi
        case $rc in
          0)  printf "  ${GRN}✓ PASS${NC}\n"; rm -f "$LOG"; exit 0 ;;
          78) printf "  ${YLW}⊘ INCONCLUSIVE${NC} — the check could not run. NOT a pass.\n"
              sed 's/^/  /' "$LOG"; rm -f "$LOG"; exit 78 ;;
          *)  printf "  ${RED}✗ FAIL${NC} (exit %s)\n" "$rc"
              sed 's/^/  /' "$LOG"; rm -f "$LOG"; exit 1 ;;
        esac ;;
      prompt|agent)
        printf "  ${YLW}⊘ REQUIRES MODEL JUDGMENT${NC} — rubric: %s\n" "$CHECK"
        printf "  ${DIM}Dispatch the rubric (type:prompt hook, or the named subagent for type:agent).${NC}\n"
        printf "  ${DIM}A shell runner cannot decide this and must not pretend to. Exiting 78.${NC}\n"
        exit 78 ;;
      inline)
        # ── v26.1 (F-10): inline gates returned 0 — a pass they never earned ──
        # UX-1…UX-6 are all `"blocking": true`. Every one of them printed a dim
        # "enforced inline by the phase task text" line and exited 0, having
        # evaluated nothing. Reproduced on v26.0: six blocking gates, six rc=0,
        # zero conditions checked. That is the registry's own _outcomes contract
        # inverted — "exit 0 — the check ran and the condition held" was being
        # returned for a check that did not run.
        #
        # `type:inline` means "a human/model enforces this from the task text".
        # A shell runner cannot observe that, which is the definition of
        # INCONCLUSIVE, and is already how `prompt` and `agent` behave three
        # lines up. Non-blocking inline entries are bookkeeping and stay at 0.
        SRC=$(q "print(next((g.get('source','') for g in d['gates'] if g['id']=='$ID'),''))")
        BLOCKING=$(q "print(next((str(g.get('blocking',False)) for g in d['gates'] if g['id']=='$ID'),'False'))")
        if [ "$BLOCKING" = "True" ]; then
          printf "  ${YLW}⊘ INCONCLUSIVE${NC} — blocking, but enforced inline by the phase task\n"
          printf "  text, which a shell runner cannot observe. See %s\n" "$SRC"
          printf "  ${DIM}Confirm it in CHECKPOINT.md against that file. Not a pass.${NC}\n"
          exit 78
        fi
        printf "  ${DIM}non-blocking, enforced inline by the phase task text — see %s${NC}\n" "$SRC"
        exit 0 ;;
    esac ;;
esac
