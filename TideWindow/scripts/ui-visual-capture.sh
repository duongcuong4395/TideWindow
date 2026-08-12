#!/bin/bash
# ui-visual-capture.sh — FW-GATE-16 (v25.0, NEW)
# ═══════════════════════════════════════════════════════════════════════════
# WHY THIS EXISTS
#
# This framework has shipped screenshot capture and visual_diff.py inside the
# `ios-simulator` skill since it was added. Neither is referenced by ANY UI
# task in BUILD_WORKFLOW.md, quality-gates.md, or ux-hig-enforcement.md.
# `.claude/agents/ui-reviewer.md` — the agent whose entire job is rating UI
# quality ⭐ to ⭐⭐⭐⭐⭐ — was declared `allowed-tools: Read, Grep`. It has been
# judging visual quality by reading source code.
#
# That is the single largest structural gap in the framework: it can generate
# UI, and it can lint UI, but it has never LOOKED at UI.
#
# This script closes the loop. It renders one screen across the four states
# that actually break iOS layouts, and leaves the PNGs where Claude must open
# them with the Read tool.
#
# ───────────────────────────────────────────────────────────────────────────
# v26.1 (F-02) — IT WAS PHOTOGRAPHING THE WRONG SCREEN
#
# Until v26.1 this script never built, installed or launched anything, and
# never navigated anywhere. `$SCREEN` appeared in exactly three roles: a
# directory name, a heading, and a log label. `shoot()` set the appearance and
# the content size, slept 2s, and screenshotted **whatever the simulator
# happened to be displaying** — in a real reproduction on a clean host, Apple's
# Settings app — then printed "✅ 4 captures".
#
# Every gate downstream of this file (FW-16 visual verification, FW-18
# aesthetic verdict, FW-19 visual language) reads those PNGs as evidence. All
# three were verifying nothing, confidently.
#
# Capture mode now: build → install → terminate → launch with `-screen <name>`
# → ASSERT the app is actually frontmost → only then shoot. If the app is not
# running after launch it fails loudly with the reason. A gate that cannot tell
# a rendered screen from the Settings app is not a gate.
#
# ── CONTRACT ON THE APP UNDER TEST ─────────────────────────────────────────
# The app MUST honour a `-screen <ScreenName>` launch argument by routing
# directly to that screen. `docs/workflow/PHASE_3.md` TASK_3.3 builds this into
# the App entry point. Without it there is no way to address a screen from
# outside the process, which is why v25.0–v26.0 silently skipped navigation.
#
# Usage:
#   bash scripts/ui-visual-capture.sh <Scheme> <ScreenName> [SimulatorName]
#   bash scripts/ui-visual-capture.sh --baseline <ScreenName>   # promote current → baseline
#   bash scripts/ui-visual-capture.sh --diff <ScreenName>       # compare vs baseline
#   bash scripts/ui-visual-capture.sh --verify <ScreenName>     # read the verdict back (v26.2, P1-4)
#
# CAPTURE IS NOT VERIFICATION. The capture run writes MANIFEST.md and exits 0;
# it is `--verify` that parses the STATUS: line and exits 1 while the four PNGs
# are unread. Both invocations are FW-16.
#
# Environment overrides (all optional):
#   APP_PATH       pre-built .app bundle — skips xcodebuild entirely
#   APP_BUNDLE_ID  bundle id, if it cannot be read from the bundle's Info.plist
#   VISUAL_NO_BUILD=1   reuse whatever is already installed on the simulator
#
# Output: .claude/visual/<ScreenName>/{light-default,dark-default,light-ax5,dark-ax5}.png
#         .claude/visual/<ScreenName>/MANIFEST.md   ← Claude reads this first
#
# Exit codes (v26.1, F-07):
#   0   PASS         4 renders captured
#   1   FAIL         built/installed/launched but the app is not on screen, or
#                    a capture failed — a real, actionable UI-gate failure
#   2   USAGE        called wrong from a shell
#   78  INCONCLUSIVE no xcrun, no bootable simulator, no scheme, no baseline —
#                    the check could not run. NEVER report this as a pass, and
#                    never as a FAIL either. Was `exit 3` until v26.1, which
#                    gate-run.sh mapped to FAIL.
# ═══════════════════════════════════════════════════════════════════════════

set -uo pipefail

RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; BLUE='\033[0;34m'; NC='\033[0m'

# ── v26.1 (F-07): three outcomes, not two ───────────────────────────────────
# This script used to `exit 3` with no xcrun, `exit 3` when --diff had no
# baseline, and `exit 1` when no simulator was booted. gate-run.sh maps every
# non-0/non-78 code to FAIL — so a CI box without Xcode, or a host whose
# simulator merely wasn't booted, was recorded as "the UI FAILED visual
# verification". A red gate for a machine that never rendered a pixel is worse
# than no gate: it teaches you to ignore the colour.
#
# scripts/lib/gate-preflight.sh exists for precisely this and, before v26.1,
# was sourced by test-coverage.sh and nothing else — not by FW-16, the gate the
# entire aesthetic chain (FW-18, FW-19) hangs off.
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
if [ ! -f "$SCRIPT_DIR/lib/gate-preflight.sh" ]; then
  echo "⊘ INCONCLUSIVE: scripts/lib/gate-preflight.sh not found next to this script." >&2
  echo "  Without it this gate cannot report INCONCLUSIVE, and a gate that can" >&2
  echo "  only say PASS or FAIL is the bug that library was written to retire." >&2
  exit 78
fi
# shellcheck source=lib/gate-preflight.sh
. "$SCRIPT_DIR/lib/gate-preflight.sh"
_GATE_NAME="FW-16 — Visual Verification"

MODE="capture"
case "${1:-}" in
  --baseline) MODE="baseline"; SCREEN="${2:-}" ;;
  --diff)     MODE="diff";     SCREEN="${2:-}" ;;
  --verify)   MODE="verify";   SCREEN="${2:-}" ;;
  # v26.7. "Is there a READ-AND-JUDGED capture for this screen?" — nothing more.
  # FW-16's registry check used to be a full re-capture, which overwrote
  # MANIFEST.md, so running the gate destroyed the verdict table that IS the
  # gate and then exited 0. --ensure never captures and never writes.
  --ensure)   MODE="ensure";   SCREEN="${2:-}" ;;
  *)          SCHEME="${1:-}"; SCREEN="${2:-}"; SIM="${3:-iPhone 16 Pro}" ;;
esac

if [ -z "${SCREEN:-}" ]; then
  echo "Usage: bash scripts/ui-visual-capture.sh <Scheme> <ScreenName> [Simulator]"
  echo "       bash scripts/ui-visual-capture.sh --baseline <ScreenName>"
  echo "       bash scripts/ui-visual-capture.sh --diff <ScreenName>"
  echo "       bash scripts/ui-visual-capture.sh --verify <ScreenName>"
  echo "       bash scripts/ui-visual-capture.sh --ensure <ScreenName>   # gate use: is one already read+judged?"
  exit 2
fi

OUT=".claude/visual/${SCREEN}"
BASE=".claude/visual/${SCREEN}/baseline"
mkdir -p "$OUT"

# ── Preflight — INCONCLUSIVE (78), never FAIL (1) ───────────────────────────
gate_require_cmd xcrun "this must be a macOS host with Xcode command line tools"

booted_udid() { xcrun simctl list devices booted 2>/dev/null | grep -oE '[0-9A-F-]{36}' | head -1; }

# ── Readiness polling — v26.2 (P3-17) ───────────────────────────────────────
# This script used to spend 18 SECONDS OF FIXED SLEEP per screen: `sleep 6`
# after boot, `sleep 4` before the frontmost assertion, and `sleep 2` before
# each of the four shots. Multiply by four states, by every screen at TASK_6.7,
# and by six compositions at Phase 3.5, and it is the largest wall-clock cost in
# the pipeline that is not a compile.
#
# A fixed sleep is wrong in both directions: too short on a cold CI box (the
# thing you are waiting for has not happened, and you photograph it anyway) and
# far too long on a warm laptop (you wait 6s for something that took 400ms).
# Polling is both faster and MORE correct — it waits for the condition itself.
#
# `poll_until <timeout-seconds> <description> <command...>` — returns 0 as soon
# as the command succeeds, 1 on timeout. The timeout is the old sleep with
# headroom, so the slow path is never worse than before.
poll_until() {
  local timeout="$1"; shift
  local what="$1"; shift
  local deadline=$(( $(date +%s) + timeout ))
  local delay=0.1
  while [ "$(date +%s)" -lt "$deadline" ]; do
    if "$@" >/dev/null 2>&1; then return 0; fi
    sleep "$delay"
    # Back off 0.1 → 0.2 → 0.4 → 0.8, capped: fast when the answer is
    # immediate, cheap when it is not.
    delay=$(awk -v d="$delay" 'BEGIN{d=d*2; print (d>0.8)?0.8:d}')
  done
  printf "${YELLOW}   (timed out after %ss waiting for %s)${NC}\n" "$timeout" "$what" >&2
  return 1
}

# Predicate form of booted_udid, for poll_until. Written as a function because
# `poll_until ... test -n "$(booted_udid)"` would expand ONCE, before polling
# started, and then re-test the same stale string forever — which is a poll that
# never polls, and it is how the first draft of this change passed instantly on
# a host with no simulator at all.
have_udid() { [ -n "$(booted_udid)" ]; }

# The simulator is ready when it reports Booted AND its SpringBoard is up.
# "Booted" alone is reached well before the device can install or render.
sim_ready() {
  xcrun simctl list devices 2>/dev/null | grep -q "$1.*Booted" || return 1
  xcrun simctl spawn "$1" launchctl print system 2>/dev/null | grep -q 'com.apple.SpringBoard'
}

# The app is up when launchd reports a live pid for its UIKitApplication job.
# This is the same probe the frontmost assertion already used — it just did not
# get to run until a fixed 4s had elapsed.
app_running() {
  local pid
  pid="$(xcrun simctl spawn "$1" launchctl list 2>/dev/null \
        | awk -v b="UIKitApplication:$2" 'index($3, b) == 1 {print $1; exit}')"
  [ -n "$pid" ] && [ "$pid" != "-" ]
}

# ── --baseline / --diff modes ───────────────────────────────────────────────
if [ "$MODE" = "baseline" ]; then
  mkdir -p "$BASE"
  cp "$OUT"/*.png "$BASE"/ 2>/dev/null && printf "${GREEN}✅ Baseline set for %s${NC}\n" "$SCREEN" \
    || { printf "${RED}❌ No captures to promote. Run a capture first.${NC}\n"; exit 1; }
  exit 0
fi

if [ "$MODE" = "diff" ]; then
  if [ ! -d "$BASE" ]; then
    gate_inconclusive "no baseline captured for screen '$SCREEN' — nothing to diff against" \
      "bash scripts/ui-visual-capture.sh --baseline $SCREEN"
  fi
  # ── v26.3 (F-25): this loop could not fail, and hid why ───────────────────
  # It was:
  #     python3 "$SIMSKILL" ... 2>/dev/null || echo "(visual_diff.py failed)"
  #     ...
  #     exit 0
  # Three defects in two lines. `2>/dev/null` threw away the reason — which for
  # three releases was `Error: Pillow not installed`, so nobody learned the
  # pixel diff had never run. `||` collapsed exit 1 (drift detected: the entire
  # purpose) into the same branch as a crash. And `exit 0` meant --diff
  # announced drift and then reported success to whatever ran it.
  #
  # Now: stderr is shown, the three outcomes are three outcomes, and the worst
  # result across the four renders is what this mode exits with.
  SIMSKILL=".claude/skills/quality/ios-simulator/scripts/visual_diff.py"

  if [ ! -f "$SIMSKILL" ]; then
    gate_inconclusive "visual_diff.py is missing from the ios-simulator skill" \
      "restore .claude/skills/quality/ios-simulator/scripts/visual_diff.py"
  fi
  if ! command -v python3 >/dev/null 2>&1; then
    # Same precedent as contrast-check.sh: no python3 is unevaluatable, not
    # clean. `cmp` was the old fallback and it answers a different question —
    # byte-identity, not "changed beyond a threshold" — so it cannot stand in.
    gate_inconclusive "python3 not available — cannot compare renders against the baseline" \
      "install python3, or compare .claude/visual/$SCREEN against $BASE by hand"
  fi

  DIFF_WORST=0
  DIFF_SEEN=0
  for f in "$OUT"/*.png; do
    n="$(basename "$f")"
    [ -f "$BASE/$n" ] || continue
    DIFF_SEEN=$((DIFF_SEEN + 1))
    printf "  ▸ %s\n" "$n"
    python3 "$SIMSKILL" "$BASE/$n" "$f" --output "$OUT/.diff/$n" 2>&1 | sed 's/^/    /'
    rc=${PIPESTATUS[0]}
    case "$rc" in
      0)  ;;                                        # within threshold
      78) [ "$DIFF_WORST" -eq 0 ] && DIFF_WORST=78 ;;
      *)  DIFF_WORST=1 ;;                           # drift, or a real error
    esac
  done

  if [ "$DIFF_SEEN" -eq 0 ]; then
    gate_inconclusive "no captured render matches a baseline file under $BASE" \
      "bash scripts/ui-visual-capture.sh <Scheme> $SCREEN && bash scripts/ui-visual-capture.sh --baseline $SCREEN"
  fi
  if [ "$DIFF_WORST" -eq 1 ]; then
    printf "${RED}❌ FW-GATE-16: %s drifted from its baseline.${NC}\n" "$SCREEN"
    echo "   Read $OUT/.diff/<render>/diff.png — changed pixels are painted red."
    echo "   If the change is intended: bash scripts/ui-visual-capture.sh --baseline $SCREEN"
  elif [ "$DIFF_WORST" -eq 78 ]; then
    printf "${YELLOW}⊘ FW-GATE-16: at least one render could not be compared.${NC}\n"
  else
    printf "${GREEN}✅ %s matches its baseline within threshold.${NC}\n" "$SCREEN"
  fi
  exit "$DIFF_WORST"
fi

# ── --verify mode (v26.2, P1-4) ─────────────────────────────────────────────
# FW-16's registry `pass:` reads "4 renders captured AND READ; capturing is not
# verifying." Up to v26.1 nothing enforced the second half: the capture path
# wrote MANIFEST.md, printed "NEXT (required): Read all four PNGs", and exited
# 0 — so an unread capture and a read one were indistinguishable to every
# caller, and the compensating control (FW-18) was itself off the schedule.
#
# This mode reads the verdict back. It is the second invocation of the gate,
# not a replacement for the first: capture, read the PNGs, fill the MANIFEST,
# then --verify. It deliberately cannot pass on a MANIFEST that only exists.
# ── --ensure: idempotent capture (v26.7) ────────────────────────────────────
# A completed verdict on disk means the four PNGs have already been read and
# judged. Re-capturing would supersede it for no reason — which is exactly how
# FW-16 destroyed its own evidence while reporting PASS.
if [ "$MODE" = "ensure" ]; then
  ENSURE_MANIFEST="$OUT/MANIFEST.md"
  if [ -f "$ENSURE_MANIFEST" ] && grep -q '^STATUS: \[x\]' "$ENSURE_MANIFEST"; then
    printf "${GREEN}▶ '%s' has a completed verdict — not re-capturing.${NC}\n" "$SCREEN"
    exit 0
  fi
  # --ensure NEVER captures. Capturing is a workflow step a human or Claude
  # drives — build, launch, screenshot, then READ four PNGs and write a verdict.
  # A gate that silently produced the artifact it grades would be marking its
  # own homework, which is the failure this whole gate exists to prevent.
  #
  # The two non-pass outcomes are DIFFERENT and must not be conflated (the
  # registry's own _outcomes contract: 78 = could not run, 1 = ran and failed):
  #
  #   nothing captured        -> 78. There is no artifact; the gate could not run.
  #   captured but unread     -> hand off to --verify, which exits 1. The artifact
  #                              exists and does not meet the bar. That is a FAIL,
  #                              and calling it INCONCLUSIVE would let an unread
  #                              capture hide in the same bucket as a machine
  #                              with no simulator.
  if [ -f "$ENSURE_MANIFEST" ]; then
    printf "${YELLOW}▶ '%s' was captured but the verdict is not complete.${NC}\n" "$SCREEN"
    exit 0
  fi

  gate_inconclusive \
    "nothing has ever been captured for screen '$SCREEN'" \
    "capture and read it first:  bash scripts/ui-visual-capture.sh <Scheme> $SCREEN  ->  Read all four PNGs  ->  fill MANIFEST.md"
fi

if [ "$MODE" = "verify" ]; then
  MANIFEST="$OUT/MANIFEST.md"
  if [ ! -f "$MANIFEST" ]; then
    gate_inconclusive "no MANIFEST.md for screen '$SCREEN' — nothing has been captured yet" \
      "bash scripts/ui-visual-capture.sh <Scheme> $SCREEN"
  fi
  MISSING_PNG=0
  for p in light-default dark-default light-ax5 dark-ax5; do
    [ -f "$OUT/$p.png" ] || MISSING_PNG=$((MISSING_PNG + 1))
  done
  if [ "$MISSING_PNG" -gt 0 ]; then
    gate_inconclusive "$MISSING_PNG of 4 PNGs missing under $OUT — the capture did not complete" \
      "bash scripts/ui-visual-capture.sh <Scheme> $SCREEN"
  fi

  STATUS_LINE="$(grep -m1 '^STATUS:' "$MANIFEST" || true)"
  if [ -z "$STATUS_LINE" ]; then
    printf "${RED}❌ FW-GATE-16 FAILED: %s has no STATUS: line.${NC}\n" "$MANIFEST"
    echo "   The MANIFEST was edited into a shape this gate cannot read. Recapture."
    exit 1
  fi

  # `[x]` / `[X]` / `[✓]` all count as ticked. An unticked STATUS is the whole
  # finding: the renders exist and nobody has said what is in them.
  is_ticked() { printf '%s' "$1" | grep -qiE '\[[xX✓]\]'; }
  PASS_MARK="$(printf '%s' "$STATUS_LINE" | sed -n 's/.*\(\[[^]]*\]\)[[:space:]]*PASS.*/\1/p')"
  FIX_MARK="$(printf '%s'  "$STATUS_LINE" | sed -n 's/.*\(\[[^]]*\]\)[[:space:]]*FIX REQUIRED.*/\1/p')"

  if is_ticked "$FIX_MARK"; then
    printf "${RED}❌ FW-GATE-16 FAILED: %s is marked FIX REQUIRED.${NC}\n" "$SCREEN"
    echo "   Recorded fixes:"
    awk '/^FIXES:/{f=1;next} f&&/^[[:space:]]*$/{exit} f' "$MANIFEST" | sed 's/^/   /'
    exit 1
  fi

  # ── Evidence integrity before verdict (v26.3, F-23) ───────────────────────
  # Placed AFTER the FIX REQUIRED branch on purpose: a recorded failure must
  # stay a failure. It is only a PASS that has to earn a distinct render set.
  DUP_LINE="$(grep -m1 '^DUPLICATE-PAIRS:' "$MANIFEST" || true)"
  if [ -z "$DUP_LINE" ]; then
    gate_inconclusive "MANIFEST.md predates the render-distinctness check (no DUPLICATE-PAIRS line)" \
      "bash scripts/ui-visual-capture.sh <Scheme> $SCREEN   # recapture, then re-verify"
  fi
  DUPS="$(printf '%s' "$DUP_LINE" | sed 's/^DUPLICATE-PAIRS:[[:space:]]*//')"
  if [ -n "$DUPS" ] && [ "$DUPS" != "none" ]; then
    ACCEPT="$(grep -m1 '^DISTINCTNESS-ACCEPTED:' "$MANIFEST" \
      | sed 's/^DISTINCTNESS-ACCEPTED:[[:space:]]*//' || true)"
    if [ "${#ACCEPT}" -lt 12 ]; then
      printf "${RED}❌ FW-GATE-16 FAILED: %s — the four renders are not four.${NC}\n" "$SCREEN"
      printf "   identical: %s\n" "$DUPS"
      echo "   Either the simulator override never applied, or the screen ignores"
      echo "   that axis — which is the defect this gate exists to catch."
      echo "   Verdict questions 5 (AX5 truncation) and 6 (dark mode) cannot be"
      echo "   answered from renders that are the same file twice."
      if [ -n "$ACCEPT" ]; then
        echo "   DISTINCTNESS-ACCEPTED needs a reason, not a bare tag."
      else
        echo "   If this is genuinely correct, record: DISTINCTNESS-ACCEPTED: <reason>"
      fi
      exit 1
    fi
    printf "${YELLOW}   ⚠️  distinctness exception accepted: %s${NC}\n" "$ACCEPT"
  fi

  if ! is_ticked "$PASS_MARK"; then
    printf "${RED}❌ FW-GATE-16 FAILED: %s captured but NOT verified.${NC}\n" "$SCREEN"
    printf "   %s\n" "$STATUS_LINE"
    echo "   Four renders exist and the verdict box is still empty. Capturing is"
    echo "   not verifying — that is this gate's entire premise. Read all four"
    echo "   PNGs with the Read tool, answer the 7 questions, tick STATUS, rerun."
    echo "   Files: $OUT/{light-default,dark-default,light-ax5,dark-ax5}.png"
    exit 1
  fi

  # PASS is ticked. A ticked box above a blank verdict table is the same
  # honour-system pass wearing a checkmark, so require the answers too.
  ANSWERED="$(awk '
    /^\| # \| Question \| Verdict \|/ {t=1; next}
    t && /^\|[[:space:]]*-/          {next}
    t && /^\|/ {
      n=split($0, c, "|")
      v=c[n-1]; gsub(/^[[:space:]]+|[[:space:]]+$/,"",v)
      if (length(v) > 0) a++
    }
    t && !/^\|/ {t=0}
    END {print a+0}' "$MANIFEST")"
  if [ "${ANSWERED:-0}" -lt 7 ]; then
    printf "${RED}❌ FW-GATE-16 FAILED: STATUS is ticked PASS but only %s of 7 verdict cells are filled.${NC}\n" "$ANSWERED"
    echo "   A tick above an empty table is the honour system with extra steps."
    exit 1
  fi

  printf "${GREEN}✅ FW-GATE-16 PASSED: %s — 4 renders captured AND read, 7/7 verdicts recorded.${NC}\n" "$SCREEN"
  exit 0
fi

# ── Capture mode ────────────────────────────────────────────────────────────
# v26.1 (F-08): an empty <Scheme> or <ScreenName> means the gate was never told
# WHAT to look at. That is unevaluatable (78), not failed (1) — and it must say
# which argument is missing. gate-run.sh eval's this as
# `bash scripts/ui-visual-capture.sh $SCHEME $SCREEN`; under `set -u` an unset
# SCHEME killed gate-run.sh itself before its own case statement ran, so the
# gate printed nothing at all and returned 1.
if [ -z "${SCHEME:-}" ]; then
  gate_inconclusive "no <Scheme> given — argument 1 is empty" \
    "SCHEME=<YourScheme> SCREEN=$SCREEN bash scripts/gate-run.sh FW-16"
fi

UDID="$(booted_udid)"
if [ -z "$UDID" ]; then
  printf "${BLUE}▶ Booting simulator: %s${NC}\n" "$SIM"
  xcrun simctl boot "$SIM" >/dev/null 2>&1 || true
  # v26.2 (P3-17): was `sleep 6`. Polls for the device to appear as booted, then
  # for SpringBoard, with a 30s ceiling — a cold CI box legitimately takes
  # longer than 6s, and a warm laptop is ready in well under one.
  poll_until 30 "simulator '$SIM' to boot" have_udid || true
  UDID="$(booted_udid)"
  # "Booted" is reached well before the device can install or render, so wait
  # for SpringBoard too. Skipping this is how a fixed sleep gets tuned upward
  # until it is long enough for the slowest machine anyone has tried.
  [ -n "$UDID" ] && poll_until 30 "SpringBoard on $UDID" sim_ready "$UDID" || true
fi
if [ -z "$UDID" ]; then
  gate_inconclusive "no simulator booted and '$SIM' could not be booted" \
    "xcrun simctl boot '$SIM'  — a host that cannot render has not failed the gate"
fi
printf "${BLUE}▶ Simulator: %s${NC}\n" "$UDID"

# ── Build → install → launch → NAVIGATE (v26.1, F-02) ───────────────────────
# Everything between here and shoot() is the fix. Before v26.1 this block did
# not exist and the four PNGs were of whatever was already on the device.

APP_PATH="${APP_PATH:-}"
DERIVED=".claude/visual/.derived"

if [ "${VISUAL_NO_BUILD:-0}" = "1" ]; then
  printf "${YELLOW}▶ VISUAL_NO_BUILD=1 — using the already-installed build${NC}\n"
elif [ -z "$APP_PATH" ]; then
  printf "${BLUE}▶ Building %s for the simulator${NC}\n" "$SCHEME"
  if ! xcodebuild -scheme "$SCHEME" -destination "id=$UDID" \
        -configuration Debug -derivedDataPath "$DERIVED" \
        CODE_SIGNING_ALLOWED=NO build > "$OUT/build.log" 2>&1; then
    printf "${RED}❌ FW-GATE-16 FAILED: build of scheme '%s' failed.${NC}\n" "$SCHEME"
    echo "   Last 20 lines of $OUT/build.log:"
    tail -20 "$OUT/build.log" | sed 's/^/   /'
    echo "   Not screenshotting. A render of the previous build is not evidence."
    exit 1
  fi
  APP_PATH="$(find "$DERIVED/Build/Products" -maxdepth 2 -name '*.app' -type d 2>/dev/null | head -1)"
fi

if [ "${VISUAL_NO_BUILD:-0}" != "1" ]; then
  if [ -z "$APP_PATH" ] || [ ! -d "$APP_PATH" ]; then
    printf "${RED}❌ FW-GATE-16 FAILED: no .app bundle found after building '%s'.${NC}\n" "$SCHEME"
    echo "   Looked under: $DERIVED/Build/Products"
    echo "   Set APP_PATH=<path to .app> if this project builds somewhere else."
    exit 1
  fi

  BUNDLE_ID="${APP_BUNDLE_ID:-$(plutil -extract CFBundleIdentifier raw -o - "$APP_PATH/Info.plist" 2>/dev/null)}"
  if [ -z "${BUNDLE_ID:-}" ]; then
    printf "${RED}❌ FW-GATE-16 FAILED: cannot read CFBundleIdentifier from %s.${NC}\n" "$APP_PATH/Info.plist"
    echo "   Set APP_BUNDLE_ID=<bundle id> and retry."
    exit 1
  fi

  printf "${BLUE}▶ Installing %s (%s)${NC}\n" "$(basename "$APP_PATH")" "$BUNDLE_ID"
  if ! xcrun simctl install "$UDID" "$APP_PATH" 2>"$OUT/install.log"; then
    printf "${RED}❌ FW-GATE-16 FAILED: simctl install failed.${NC}\n"
    sed 's/^/   /' "$OUT/install.log"
    exit 1
  fi
else
  BUNDLE_ID="${APP_BUNDLE_ID:-}"
  if [ -z "$BUNDLE_ID" ]; then
    printf "${RED}❌ VISUAL_NO_BUILD=1 requires APP_BUNDLE_ID to be set.${NC}\n"; exit 2
  fi
fi

# Navigate. `-screen <name>` is the contract the app entry point must honour
# (PHASE_3 TASK_3.3). Terminate first so a stale foreground state cannot be
# mistaken for a successful navigation.
printf "${BLUE}▶ Launching %s at screen '%s'${NC}\n" "$BUNDLE_ID" "$SCREEN"
xcrun simctl terminate "$UDID" "$BUNDLE_ID" >/dev/null 2>&1 || true
LAUNCH_OUT="$(xcrun simctl launch "$UDID" "$BUNDLE_ID" -screen "$SCREEN" 2>&1)"
LAUNCH_RC=$?
LAUNCH_PID="$(echo "$LAUNCH_OUT" | grep -oE '[0-9]+$' | head -1)"

if [ "$LAUNCH_RC" -ne 0 ] || [ -z "$LAUNCH_PID" ]; then
  printf "${RED}❌ FW-GATE-16 FAILED: could not launch %s.${NC}\n" "$BUNDLE_ID"
  echo "$LAUNCH_OUT" | sed 's/^/   /'
  exit 1
fi

# ── Assert the app is actually frontmost. Fail loudly, never silently. ──────
# The whole point of F-02: "a screenshot was taken" and "the app under test is
# on screen" are different claims, and only the second one is evidence.
# v26.2 (P3-17): was `sleep 4` then a single probe. Now the same probe, polled,
# with a 20s ceiling. Strictly more correct as well as faster: the old version
# declared a CRASH for any app that took longer than 4s to come up on a cold
# host, and waited the full 4s for one that was up in 300ms.
poll_until 20 "$BUNDLE_ID to come up" app_running "$UDID" "$BUNDLE_ID" || true
LIVE_PID="$(xcrun simctl spawn "$UDID" launchctl list 2>/dev/null \
  | awk -v b="UIKitApplication:$BUNDLE_ID" 'index($3, b) == 1 {print $1; exit}')"

if [ -z "$LIVE_PID" ] || [ "$LIVE_PID" = "-" ]; then
  printf "${RED}❌ FW-GATE-16 FAILED: %s is NOT running %ss after launch.${NC}\n" "$BUNDLE_ID" "20"
  echo "   It launched as PID $LAUNCH_PID and is gone — it crashed on startup,"
  echo "   most likely inside the '-screen $SCREEN' route."
  echo "   Refusing to capture: the four PNGs would show the home screen and"
  echo "   FW-16/FW-18/FW-19 would score them as if they were your UI."
  echo "   Logs: xcrun simctl spawn $UDID log show --last 2m --predicate 'process == \"$(basename "${APP_PATH:-$SCHEME}" .app)\"'"
  exit 1
fi
printf "${GREEN}▶ Frontmost: %s (pid %s) at screen '%s'${NC}\n" "$BUNDLE_ID" "$LIVE_PID" "$SCREEN"

# Two consecutive identical frames means the transition finished. Capped at 6s
# so a screen with a legitimately looping animation (the PRD mandates a 1.6s
# skeleton shimmer) cannot hang the gate — it shoots anyway, exactly as the old
# fixed sleep did, just without paying 2s when nothing is moving.
settle_screen() { # $1=udid
  local a="$(mktemp -t settle.XXXXXX)" b="$(mktemp -t settle.XXXXXX)"
  local deadline=$(( $(date +%s) + 6 ))
  xcrun simctl io "$1" screenshot --type=png "$a" >/dev/null 2>&1 || { rm -f "$a" "$b"; sleep 1; return 0; }
  while [ "$(date +%s)" -lt "$deadline" ]; do
    sleep 0.25
    xcrun simctl io "$1" screenshot --type=png "$b" >/dev/null 2>&1 || break
    if cmp -s "$a" "$b"; then rm -f "$a" "$b"; return 0; fi
    mv "$b" "$a"
  done
  rm -f "$a" "$b"
  return 0
}

SHOT_FAILURES=0
shoot() { # $1=appearance $2=type-size $3=label
  xcrun simctl ui "$UDID" appearance "$1" >/dev/null 2>&1 || true
  xcrun simctl ui "$UDID" content_size "$2" >/dev/null 2>&1 || true
  # v26.2 (P3-17): was `sleep 2` × 4 shots. An appearance or content-size change
  # re-lays-out and re-animates the whole UI, and what we are actually waiting
  # for is the screen to STOP CHANGING. Poll for two consecutive identical
  # frames instead of guessing 2s: correct on a slow host, ~0.3s on a fast one.
  settle_screen "$UDID"
  if xcrun simctl io "$UDID" screenshot --type=png "$OUT/$3.png" >/dev/null 2>&1; then
    printf "  ${GREEN}✅${NC} %s\n" "$3.png"
  else
    printf "  ${RED}❌${NC} %s failed\n" "$3.png"
    SHOT_FAILURES=$((SHOT_FAILURES + 1))
  fi
}

# ── Freeze the status bar (v26.3, F-23) ─────────────────────────────────────
# The clock ticks between captures, so two renders of an identical screen can
# differ by nothing but the minute. That defeats the distinctness check below
# (identical content reported as distinct) and it defeats `--baseline`/`--diff`,
# which would otherwise report drift on any run that crosses a minute boundary.
# The canonical 9:41 also makes the PNGs presentable as-is.
xcrun simctl status_bar "$UDID" override \
  --time "9:41" --batteryState charged --batteryLevel 100 \
  --cellularMode active --cellularBars 4 --wifiMode active --wifiBars 3 \
  >/dev/null 2>&1 || printf "${YELLOW}   (status bar override unavailable; captures include a live clock)${NC}\n"

echo "▶ Capturing 4 states for $SCREEN"
shoot light  medium                         "light-default"
shoot dark   medium                         "dark-default"
shoot light  accessibility-extra-extra-large "light-ax5"
shoot dark   accessibility-extra-extra-large "dark-ax5"

if [ "$SHOT_FAILURES" -ne 0 ]; then
  printf "${RED}❌ FW-GATE-16 FAILED: %s of 4 captures failed.${NC}\n" "$SHOT_FAILURES"
  echo "   A partial capture set is not evidence — three renders cannot show"
  echo "   an AX5 truncation that only appears in the fourth."
  exit 1
fi

# ── Distinctness (v26.3, F-23) ──────────────────────────────────────────────
# "4 captures" and "4 renders" are different claims, and until now only the
# first was checked. Measured against the HarnessApp fixture: a screen that
# hardcoded its colours produced light-default.png and dark-default.png with
# IDENTICAL md5s, and this script printed "✅ 4 captures". The four-render
# matrix had collapsed to three and the gate could not see it.
#
# Two renders being byte-identical means one of:
#   a) the appearance / content_size override did not apply — the matrix is
#      not being exercised at all, and questions 5 and 6 of the verdict table
#      cannot be answered from this evidence;
#   b) the screen genuinely ignores dark mode or Dynamic Type — which is the
#      defect FW-16 exists to catch, arriving as a silent pass.
# Both are findings. Capture reports; --verify decides (same split as P1-4).
#
# WHAT THIS CHECK CAN AND CANNOT SEE. Byte-identity is a SUFFICIENT signal that
# the matrix collapsed, not a necessary one. System chrome outside the app —
# the home indicator, the Dynamic Island edges — can differ between appearances
# even when the app's own pixels are identical, and that alone makes two PNGs
# differ. Measured on LowContrastScreen, whose content is entirely
# appearance-independent: light-ax5 == dark-ax5 was caught, while
# light-default vs dark-default differed by ~900 bytes of chrome alone.
#
# So: a reported duplicate is always real. A clean report is not proof the
# screen adapts — that judgment stays with verdict questions 5 and 6, where it
# belongs. A perceptual diff would not fix this either: chrome pixels are
# genuinely different pixels, so `visual_diff.py` would report them too. The
# real fix is cropping the app's own region, which is a judgment about layout
# rather than a comparison, and that is what the verdict table is for.
DUP_PAIRS=""
for pair in "light-default dark-default" "light-ax5 dark-ax5" \
            "light-default light-ax5"    "dark-default dark-ax5" \
            "light-default dark-ax5"     "dark-default light-ax5"; do
  a="${pair%% *}"; b="${pair##* }"
  if cmp -s "$OUT/$a.png" "$OUT/$b.png"; then
    DUP_PAIRS="${DUP_PAIRS}${DUP_PAIRS:+; }${a} == ${b}"
  fi
done
# cksum is POSIX and present everywhere this script runs; no shasum dependency.
DISTINCT_COUNT="$(for f in light-default dark-default light-ax5 dark-ax5; do
  cksum "$OUT/$f.png" 2>/dev/null | awk '{print $1"-"$2}'
done | sort -u | grep -c . || true)"

if [ -n "$DUP_PAIRS" ]; then
  printf "${YELLOW}⚠️  RENDER DISTINCTNESS: only %s of 4 renders differ${NC}\n" "$DISTINCT_COUNT"
  printf "${YELLOW}   identical: %s${NC}\n" "$DUP_PAIRS"
  echo "   Either the simulator override did not apply, or the screen ignores"
  echo "   that axis. --verify will FAIL on this until it is resolved or an"
  echo "   explicit DISTINCTNESS-ACCEPTED: <reason> is recorded in MANIFEST.md."
else
  printf "${GREEN}▶ Render distinctness: 4 of 4 differ${NC}\n"
fi

# reset the simulator to defaults so the next capture isn't polluted
xcrun simctl ui "$UDID" appearance light >/dev/null 2>&1 || true
xcrun simctl ui "$UDID" content_size medium >/dev/null 2>&1 || true
xcrun simctl status_bar "$UDID" clear >/dev/null 2>&1 || true

# ── Manifest: the instruction Claude must actually follow ───────────────────
#
# v26.7 FIX — a capture used to OVERWRITE a completed MANIFEST in silence.
#
# FW-16's registry `check` is a capture, so running the gate erased the verdict
# table that IS the gate and then exited 0. Two commits in this project recorded
# "FW-16 PASSED" over a blank manifest; the verdicts had been written, `--verify`
# had passed, and the phase sweep that followed quietly deleted them.
#
# New renders genuinely do need fresh eyes, so the template is still written —
# but a completed verdict is never destroyed. It is moved aside, loudly.
if [ -f "$OUT/MANIFEST.md" ] && grep -q '^STATUS: \[x\]' "$OUT/MANIFEST.md"; then
  cp "$OUT/MANIFEST.md" "$OUT/MANIFEST.superseded.md"
  printf "${YELLOW}▶ A COMPLETED verdict for '%s' was superseded by this capture.${NC}\n" "$SCREEN"
  printf "   Preserved: %s\n" "$OUT/MANIFEST.superseded.md"
  printf "   New pixels need a new read — the verdict below starts blank on purpose.\n"
fi

cat > "$OUT/MANIFEST.md" << MEOF
# Visual Capture — ${SCREEN}
> Captured $(date '+%Y-%m-%d %H:%M:%S') · scheme ${SCHEME} · sim ${UDID}

## Provenance — what is actually in these PNGs (v26.1)
| | |
|---|---|
| Bundle | \`${BUNDLE_ID}\` |
| Launched with | \`-screen ${SCREEN}\` |
| Frontmost pid | ${LIVE_PID} (asserted after launch, not assumed) |
| Distinct renders | ${DISTINCT_COUNT} of 4 |

RENDER-DISTINCTNESS: ${DISTINCT_COUNT} of 4
DUPLICATE-PAIRS: ${DUP_PAIRS:-none}

<!-- v26.3 (F-23). Two byte-identical PNGs mean the four-render matrix
collapsed: either the appearance / Dynamic Type override did not apply, or the
screen ignores that axis. \`--verify\` FAILS while DUPLICATE-PAIRS is anything
other than \`none\`. If the duplication is genuinely correct for this screen —
a full-bleed image with no adaptive colour and no text, say — record why, with
a real reason of at least 12 characters, on its own line, **unindented**:

    DISTINCTNESS-ACCEPTED: <your reason here>

The example above is indented on purpose: \`--verify\` anchors its search at the
start of a line (\`^DISTINCTNESS-ACCEPTED:\`), so this template cannot satisfy
its own check. A worked example that counts as the answer is how a gate ends up
passing on the strength of its own instructions.

An exception keyed to nothing is the check with extra steps. -->


Before v26.1 this block did not exist because there was nothing true to put in
it: the script never installed or launched anything, so the four PNGs were of
whatever the simulator was already showing. If you are reading a MANIFEST with
no Provenance table, the captures beneath it are not evidence of anything.

## ⛔ FW-GATE-16 IS NOT SATISFIED BY THIS FILE EXISTING

The gate is satisfied when you have **opened all four PNGs with the Read
tool** and written the verdict below. A capture nobody looks at is exactly
the state the framework was in before v25.0 — the capability existed and was
never used.

## Read these four, in order
- \`.claude/visual/${SCREEN}/light-default.png\`
- \`.claude/visual/${SCREEN}/dark-default.png\`
- \`.claude/visual/${SCREEN}/light-ax5.png\`   ← Dynamic Type AX5; truncation and overflow live here
- \`.claude/visual/${SCREEN}/dark-ax5.png\`

## Then answer, against \`.claude/context/design-direction.md\`

| # | Question | Verdict |
|---|---|---|
| 1 | Does this look like the **Visual Thesis**, or like the checklist? | |
| 2 | Any **Anti-Pattern** visibly violated? (name it) | |
| 3 | Is the primary action visually dominant without reading labels? | |
| 4 | Does the **density** match the decision (row height, section gap)? | |
| 5 | AX5: anything truncated, clipped, or overlapping? | |
| 6 | Dark mode: any element that vanishes or loses contrast? | |
| 7 | If this is the **Signature Moment**, does it land? If not, is it correctly unremarkable? | |

## Verdict
STATUS: [ ] PASS  [ ] FIX REQUIRED
FIXES:
- 

> Anything failing 1, 2 or 4 is a **design-direction** violation, not a lint
> finding — fix it against the direction document, don't just satisfy a gate.
MEOF

printf "${GREEN}✅ 4 captures + MANIFEST.md → %s${NC}\n" "$OUT"
printf "${YELLOW}▶ NEXT (required): Read all four PNGs and complete %s/MANIFEST.md${NC}\n" "$OUT"
printf "${YELLOW}  The gate is not passed until the verdict table is filled in.${NC}\n"
printf "${YELLOW}  Then prove it: bash scripts/ui-visual-capture.sh --verify %s${NC}\n" "$SCREEN"
printf "${YELLOW}  That second invocation exits 1 while STATUS is unticked (v26.2, P1-4).${NC}\n"
