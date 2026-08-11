#!/bin/bash
# ci-checks.sh — iOS Claude Code Framework v26.7
# Run before every commit and in CI/CD pipeline
# Usage: bash scripts/ci-checks.sh [--strict]                 full sweep
#        bash scripts/ci-checks.sh --section <name>           one gate
#        bash scripts/ci-checks.sh --<name>                   one gate (registry form)
#
#   name → gate    force-unwrap → FW-4 · a11y → FW-6 · placeholders → FW-7
#                  architecture → FW-8 · copy → FW-10 · tokens → FW-11
#                  tap-targets → FW-12        (design-tokens aliases tokens)
#                  tells → FW-18 static half (v26.5) — defaults presented as
#                             decisions; the agent verdict is the other half
#                  contrast → FW-6 (WCAG AA from the PRD Section 0.3 palette;
#                             also run inside --section a11y. v26.2, P1-9)
#                  motion-tokens → UX-4 (AppMotion.swift vs the PRD Section 14)
#
# Exit code: 0 = pass, 1 = failures found, 2 = bad argument, 78 = INCONCLUSIVE
#
# v25.0 additions: §6 tap-target check (real implementation of FW-GATE-12,
# which previously had none), hardcoded-font-size check (the half of
# FW-GATE-11 that no script implemented), and a --section flag so a single
# gate can be run in isolation without the full sweep.

set -euo pipefail

# ─── v25.0 CRITICAL FIX: set -e + pipefail vs. a CLEAN codebase ──────────────
# Every check here is of the form  X=$(grep ... | grep -v ... | wc -l).
# Under `pipefail`, a leading grep that finds NOTHING returns 1, the whole
# pipeline returns 1, the assignment returns 1, and `set -e` kills the script
# on the spot — silently, with exit code 1 and no message.
#
# Consequence before this fix: on a codebase that is actually COMPLIANT (zero
# force-unwraps — i.e. exactly what this framework demands), ci-checks.sh
# aborted at the very first check and reported FAILURE with no output. It only
# ever ran to completion on a dirty codebase. Reproduce on the v24.14 script
# with a 2-file clean fixture: it stops right after `FORCE_UNWRAP=0`.
#
# Fix: every counting substitution now ends in `|| true`. Verified by running
# the full sweep against a clean fixture and seeing all 7 sections execute.
# ─────────────────────────────────────────────────────────────────────────────

# ─── ARGUMENT PARSING (v26.1, fixes F-03) ────────────────────────────────────
# Before v26.1 this was:  STRICT=${1:-""}; if [ "$1" = "--section" ] ...
# Anything that was not literally `--section` landed in $STRICT and fell through
# to the FULL sweep. .claude/gates/registry.json invoked this script with SEVEN
# flags that no branch parsed — --force-unwrap --a11y --placeholders
# --architecture --copy --tokens --tap-targets — so FW-4, 6, 7, 8, 10, 11 and 12
# each ran every check in the file and reported the aggregate verdict. Seven
# distinct gates were one gate wearing seven names: a force-unwrap made the
# accessibility gate fail, and a clean force-unwrap scan could not make FW-4
# pass on its own. An unknown flag now exits 2 instead of silently sweeping.
# ── v26.4 (F-28): one flag per invocation was one flag too few ───────────────
# This was a single-argument `case`, so exactly ONE flag was ever honoured:
# `--strict --section a11y` set STRICT and silently discarded the section, and
# `--section a11y --strict` set the section and silently discarded the
# strictness. Nothing complained either way.
#
# It became load-bearing the moment contrast-check.sh grew a `--strict` of its
# own, because FW-6's contrast half is only reachable through `--section a11y`
# or `--section contrast` — the full sweep does not call run_a11y. A flag that
# exists on the script the gate calls, and cannot be reached through the gate,
# is the inert-mechanism shape this framework keeps finding.
#
# Now a loop. F-03's rule is intact: an argument no branch parses exits 2
# rather than falling through to a full sweep.
STRICT=""
SECTION=""
while [ $# -gt 0 ]; do
  case "$1" in
    --strict)  STRICT="--strict"; shift ;;
    --section)
      SECTION="${2:-}"
      if [ -z "$SECTION" ]; then
        echo "ci-checks.sh: --section requires a name" >&2
        echo "  sections: force-unwrap · a11y · placeholders · architecture · copy ·" >&2
        echo "            tokens (alias design-tokens) · tap-targets · contrast · motion-tokens" >&2
        exit 2
      fi
      shift 2 ;;
    --force-unwrap|--a11y|--placeholders|--architecture|--copy|--tokens|--tap-targets|--design-tokens|--contrast|--tells)
      SECTION="${1#--}"; shift ;;
    *)
      echo "ci-checks.sh: unknown argument '$1'" >&2
      echo "  usage: bash scripts/ci-checks.sh [--strict]" >&2
      echo "         bash scripts/ci-checks.sh [--strict] --section <name>" >&2
      echo "         bash scripts/ci-checks.sh [--strict] --<name>" >&2
      echo "  sections: force-unwrap · a11y · placeholders · architecture · copy ·" >&2
      echo "            tokens (alias design-tokens) · tap-targets · contrast" >&2
      echo "  Refusing to run the full sweep for an argument nobody parsed —" >&2
      echo "  that is what made seven gates indistinguishable before v26.1." >&2
      exit 2 ;;
  esac
done
FAILURES=0
WARNINGS=0
APP_DIR="${APP_DIR:-$(find . -name "*.xcodeproj" -maxdepth 3 | head -1 | sed 's/\.xcodeproj//')}"
APP_DIR="${APP_DIR:-.}"
# v25.0: a scan over zero files is not a pass. Every grep below reports on
# $SCAN_ROOT; if it holds no Swift, say so loudly instead of printing green.
# ── v26.1 (F-18): 20 scans took `.`, not this variable ──────────────────────
# The preflight below resolves and announces SCAN_ROOT honestly, then twenty
# `grep -rn ... --include="*.swift" .` calls ignored it and walked the CURRENT
# DIRECTORY instead. Reproduced: APP_DIR=<clean 1-file app>, cwd=<a tree with
# violations> printed `Scanning 1 Swift file(s) under '<clean>'` and then five
# failures from a file that is not in that tree. The audit found two of these
# (F-18 cites L283/L291); there were twenty.
# Same family as the v24.x bug where an unscanned directory reported PASS —
# the tree named in the report must be the tree that was read.
SCAN_ROOT="${APP_DIR:-.}"
SWIFT_FILE_COUNT=$(find "$SCAN_ROOT" -name '*.swift' -not -path '*/.build/*' 2>/dev/null | wc -l | tr -d ' ' || true)

RED='\033[0;31m'
YELLOW='\033[1;33m'
GREEN='\033[0;32m'
BLUE='\033[0;34m'
NC='\033[0m'

pass() { echo -e "${GREEN}✅ $1${NC}"; }
fail() { echo -e "${RED}❌ $1${NC}"; FAILURES=$((FAILURES + 1)); }
warn() { echo -e "${YELLOW}⚠️  $1${NC}"; WARNINGS=$((WARNINGS + 1)); }
header() { echo -e "\n${BLUE}━━━ $1 ━━━${NC}"; }

# ─── SCAN SCOPE GUARD (v25.0) ────────────────────────────────────────────────
header "Scan Scope"
if [ "$SWIFT_FILE_COUNT" -eq 0 ]; then
  fail "No .swift files found under '$SCAN_ROOT' — every grep gate below would report a vacuous PASS. Set APP_DIR and re-run."
  echo -e "${RED}   (This is the v24.x bug class: gates that scan nothing always look green.)${NC}"
  exit 1
fi
pass "Scanning $SWIFT_FILE_COUNT Swift file(s) under '$SCAN_ROOT'"

# ═══ SECTION FUNCTIONS ═══════════════════════════════════════════════════════
# Each maps 1:1 to a registry.json gate so `--<name>` runs exactly that gate's
# checks and nothing else. They are also called from the full sweep below.

# ── v26.1 (F-12): the FW-11 escape hatch, keyed ──────────────────────────────
# All three FW-11 scans filtered `grep -v '//\|...'`, which drops every line
# CONTAINING a comment. So `.font(.system(size: 34))  // title` was exempt, and
# the advertised `// DESIGN: <reason>` tag bought exactly what `// x` bought.
# Reproduced on v26.0: three hardcoded 34pt fonts in one file, ONE counted.
#
# A line is now exempt only if it is itself commented out, or carries an
# explicit `// DESIGN: <reason>` with a reason of substance. `// DESIGN:
# signature — ...` is the exception the `ui/signature-effects` skill tells
# Claude to use for the one screen allowed to break the token ban, and it is
# honoured ONLY when design-direction.md actually declares a Signature Moment.
# An exception keyed to nothing is the token ban with extra steps.
fw11_signature_declared() {
  local dd=".claude/context/design-direction.md"
  [ -f "$dd" ] || return 1
  awk '/^## Signature Moment/{f=1;next} /^## /{f=0} f' "$dd" \
    | grep -q '[^[:space:]]'
}

# ── v26.3 (F-24): the window scans could not tell code from prose ────────────
# F-12/P1-8 taught the FW-11 greps that a commented-out line is not a
# violation. The three checks that WINDOW-SCAN instead of grepping — the
# unlabelled-icon scan, the tap-target scan, and the accessibilityHidden scan —
# never learned it, because they read raw lines and have no filter at all.
#
# Reproduced against .claude/gates/fixtures/HarnessApp: a doc comment that
# merely NAMED the SF Symbol initialiser in prose was counted as an unlabelled
# icon. 3 violations reported, 1 real.
#
# Both directions are wrong, and the second is worse:
#   false POSITIVE — a comment mentioning the pattern becomes a violation
#   false NEGATIVE — a comment mentioning `accessibilityLabel` or `Text(`
#                    inside the window SUPPRESSES a real violation
# A gate that can be switched off by writing the right word in a comment is
# not a gate. Comment-only lines are now excluded as candidates AND as window
# evidence, in both awks. Same fix, third and fourth copies.
#
# Trailing comments on real code lines are deliberately still scanned: the line
# is code. The keyed escape hatches (`// DESIGN:`, `// TAPTARGET:`) remain the
# way to sanction one, and they are matched on the code line itself.

# stdin: `grep -rn` / `grep -B` style hits · stdout: hits whose CODE is not a comment
# Handles both separators grep emits: `path:line:code` and `path-line-code`.
drop_comment_lines() {
  awk '{ code=$0; sub(/^[^:]*[:-][0-9]+[:-]/, "", code)
         if (code !~ /^[[:space:]]*\/\//) print }'
}

# stdin: `grep -rn` hits · stdout: the hits that are real violations
fw11_filter() {
  local sig=0; fw11_signature_declared && sig=1
  awk -v sig="$sig" '
    { code=$0; sub(/^[^:]*:[0-9]+:/,"",code) }
    code ~ /^[[:space:]]*\/\// { next }                       # commented-out code
    {
      i=index(code,"// DESIGN:")
      if (i>0) {
        reason=substr(code,i+10)
        gsub(/^[[:space:]]+|[[:space:]]+$/,"",reason)
        if (length(reason) < 12) {
          print $0 "   <- // DESIGN: needs a reason, not a bare tag"; next }
        if (tolower(reason) ~ /signature/ && sig==0) {
          print $0 "   <- claims the signature exception, but design-direction.md declares no Signature Moment"; next }
        next                                                  # sanctioned
      }
    }
    { print }
  '
}

# --- FW-11: hardcoded UI values (font sizes, colours, animation durations) ---
run_tokens() {
header "Design Tokens — FW-11"

FONT_HITS=$(grep -rn '\.font(\.system(size:\|\.font(Font\.system(size:\|UIFont\.systemFont(ofSize:' \
  --include="*.swift" "$SCAN_ROOT" 2>/dev/null \
  | grep -v 'Test\|Mock\|SKILL\|AppFonts' | fw11_filter || true)
# grep -c exits 1 on zero matches and this file is `set -euo pipefail`,
# so the `|| true` is load-bearing: without it a CLEAN tree aborted the
# script mid-section. Caught by running the clean case, not by reading.
HARDCODED_FONT=$(printf '%s' "$FONT_HITS" | grep -c . || true)
if [ "$HARDCODED_FONT" -gt "0" ]; then
  fail "Hardcoded font sizes: $HARDCODED_FONT — breaks Dynamic Type. Use AppFonts / .font(.body) etc, or tag // DESIGN: <reason>"
  printf '%s\n' "$FONT_HITS" | head -5
else
  pass "No untagged hardcoded font sizes"
fi

COLOR_HITS=$(grep -rn 'Color(#\|Color(red:\|Color(hue:\|\.init(red:' --include="*.swift" "$SCAN_ROOT" 2>/dev/null \
  | grep -v 'Test\|Mock\|SKILL\|AppColors' | fw11_filter || true)
HARDCODED_COLOR=$(printf '%s' "$COLOR_HITS" | grep -c . || true)
# ── v26.2 (P1-7): warn → fail ────────────────────────────────────────────────
# FW-11 is "Hardcoded UI Values Ban" and it could not ban two thirds of them.
# Fonts failed; colours and animation only warned — and `warn()` increments
# $WARNINGS, which the section exit line never reads:
#     [ "$FAILURES" -eq 0 ] && exit 0 || exit 1
# So `Color(red:)` and `.easeInOut(duration:)` — the two constructs that most
# directly break a locked design direction — were literally unable to fail the
# gate written to stop them. A rule that cannot fail is a suggestion.
if [ "$HARDCODED_COLOR" -gt "0" ]; then
  fail "Hardcoded color values: $HARDCODED_COLOR — breaks the design direction. Use AppColors tokens, or tag // DESIGN: <reason>"
  printf '%s\n' "$COLOR_HITS" | head -5
else
  pass "No untagged hardcoded colors"
fi

ANIM_HITS=$(grep -rn '\.easeInOut(duration:\|\.linear(duration:\|\.spring(response:' --include="*.swift" "$SCAN_ROOT" 2>/dev/null \
  | grep -v 'AppMotion\|AppSpring\|AppDuration\|Test\|Mock\|SKILL\.md\|SkeletonView\|repeatForever' \
  | fw11_filter || true)
HARDCODED_ANIM=$(printf '%s' "$ANIM_HITS" | grep -c . || true)
if [ "$HARDCODED_ANIM" -gt "0" ]; then
  # v26.2 (P1-7): warn → fail. PRD motion rule H-02 already says FORBIDDEN:
  # .animation(.easeIn), Animation.linear, withAnimation { }. A FORBIDDEN that
  # exits 0 is a preference.
  fail "Hardcoded animation in $HARDCODED_ANIM places — PRD rule H-02 forbids these. Use AppMotion presets, or tag // DESIGN: <reason>"
  printf '%s\n' "$ANIM_HITS" | head -5
else
  pass "All animation goes through AppMotion tokens"
fi
}

# --- FW-12: minimum tap target, multi-line aware ---
run_tap_targets() {
header "Tap Targets — FW-12"
# Strategy: find every .frame( with a fixed width/height under 44, then look at
# a 6-line window around it for an interactive modifier or a compensating
# minWidth/minHeight/contentShape. Line-local greps cannot do this; awk can.
# v26.1: one awk invocation PER FILE. It used to be `xargs -r awk`, but the
# analysis lives in END, which runs once for the whole argument list — with
# F[] keyed by FNR, every file overwrote the previous one's lines and FILENAME
# reported only the last file. A multi-file project was scanned as one file.
TAP_VIOLATIONS=$(find "$SCAN_ROOT" -name '*.swift' -not -path '*/.build/*' 2>/dev/null \
  | grep -v 'Test\|Mock' \
  | while IFS= read -r swiftfile; do awk '
    function is_comment(s) { return s ~ /^[[:space:]]*\/\// }   # v26.3 F-24
    { F[FNR]=$0 }
    END {
      for (i=1; i<=FNR; i++) {
        line = F[i]
        if (is_comment(line)) continue                          # prose is not code
        if (line ~ /\.frame\(/ && line ~ /(width|height):[ ]*[0-9]+/) {
          # extract the smallest numeric dimension on the line
          tmp = line; small = 999
          while (match(tmp, /(width|height):[ ]*[0-9]+/)) {
            seg = substr(tmp, RSTART, RLENGTH)
            gsub(/[^0-9]/, "", seg)
            if (seg+0 < small) small = seg+0
            tmp = substr(tmp, RSTART+RLENGTH)
          }
          if (small >= 44) continue
          # window scan
          lo = (i-6 < 1 ? 1 : i-6); hi = (i+6 > FNR ? FNR : i+6)
          interactive = 0; compensated = 0
          for (j = lo; j <= hi; j++) {
            w = F[j]
            # v26.3 (F-24). A comment cannot make something interactive, and
            # cannot compensate a small target by MENTIONING contentShape.
            # `// TAPTARGET: <reason>` is the one exception: that tag is a
            # comment by design, so it is still honoured from a comment line.
            if (is_comment(w)) {
              if (w ~ /TAPTARGET:/) compensated = 1
              continue
            }
            if (w ~ /Button|onTapGesture|\.gesture\(|NavigationLink|Toggle\(|\.onLongPress/) interactive = 1
            if (w ~ /minWidth:[ ]*4[4-9]|minHeight:[ ]*4[4-9]|minWidth:[ ]*[5-9][0-9]|minHeight:[ ]*[5-9][0-9]|contentShape\(|TAPTARGET:/) compensated = 1
          }
          if (interactive == 1 && compensated == 0) printf "%s:%d: %s\n", FILENAME, i, line
        }
      }
    }' "$swiftfile" 2>/dev/null; done | head -40 || true)

TAP_COUNT=$(printf '%s' "$TAP_VIOLATIONS" | grep -c . || true)
if [ "${TAP_COUNT:-0}" -gt "0" ]; then
  fail "Tap targets under 44pt on interactive elements: $TAP_COUNT"
  printf '%s\n' "$TAP_VIOLATIONS" | head -5
  echo "   Fix: .frame(minWidth: 44, minHeight: 44) or .contentShape(Rectangle()), or tag // TAPTARGET: <reason>"
else
  pass "All interactive elements meet the 44x44pt minimum (or are tagged)"
fi
}

# --- FW-18 (static half): aesthetic tells (v26.5, F-31) ---------------------
# WHY THIS EXISTS, AND WHY IT IS NOT FW-11
#
# FW-11 catches values the author INVENTED instead of using a token: a hex, a
# point size, a spring constant. This catches the opposite failure — values the
# author never chose at all. A screen can pass FW-4, FW-6, FW-11 and FW-12
# completely and still be the same screen every SwiftUI generator emits:
# system-blue accent, bordered-prominent button, default shadow, sparkles icon,
# material everywhere, bare .padding(). Correct, accessible, tokenised, generic.
#
#   FW-11  you made a number up          -> hardcoding
#   FW-18  you accepted every default    -> defaulting
#
# Ported from the idea in pbakaus/impeccable (Apache 2.0), which ships 59
# deterministic detectors for AI design tells in CSS/HTML. None of those rules
# transfer — they read stylesheets — so this is the same IDEA rebuilt against
# SwiftUI source. It is a first tranche of 8, not a match for 59.
#
# This is the CHEAP HALF of FW-18. The registry entry stays `type: agent`:
# @ui-reviewer looks at rendered pixels and judges composition, which no grep
# can do. This runs first, costs nothing, and catches the tells that are
# textually obvious — the same split as grep vs performAccessibilityAudit in
# FW-6.
#
# Escape hatch is the existing `// DESIGN: <reason>` tag via fw11_filter, so
# there is one convention, not two. A deliberate default is fine; an
# undocumented one is the finding.
run_aesthetic_tells() {
header "Aesthetic Tells — FW-18 (static half)"

tell() {  # tell <label> <grep-pattern> <why>
  local label="$1" pat="$2" why="$3" hits count
  hits=$(grep -rnE "$pat" --include="*.swift" "$SCAN_ROOT" 2>/dev/null \
         | grep -v 'Test\|Mock\|SKILL' | fw11_filter || true)
  count=$(printf '%s' "$hits" | grep -c . || true)
  if [ "${count:-0}" -gt 0 ]; then
    fail "$label: $count — $why"
    printf '%s\n' "$hits" | head -3 | sed 's/^/     /'
  else
    pass "$label: none"
  fi
}

# ── A. System defaults presented as decisions (each instance is a finding) ──
tell "Default accent as the app's colour" \
     '\.(tint|foregroundStyle|fill|background)\(\s*(Color)?\.?(blue|accentColor)\b' \
     "system blue is the colour nobody picked; design-direction.md names one"

tell "Unstyled prominent button" \
     '\.buttonStyle\(\.(borderedProminent|bordered)\)' \
     "stock button chrome; PrimaryButtonStyle carries the motion + haptic contract"

tell "Default drop shadow" \
     '\.shadow\(radius:' \
     "shadow(radius:) with no colour or offset is the generated floating-card look"

tell "Cliche hero symbol" \
     'Image\(systemName:\s*"(sparkles|wand\.and\.stars|star\.fill|checkmark\.circle\.fill|bolt\.fill)"' \
     "these five are the SF Symbols every generated app reaches for first"

tell "AI-palette gradient" \
     '(Linear|Radial|Angular)Gradient.*\.(purple|pink|indigo|mint|teal|cyan)|\.(purple|pink|indigo|mint|teal|cyan).*(Linear|Radial|Angular)Gradient' \
     "the purple/pink/indigo gradient is the most recognisable generated-UI tell. Deliberately does NOT match Pattern 8 SkeletonView, a mandated LinearGradient over systemGray"

# ── B. Decisions design-direction.md mandates, apparently not made (warn) ───
# These are ratios, not instances: one is fine, all of them is the tell. They
# warn rather than fail because the threshold is a judgement this script cannot
# make — only @ui-reviewer, with the direction document, can.
PAD_BARE=$(grep -rnE '\.padding\(\)' --include="*.swift" "$SCAN_ROOT" 2>/dev/null | grep -vc 'Test\|Mock' || true)
PAD_VAL=$(grep -rnE '\.padding\([^)]' --include="*.swift" "$SCAN_ROOT" 2>/dev/null | grep -vc 'Test\|Mock' || true)
if [ "${PAD_BARE:-0}" -gt 0 ] && [ "${PAD_BARE:-0}" -ge "${PAD_VAL:-0}" ]; then
  warn "Density not applied: $PAD_BARE bare .padding() vs $PAD_VAL with a value — design-direction.md decides rowHeight/sectionGap, and this screen took the system default"
else
  pass "Padding mostly carries an explicit value ($PAD_VAL valued / $PAD_BARE bare)"
fi

STACK_BARE=$(grep -rnE '\b(VStack|HStack)\s*\{' --include="*.swift" "$SCAN_ROOT" 2>/dev/null | grep -vc 'Test\|Mock' || true)
STACK_SPACED=$(grep -rnE '\b(VStack|HStack)\(\s*(alignment:[^)]*)?spacing:' --include="*.swift" "$SCAN_ROOT" 2>/dev/null | grep -vc 'Test\|Mock' || true)
if [ "${STACK_BARE:-0}" -gt "${STACK_SPACED:-0}" ]; then
  warn "Spacing not chosen: $STACK_BARE stacks with no spacing: vs $STACK_SPACED with one — default spacing everywhere is a density decision that was never made"
else
  pass "Stacks mostly declare spacing ($STACK_SPACED explicit / $STACK_BARE bare)"
fi

MATERIAL=$(grep -rnE '\.(ultraThin|thin|regular|thick|ultraThick)Material' --include="*.swift" "$SCAN_ROOT" 2>/dev/null | grep -vc 'Test\|Mock' || true)
VIEWS=$(find "$SCAN_ROOT" -name '*View.swift' -o -name '*Screen.swift' 2>/dev/null | grep -vc 'Test\|Mock' || true)
if [ "${MATERIAL:-0}" -gt 0 ] && [ "${VIEWS:-0}" -gt 0 ] && [ "${MATERIAL:-0}" -gt $(( VIEWS * 2 )) ]; then
  warn "Material as wallpaper: $MATERIAL material surfaces across $VIEWS screens — PRD 0.5.6 treats material as the premium SIGNAL, and a signal used everywhere is texture"
else
  pass "Material use is not blanket ($MATERIAL surfaces / $VIEWS screens)"
fi

echo "   Static half only. FW-18's verdict is @ui-reviewer against the rendered"
echo "   screens — this cannot see composition, hierarchy, or whether the thesis lands."
}

# --- FW-4: force-unwrap ban ---
run_force_unwrap() {
FORCE_UNWRAP=$(grep -rn '[^!=!]![^=]' --include="*.swift" "$SCAN_ROOT" \
  | grep -v "//\|Test\.swift\|Spec\.swift\|Mock\|#if DEBUG\|\.xcstrings" \
  | grep -v "// swiftlint:disable\|SKILL\.md" \
  | wc -l | tr -d ' ' || true)
if [ "$FORCE_UNWRAP" -gt "0" ]; then
  fail "Force-unwrap found: $FORCE_UNWRAP occurrences"
  grep -rn '[^!=!]![^=]' --include="*.swift" "$SCAN_ROOT" | grep -v "//\|Test\|Mock\|#if DEBUG" | head -5
else
  pass "Zero force-unwrap"
fi
}

# --- FW-8: architecture compliance ---
run_architecture() {
header "Architecture — FW-8"

SINGLETON_IN_VIEW=$(grep -rn 'AppDependencies\.shared' --include="*.swift" "$SCAN_ROOT" \
  | grep -v 'AppDependencies\.swift\|Test\|Mock\|//\|SKILL\.md' \
  | wc -l | tr -d ' ' || true)
if [ "$SINGLETON_IN_VIEW" -gt "0" ]; then
  warn "AppDependencies.shared in $SINGLETON_IN_VIEW places — prefer @Environment(AppDependencies.self)"
else
  pass "Dependency injection via @Environment"
fi

NAVVIEW=$(grep -rn 'NavigationView' --include="*.swift" "$SCAN_ROOT" | grep -v '//\|SKILL' | wc -l | tr -d ' ' || true)
if [ "$NAVVIEW" -gt "0" ]; then
  fail "NavigationView found: $NAVVIEW — replace with NavigationStack"
else
  pass "NavigationStack used correctly"
fi

ANYVIEW=$(grep -rn 'AnyView(' --include="*.swift" "$SCAN_ROOT" | grep -v '//\|Test\|SKILL' | wc -l | tr -d ' ' || true)
if [ "$ANYVIEW" -gt "0" ]; then
  warn "AnyView() found: $ANYVIEW — use @ViewBuilder or Group instead"
else
  pass "No AnyView type erasure"
fi

# SwiftUI imported into a ViewModel — the layering violation this gate exists for
VM_SWIFTUI=0
while IFS= read -r f; do
  [ -z "$f" ] && continue
  grep -q '^import SwiftUI' "$f" 2>/dev/null && VM_SWIFTUI=$((VM_SWIFTUI + 1))
done < <(find "$SCAN_ROOT" -name '*ViewModel.swift' -not -path '*/.build/*' 2>/dev/null | grep -v 'Test\|Mock' || true)
if [ "$VM_SWIFTUI" -gt "0" ]; then
  fail "$VM_SWIFTUI ViewModel(s) import SwiftUI — presentation logic must not depend on the view framework"
  grep -rln '^import SwiftUI' --include='*ViewModel.swift' "$SCAN_ROOT" 2>/dev/null | head -5
else
  pass "No SwiftUI import in any ViewModel"
fi
}

# --- FW-10: UX copy compliance ---
run_copy() {
header "UX Copy — FW-10"

BANNED_COPY=$(grep -rn 'Error occurred\|Something went wrong\|No items found\|Please try again\|Untitled\|Loading\.\.\.' \
  --include="*.swift" --include="*.xcstrings" --include="*.strings" "$SCAN_ROOT" 2>/dev/null \
  | grep -v '//\|Test\|Mock\|SKILL\.md' | wc -l | tr -d ' ' || true)
if [ "$BANNED_COPY" -gt "0" ]; then
  fail "Banned copy literals: $BANNED_COPY — replace with actionable, emotion-aware copy (writing-for-interfaces/SKILL.md)"
  grep -rn 'Error occurred\|Something went wrong\|No items found\|Please try again\|Untitled\|Loading\.\.\.' \
    --include="*.swift" --include="*.xcstrings" --include="*.strings" "$SCAN_ROOT" 2>/dev/null \
    | grep -v '//\|Test\|Mock\|SKILL\.md' | head -5
else
  pass "None of the banned copy literals present"
fi

NSLOCALIZED=$(grep -rn 'NSLocalizedString' --include="*.swift" "$SCAN_ROOT" \
  | grep -v '//\|SKILL\.md' \
  | wc -l | tr -d ' ' || true)
if [ "$NSLOCALIZED" -gt "0" ]; then
  fail "NSLocalizedString() found: $NSLOCALIZED — use String(localized:) + .xcstrings"
else
  pass "Zero NSLocalizedString() — using String Catalog"
fi
}

# --- FW-6: accessibility ---
run_a11y() {
header "Accessibility — FW-6"

# Icon-only controls with no accessibilityLabel. Window-scanned, not line-local:
# a SwiftUI Button's Image and its label modifier are never on the same line.
UNLABELLED=$(find "$SCAN_ROOT" -name '*.swift' -not -path '*/.build/*' 2>/dev/null \
  | grep -v 'Test\|Mock' \
  | while IFS= read -r swiftfile; do awk '
    function is_comment(s) { return s ~ /^[[:space:]]*\/\// }   # v26.3 F-24
    { F[FNR]=$0; last=FNR }
    END {
      for (i=1; i<=last; i++) {
        if (is_comment(F[i])) continue                          # prose is not code
        if (F[i] !~ /Image\(systemName:/) continue
        lo = (i-8 < 1 ? 1 : i-8); hi = (i+8 > last ? last : i+8)
        interactive = 0; labelled = 0
        for (j = lo; j <= hi; j++) {
          if (is_comment(F[j])) continue     # a comment cannot label a control
          if (F[j] ~ /Button|onTapGesture|NavigationLink|Toggle\(|Menu\(|\.gesture\(/) interactive = 1
          if (F[j] ~ /accessibilityLabel|accessibilityHidden|Label\(|Text\(/) labelled = 1
        }
        if (interactive == 1 && labelled == 0) printf "%s:%d: %s\n", FILENAME, i, F[i]
      }
    }' "$swiftfile" 2>/dev/null; done | head -40 || true)
UNLABELLED_COUNT=$(printf '%s' "$UNLABELLED" | grep -c . || true)
if [ "${UNLABELLED_COUNT:-0}" -gt "0" ]; then
  fail "Icon-only interactive elements with no accessibilityLabel: $UNLABELLED_COUNT — VoiceOver reads these as \"button\""
  printf '%s\n' "$UNLABELLED" | head -5
else
  pass "Every icon-only control carries a label (or is explicitly hidden)"
fi

# Dynamic Type: a fixed font size cannot scale, so it is an a11y failure as
# well as an FW-11 token failure. Same grep, different gate — deliberately.
# ── v26.2 (P1-8): the F-12 fix had been applied to ONE of the two greps ──────
# v26.1's F-12 introduced fw11_filter() precisely because `grep -v '//\|...'`
# drops every line CONTAINING a comment, so `.font(.system(size: 34))  // title`
# was exempt and `// x` bought what the advertised `// DESIGN: <reason>` tag
# bought. run_tokens() was converted; this one was not, and kept the retired
# pattern verbatim — so FW-6's Dynamic Type check was still blind to exactly
# the lines FW-11 had learned to see. Same bug, second copy: one fix, two greps.
FIXED_FONT_HITS=$(grep -rn '\.font(\.system(size:\|UIFont\.systemFont(ofSize:' --include="*.swift" "$SCAN_ROOT" 2>/dev/null \
  | grep -v 'Test\|Mock\|SKILL\|AppFonts' | fw11_filter || true)
FIXED_FONT=$(printf '%s' "$FIXED_FONT_HITS" | grep -c . || true)
if [ "$FIXED_FONT" -gt "0" ]; then
  fail "Fixed font sizes: $FIXED_FONT — Dynamic Type / AX5 cannot scale these"
  printf '%s\n' "$FIXED_FONT_HITS" | head -5
else
  pass "Type scales with Dynamic Type"
fi

# .accessibilityHidden(true) on something interactive removes it from VoiceOver
# v26.3 (F-24): drop_comment_lines first — otherwise a comment two lines above
# an accessibilityHidden(true) that happens to say "Button" is counted.
HIDDEN_INTERACTIVE=$(grep -rn -B2 'accessibilityHidden(true)' --include="*.swift" "$SCAN_ROOT" 2>/dev/null \
  | drop_comment_lines \
  | grep -c 'Button\|NavigationLink\|onTapGesture' || true)
if [ "${HIDDEN_INTERACTIVE:-0}" -gt "0" ]; then
  fail "$HIDDEN_INTERACTIVE interactive element(s) marked accessibilityHidden(true) — unreachable by VoiceOver"
else
  pass "No interactive element hidden from VoiceOver"
fi

run_tap_targets   # 44pt minimum is an accessibility requirement, not only FW-12

# ── Contrast — v26.2 (P1-9) ──────────────────────────────────────────────────
# FW-6's registry `pass:` has claimed "VoiceOver labels, Dynamic Type, 44pt
# targets, contrast" since v25.x, and `grep -in contrast scripts/ci-checks.sh`
# returned zero hits. WCAG AA is specified in PRD Section 19.3 and gate G-12 and
# was enforced by nothing anywhere in scripts/. Delegated whole to
# contrast-check.sh, which computes the ratios from the Section 0.3 hex pairs —
# the one place colour is machine-readable in this pipeline.
#
# 78 from that script means "no palette to evaluate", which is not a failure of
# the app; it is reported and does not fail the section. 1 means a pair is
# genuinely below AA and does.
CONTRAST_SH="$(dirname "$0")/contrast-check.sh"
if [ -f "$CONTRAST_SH" ]; then
  # v26.4 (F-28): --strict propagates, so the 4.5-5.0 warn band is advisory in a
  # normal run and blocking in CI. Without the pass-through the flag would exist
  # on contrast-check.sh and be unreachable through the gate that calls it.
  # ── v26.4 (F-28): this case statement had never run for a non-zero result ──
  # The file sets `set -euo pipefail`. A bare pipeline whose status is non-zero
  # therefore kills the script on the spot — so when contrast-check.sh returned
  # 78 (no palette) or 1 (a pair below AA), ci-checks.sh died right here and the
  # branches below, written in v26.2 specifically to distinguish those two, never
  # executed. Reproduced: `--section a11y` with no PRD exited 78 having printed
  # neither its own INCONCLUSIVE line nor its summary, and a genuinely failing
  # palette never reached `fail`.
  #
  # Only the rc=0 path ever worked, which is why it went unnoticed: the check
  # looked fine every time it had nothing to report.
  set +e
  bash "$CONTRAST_SH" ${STRICT:+--strict} ${PRD_PATH:+"$PRD_PATH"} 2>&1 | sed 's/^/  /'
  CONTRAST_RC=${PIPESTATUS[0]}
  set -e
  case "$CONTRAST_RC" in
    0)  pass "Contrast: every Section 0.3 pair clears WCAG AA" ;;
    78) echo "  ℹ️  Contrast INCONCLUSIVE — no filled Section 0.3 palette reachable from here."
        echo "     Not counted as a pass. Run: bash scripts/contrast-check.sh <PRD.md>" ;;
    *)  if [ -n "$STRICT" ]; then
          fail "Contrast: a Section 0.3 pair is below WCAG AA, or inside the 4.5-5.0 band (--strict). See above."
        else
          fail "Contrast: one or more Section 0.3 pairs are below WCAG AA (see above)"
        fi ;;
  esac
else
  fail "scripts/contrast-check.sh is missing — FW-6 claims a contrast check it cannot run"
fi
}

# --- FW-7: no placeholder text (Phase 11) ---
run_placeholders() {
header "Placeholder Text — FW-7"

# v26.1: the target is the GENERATED suite, which PHASE_11.md writes to
# `ProjectDocs/` and nowhere else ("Output: ProjectDocs/ — 26 professional
# files"; its own verification step greps `ProjectDocs/`). The old list also
# scanned a bare `docs/`, so running FW-7 in this repo scanned the FRAMEWORK's
# docs: 64 hits, 30 of them in `docs/archive/` (history, which every other
# sweep here excludes by name) and 29 in `docs/workflow/PHASE_3.md`, where
# `[AppName]` is the instruction template telling Claude what to build. A
# blocking gate that is permanently red for reasons unrelated to any app is
# noise, and noise is how a real placeholder gets scrolled past.
# README.md/CHANGELOG.md are scanned only alongside a real ProjectDocs/ — in a
# generated app they are app deliverables; in this repo they are the framework's
# own, and CHANGELOG.md legitimately quotes `[AppName]/App/` when recounting an
# old folder-spec bug.
DOC_TARGETS=""
if [ -d "ProjectDocs" ]; then
  DOC_TARGETS="ProjectDocs"
  for d in README.md CHANGELOG.md; do
    [ -e "$d" ] && DOC_TARGETS="$DOC_TARGETS $d"
  done
fi
# A scan over zero files is not a pass — same invariant as the Scan Scope guard.
if [ -z "$DOC_TARGETS" ]; then
  echo "⊘ INCONCLUSIVE: no ProjectDocs/ in $(pwd) — nothing generated to scan."
  echo "   FW-7 runs at Phase 11, after @docs-generator has produced the doc suite."
  echo "   Reporting INCONCLUSIVE rather than PASS on an empty scan."
  exit 78
fi

# shellcheck disable=SC2086
PLACEHOLDERS=$(grep -rn '\[placeholder\]\|\[AppName\]\|\[FeatureName\]\|TODO: fill\|FIXME: generate\|lorem ipsum\|\[TBD\]\|<TBD>' \
  $DOC_TARGETS 2>/dev/null | grep -v 'SKILL\.md\|\.template' | wc -l | tr -d ' ' || true)
if [ "$PLACEHOLDERS" -gt "0" ]; then
  fail "Unresolved placeholders in generated docs: $PLACEHOLDERS"
  # shellcheck disable=SC2086
  grep -rn '\[placeholder\]\|\[AppName\]\|\[FeatureName\]\|TODO: fill\|FIXME: generate\|lorem ipsum\|\[TBD\]\|<TBD>' \
    $DOC_TARGETS 2>/dev/null | grep -v 'SKILL\.md\|\.template' | head -5
else
  pass "No placeholder text in $(echo $DOC_TARGETS | tr ' ' ',')"
fi
}


# ─── SECTION DISPATCH — run exactly one gate in isolation (v26.1, F-03) ──────
if [ -n "$SECTION" ]; then
  case "$SECTION" in
    force-unwrap)             header "Swift Code Quality — FW-4"; run_force_unwrap ;;
    a11y|accessibility)       run_a11y ;;
    placeholders)             run_placeholders ;;
    architecture)             run_architecture ;;
    copy)                     run_copy ;;
    tokens|design-tokens)     run_tokens ;;
    tap-targets)              run_tap_targets ;;
    tells|aesthetic-tells)    run_aesthetic_tells ;;
    contrast)
      # v26.2 (P1-9). Standalone entry point so FW-6's contrast half can be run
      # and can return 78, which the 0/1 collapse below cannot express.
      bash "$(dirname "$0")/contrast-check.sh" ${STRICT:+--strict} ${PRD_PATH:+"$PRD_PATH"}
      exit $? ;;
    motion-tokens)
      # v26.1 (F-05). AppMotion.swift is GENERATED from the PRD's Motion
      # Language System, and PRD rule H-01 forbids editing it by hand. Without
      # a check that can FAIL, "generated" is only a convention and the file
      # drifts back — which is precisely how this framework came to hold four
      # mutually contradictory motion tables. Delegated whole, exit code
      # included: 0 in sync · 1 drifted · 78 no PRD, or no AppMotion.swift yet.
      # This is the one section that must be able to return 78, so it exits
      # here rather than falling through to the 0/1 collapse below.
      header "Motion tokens in sync with the PRD"
      MOTION_FILE="$(find "$SCAN_ROOT" -name AppMotion.swift -not -path '*/.build/*' 2>/dev/null | head -1)"
      if [ -z "$MOTION_FILE" ]; then
        echo "⊘ INCONCLUSIVE: no AppMotion.swift under '$SCAN_ROOT' yet (PHASE_3 TASK_3.4)." >&2
        exit 78
      fi
      bash "$(dirname "$0")/gen-motion-tokens.sh" --check "$MOTION_FILE"
      exit $? ;;
    *) echo "Unknown --section '$SECTION'" >&2
       echo "  valid: force-unwrap a11y placeholders architecture copy tokens tap-targets motion-tokens contrast" >&2
       exit 2 ;;
  esac
  [ "$FAILURES" -eq 0 ] && exit 0 || exit 1
fi



# ─── 0. CONTEXT SLICE INTEGRITY (v24.12, new) ────────────────────────────────
# Runs scripts/context-slice-audit.sh if this project uses Context Slicing
# (.claude/context/ present). Checked here too, not just standalone, so a
# stale/unregenerated slice fails CI the same way a force-unwrap does —
# consistent with how this file already treats every other rule as a gate,
# not a suggestion.
header "Context Slice Integrity"
if [ -f "scripts/context-slice-audit.sh" ] && [ -d ".claude/context" ]; then
  if bash scripts/context-slice-audit.sh; then
    pass "Context slices in sync with PRD + PROGRESS.md"
  else
    fail "Context slices out of sync — see report above (bash scripts/context-slice-audit.sh)"
  fi
else
  echo "ℹ️  No .claude/context/ — pre-v24.10 project or /init-prd not yet run, skipping"
fi

# ─── 1. SWIFT CODE QUALITY ───────────────────────────────────────────────────
header "Swift Code Quality"

run_force_unwrap   # FW-4 — same code path as `--force-unwrap`, one definition

# print() in production code
PRINT_CALLS=$(grep -rn 'print(' --include="*.swift" "$SCAN_ROOT" \
  | grep -v '#if DEBUG\|//\|Test\.swift\|Mock\|SKILL\.md' \
  | wc -l | tr -d ' ' || true)
if [ "$PRINT_CALLS" -gt "0" ]; then
  fail "print() in production code: $PRINT_CALLS occurrences (use AppLogger)"
  grep -rn 'print(' --include="*.swift" "$SCAN_ROOT" | grep -v '#if DEBUG\|//\|Test\|Mock' | head -5
else
  pass "Zero print() in production"
fi

# DispatchQueue.main (must use await MainActor.run)
DISPATCH=$(grep -rn 'DispatchQueue\.main' --include="*.swift" "$SCAN_ROOT" \
  | grep -v '//\|Test\.swift\|SKILL\.md' \
  | wc -l | tr -d ' ' || true)
if [ "$DISPATCH" -gt "0" ]; then
  fail "DispatchQueue.main found: $DISPATCH (replace with await MainActor.run)"
  grep -rn 'DispatchQueue\.main' --include="*.swift" "$SCAN_ROOT" | grep -v '//\|Test\|SKILL' | head -5
else
  pass "Zero DispatchQueue.main"
fi

# Hardcoded secrets
SECRETS=$(grep -rn 'sk-[a-zA-Z0-9]\|"Bearer \|api_key\s*=\s*"\|password\s*=\s*"[^"]\|secret\s*=\s*"' \
  --include="*.swift" "$SCAN_ROOT" \
  | grep -v '//\|Test\|Mock\|SKILL\.md\|xcconfig' \
  | wc -l | tr -d ' ' || true)
if [ "$SECRETS" -gt "0" ]; then
  fail "Potential hardcoded secret: $SECRETS occurrences — BLOCKER"
  grep -rn 'sk-[a-zA-Z0-9]\|"Bearer \|api_key\s*=\s*"' --include="*.swift" "$SCAN_ROOT" | grep -v '//\|Test\|SKILL' | head -5
else
  pass "No hardcoded secrets detected"
fi

# NSLocalizedString moved to run_copy() (FW-10) in v26.1 so it has exactly one
# definition and `--copy` covers the whole of GATE 10's pass criteria.

# ObservableObject (must use @Observable)
OBSOBJ=$(grep -rn 'ObservableObject\|@Published\|@StateObject\|@ObservedObject' --include="*.swift" "$SCAN_ROOT" \
  | grep -v '//\|Test\|SKILL\.md' \
  | wc -l | tr -d ' ' || true)
if [ "$OBSOBJ" -gt "0" ]; then
  fail "ObservableObject/Published found: $OBSOBJ — use @Observable macro"
else
  pass "Zero ObservableObject — using @Observable"
fi

# ─── 2. SECURITY SCAN ────────────────────────────────────────────────────────
header "Security Scan"

# UserDefaults for sensitive data
USERDEFAULTS=$(grep -rn 'UserDefaults.*set\|UserDefaults.*string\|UserDefaults.*value' --include="*.swift" "$SCAN_ROOT" \
  | grep -iv 'test\|mock\|//\|SKILL\.md' \
  | grep -i 'token\|password\|secret\|key\|auth\|credential' \
  | wc -l | tr -d ' ' || true)
if [ "$USERDEFAULTS" -gt "0" ]; then
  fail "Sensitive data in UserDefaults: $USERDEFAULTS — move to KeychainManager"
else
  pass "No sensitive data in UserDefaults"
fi

# TODO/FIXME in feature code
TODOS=$(grep -rn 'TODO\|FIXME\|HACK\|XXX' --include="*.swift" "$SCAN_ROOT" \
  | grep -v '//.*TODO.*low\|Test\|Mock\|SKILL\.md' \
  | wc -l | tr -d ' ' || true)
if [ "$TODOS" -gt "0" ]; then
  warn "TODO/FIXME found: $TODOS (review before release)"
  grep -rn 'TODO\|FIXME' --include="*.swift" "$SCAN_ROOT" | grep -v 'Test\|Mock\|SKILL' | head -5
fi

# ─── 3. ARCHITECTURE CHECKS ──────────────────────────────────────────────────
run_architecture   # FW-8

# ─── 4. EMOTION / UI QUALITY ─────────────────────────────────────────────────
header "Emotion & UI Quality"

# ProgressView without override (should use SkeletonView)
PROGRESSVIEW=$(grep -rn 'ProgressView()' --include="*.swift" "$SCAN_ROOT" \
  | grep -v '//\|Test\|.tint(.white)\|SKILL\.md' \
  | wc -l | tr -d ' ' || true)
if [ "$PROGRESSVIEW" -gt "0" ]; then
  warn "Bare ProgressView(): $PROGRESSVIEW — verify SkeletonView is used for loading states"
fi

run_copy   # FW-10 — banned literals + NSLocalizedString

# ─── 5. UX INTERACTION PATTERNS — GATE 14 automated pre-check (v24.12, new) ──
# .claude/rules/quality-gates.md GATE 14 is a manual gate — Claude reads
# interaction.md and self-confirms a checklist in CHECKPOINT.md, with no
# independent check. These 3 items happen to be objectively greppable, so
# add automated pre-checks for them here — same pattern already used for
# NavigationView above. This does NOT replace GATE 14 (JTBD/cognitive load
# in GATE 13 genuinely isn't mechanically checkable — not attempting that),
# it just catches the 3 items that are before a human/Claude has to look.
header "UX Interaction Patterns (GATE 14 pre-check)"

# Sheets: manually presented UIKit VCs instead of SwiftUI .sheet()
MANUAL_PRESENT=$(grep -rn '\.present(' --include="*.swift" "$SCAN_ROOT" \
  | grep -v '//\|Test\|Mock\|SKILL\.md' \
  | wc -l | tr -d ' ' || true)
if [ "$MANUAL_PRESENT" -gt "0" ]; then
  warn "Manually presented view controller(s): $MANUAL_PRESENT — GATE 14 requires .sheet() with drag-to-dismiss, not present()"
  grep -rn '\.present(' --include="*.swift" "$SCAN_ROOT" | grep -v '//\|Test\|Mock\|SKILL' | head -5
else
  pass "No manual .present( ) calls found"
fi

# Keyboard-avoidance: forms/text fields without .scrollDismissesKeyboard
FORMS_NO_DISMISS=0
while IFS= read -r f; do
  [ -z "$f" ] && continue
  if grep -q 'TextField(\|Form {' "$f" 2>/dev/null && ! grep -q 'scrollDismissesKeyboard' "$f" 2>/dev/null; then
    FORMS_NO_DISMISS=$((FORMS_NO_DISMISS + 1))
  fi
done < <(grep -rl 'TextField(\|Form {' --include="*.swift" "$SCAN_ROOT" 2>/dev/null | grep -v 'Test\|Mock\|SKILL\.md')
if [ "$FORMS_NO_DISMISS" -gt "0" ]; then
  warn "$FORMS_NO_DISMISS file(s) with TextField/Form but no .scrollDismissesKeyboard(.interactively) — GATE 14 requirement"
else
  pass "Forms/text fields have keyboard-dismiss handling"
fi

# Navigation: deprecated NavigationView already checked in Architecture
# section above (Section 3) — GATE 14's "correct NavigationStack push" item
# is covered there, not duplicated here.

# ─── 6. TAP TARGETS + TYPE TOKENS — FW-11 / FW-12 ────────────────────────────
run_tokens
run_tap_targets

# ─── 7. SUMMARY ──────────────────────────────────────────────────────────────
header "Summary"
echo ""
if [ "$FAILURES" -eq "0" ] && [ "$WARNINGS" -eq "0" ]; then
  echo -e "${GREEN}🎉 All checks passed — clean codebase!${NC}"
  exit 0
elif [ "$FAILURES" -eq "0" ]; then
  echo -e "${YELLOW}✅ No failures · $WARNINGS warning(s) to review${NC}"
  [ "$STRICT" = "--strict" ] && exit 1 || exit 0
else
  echo -e "${RED}🚫 $FAILURES failure(s) · $WARNINGS warning(s)${NC}"
  echo -e "${RED}   Fix all failures before committing.${NC}"
  exit 1
fi
