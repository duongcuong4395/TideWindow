#!/bin/bash
# contrast-check.sh — v26.2 (P1-9), NEW — WCAG AA contrast, computed from the PRD
# ═══════════════════════════════════════════════════════════════════════════
# WHY THIS EXISTS
#
# .claude/gates/registry.json FW-6 `pass:` read:
#     "VoiceOver labels, Dynamic Type, 44pt targets, contrast"
# and `grep -in contrast scripts/ci-checks.sh` returned ZERO hits. There was no
# contrast check anywhere in scripts/ — only a question string in
# ui-visual-capture.sh's MANIFEST, which a human answers. WCAG AA is specified
# in PRD Section 19.3 and gate G-12 and was enforced by nothing.
#
# A gate's `pass:` text is a claim about what ran. Claiming a check that does
# not exist is worse than having no gate: it is the reason nobody went looking.
#
# WHAT IT CHECKS
# The PRD Section 0.3 Color Palette is a table of light/dark hex PAIRS — the one
# place in the whole pipeline where colour is machine-readable (Section 0.2 marks
# it code-ready). Ratios are computed from those hex values directly, so this
# costs no simulator, no render and no network.
#
#   Text pairs, WCAG AA normal text          >= 4.5:1 FAIL below
#                                            4.5-5.0 WARN (v26.4, F-28) — clears
#                                            WCAG but the runtime audit rejects
#                                            near-misses; --strict makes it fail
#     colorTextPrimary   on colorBackground   (light + dark)
#     colorTextSecondary on colorBackground   (light + dark)
#     colorTextPrimary   on colorSurface      (light + dark)
#     colorTextSecondary on colorSurface      (light + dark)
#
#   Non-text, WCAG AA UI components (1.4.11)  >= 3.0:1
#     colorPrimary on colorBackground         (light + dark)
#     colorAccent  on colorBackground         (light + dark)
#
# It checks the CONTRACT, not the pixels. A palette that cannot clear AA on
# paper will not clear it on screen, and catching it at /init-prd costs nothing
# next to catching it in a Phase 6 render sweep.
#
# Usage:  bash scripts/contrast-check.sh [--strict] [<PRD.md>]
# Exit :  0 PASS (incl. warnings) · 1 FAIL (below WCAG AA, or a warning under
#         --strict) · 2 bad argument · 78 INCONCLUSIVE (no PRD · no python3 ·
#         Section 0.3 present but still unfilled)
# ═══════════════════════════════════════════════════════════════════════════

set -uo pipefail

RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; BLUE='\033[0;34m'; NC='\033[0m'

STRICT=0
PRD=""
for a in "$@"; do
  case "$a" in
    --strict) STRICT=1 ;;
    -*) echo "contrast-check.sh: unknown argument '$a'" >&2
        echo "  usage: bash scripts/contrast-check.sh [--strict] [<PRD.md>]" >&2
        exit 2 ;;
    *)  [ -z "$PRD" ] && PRD="$a" ;;
  esac
done

if [ -z "$PRD" ]; then
  for c in PRD.md docs/PRD.md ProjectDocs/PRD.md .claude/context/PRD.md \
           .claude/context/design-system.md; do
    [ -f "$c" ] && { PRD="$c"; break; }
  done
fi
if [ -z "$PRD" ] || [ ! -f "$PRD" ]; then
  echo "⊘ INCONCLUSIVE: no PRD found (looked for PRD.md, docs/PRD.md, ProjectDocs/PRD.md," >&2
  echo "   .claude/context/PRD.md, .claude/context/design-system.md)." >&2
  echo "   Pass one explicitly: bash scripts/contrast-check.sh path/to/PRD.md" >&2
  echo "   Not a FAIL — the palette was never supplied. NEVER record this as a pass." >&2
  exit 78
fi

command -v python3 >/dev/null 2>&1 || { echo "⊘ INCONCLUSIVE: python3 not on PATH" >&2; exit 78; }

printf "${BLUE}━━━ WCAG AA Contrast — FW-6, computed from %s ━━━${NC}\n" "$PRD"

python3 - "$PRD" "$STRICT" <<'PY'
import re, sys

path = sys.argv[1]
STRICT = sys.argv[2] == "1"
src = open(path, encoding="utf-8", errors="replace").read()

GRN = "\033[0;32m"; RED = "\033[0;31m"; YLW = "\033[1;33m"; NC = "\033[0m"

# Section 0.3 ships as `| colorPrimary | 1B4F8A | 5C9FE8 | usage |` in the
# shipped template and `| colorPrimary | #1B4F8A | #7FB4E8 | usage |` once an
# author has pasted hexes with the hash. Both are accepted. An unfilled cell is
# `[e.g. 1B4F8A]` and is recorded as unfilled, never silently read through the
# example value: a palette nobody chose is not a palette that passed.
HEX = re.compile(r'^#?([0-9A-Fa-f]{6})$')
tokens = {}
unfilled = []
for line in src.splitlines():
    s = line.strip()
    if not s.startswith("|"):
        continue
    cells = [c.strip() for c in s.strip("|").split("|")]
    if len(cells) < 3:
        continue
    name = cells[0].strip("`* ")
    if not re.match(r'^color[A-Za-z]+$', name):
        continue
    light, dark = cells[1], cells[2]
    if "e.g." in light or "__" in light or "e.g." in dark or "__" in dark:
        unfilled.append(name)
        continue
    ml, md = HEX.match(light), HEX.match(dark)
    if ml and md:
        tokens[name] = (ml.group(1).upper(), md.group(1).upper())

if not tokens:
    if unfilled:
        sys.stderr.write(
            "⊘ INCONCLUSIVE: Section 0.3 Color Palette is present but UNFILLED\n"
            "  (%d tokens still carry the [e.g. ...] template value).\n"
            "  Fill the palette, then rerun. Not a FAIL - the colours were never chosen.\n"
            % len(unfilled))
        sys.exit(78)
    sys.stderr.write(
        "⊘ INCONCLUSIVE: no Section 0.3 Color Palette table found in this document.\n"
        "  Expected rows of the form `| colorTextPrimary | 16202B | EEF3F8 | ... |`.\n"
        "  Not a FAIL - there is no palette to evaluate.\n")
    sys.exit(78)

def lum(h):
    def ch(v):
        v = int(v, 16) / 255.0
        return v / 12.92 if v <= 0.03928 else ((v + 0.055) / 1.055) ** 2.4
    return 0.2126 * ch(h[0:2]) + 0.7152 * ch(h[2:4]) + 0.0722 * ch(h[4:6])

def ratio(a, b):
    la, lb = lum(a), lum(b)
    hi, lo = max(la, lb), min(la, lb)
    return (hi + 0.05) / (lo + 0.05)

# ── The warn band (v26.4, F-28) ──────────────────────────────────────────────
# WCAG AA's floor for normal text is 4.5:1, and this script has always enforced
# exactly that. v26.3 then measured Apple's runtime audit —
# XCUIApplication.performAccessibilityAudit(for: .contrast) — REJECTING a pair
# at 4.54:1 with the message "Contrast nearly passed". The audit has a warning
# band above the WCAG number, and UIKit's own .secondaryLabel on
# .systemBackground falls inside it.
#
# So a palette written to the floor cleared this check and then failed at
# Phase 6, after the app was built — the paper gate and the rendered gate
# disagreeing by design. PRD Ultimate v6.4 responded by specifying 5.0:1.
#
# This script now reports the same three states the runtime does:
#     r <  4.5   FAIL  — below WCAG AA, a real accessibility defect
#     4.5 ≤ r < 5.0   WARN — conformant, but expect the runtime audit to reject it
#     r >= 5.0   PASS
#
# WARN does not fail by default, deliberately: this is a WCAG conformance check
# and failing a WCAG-conformant palette would be wrong. `--strict` promotes
# warnings to failures for CI, matching ci-checks.sh's flag of the same name.
#
# The 3.0:1 non-text threshold has NO band. The near-miss behaviour was measured
# for .contrast on text only; inventing a margin for UI components would be
# exactly the unmeasured guess this framework keeps removing.
AUDIT_SAFE_TEXT = 5.0

# (foreground, background, threshold, what WCAG calls it)
PAIRS = [
    ("colorTextPrimary",   "colorBackground", 4.5, "normal text (1.4.3)"),
    ("colorTextSecondary", "colorBackground", 4.5, "normal text (1.4.3)"),
    ("colorTextPrimary",   "colorSurface",    4.5, "normal text (1.4.3)"),
    ("colorTextSecondary", "colorSurface",    4.5, "normal text (1.4.3)"),
    ("colorPrimary",       "colorBackground", 3.0, "UI component (1.4.11)"),
    ("colorAccent",        "colorBackground", 3.0, "UI component (1.4.11)"),
    # The PRIMARY CTA's own label, on the accent FILL. Absent until 2026-08-14,
    # which is how a 1.75:1 purchase button shipped through a PASSING gate:
    # every pair above is text-on-BACKGROUND, and nothing described text on a
    # filled control. `colorAccent` is a deep amber in light mode and a LIGHT
    # amber in dark, so a label that follows the appearance inverts into
    # near-white on light amber.
    ("colorOnAccent",      "colorAccent",     3.0, "large text on a fill (1.4.3)"),
    ("colorOnPrimary",     "colorPrimary",    3.0, "large text on a fill (1.4.3)"),
]

fails = 0
warns = 0
skipped = []
for fg, bg, need, kind in PAIRS:
    if fg not in tokens or bg not in tokens:
        skipped.append("%s on %s" % (fg, bg))
        continue
    banded = (need == 4.5)          # text pairs only
    for i, mode in ((0, "light"), (1, "dark")):
        r = ratio(tokens[fg][i], tokens[bg][i])
        label = "%-18s on %-16s %-5s" % (fg, bg, mode)
        if r + 1e-9 < need:
            print("%s❌%s %s  %.2f:1  <  %.1f:1 required - %s   [#%s on #%s]"
                  % (RED, NC, label, r, need, kind, tokens[fg][i], tokens[bg][i]))
            fails += 1
        elif banded and r + 1e-9 < AUDIT_SAFE_TEXT:
            print("%s⚠%s  %s  %.2f:1  clears AA (%.1f) but is under %.1f:1   [#%s on #%s]"
                  % (YLW, NC, label, r, need, AUDIT_SAFE_TEXT,
                     tokens[fg][i], tokens[bg][i]))
            warns += 1
        else:
            print("%s✅%s %s  %.2f:1  (>= %.1f:1)"
                  % (GRN, NC, label, r, AUDIT_SAFE_TEXT if banded else need))

for s in skipped:
    print("%sℹ%s  %s - one of the two tokens is not in the palette, not checked"
          % (YLW, NC, s))
if unfilled:
    print("%s⚠%s  %d palette token(s) still unfilled: %s"
          % (YLW, NC, len(unfilled), ", ".join(unfilled[:6])))

print("")
if fails:
    print("%s\U0001f6ab FW-6 CONTRAST FAILED: %d pair(s) below WCAG AA.%s" % (RED, fails, NC))
    print("   These are contract values from Section 0.3 - fix the PRD palette, not the Swift.")
    print("   AppColors.swift is derived from this table; a failing pair ships everywhere.")
    sys.exit(1)

if warns:
    print("%s⚠  FW-6 CONTRAST: %d pair(s) in the 4.5-5.0 band.%s" % (YLW, warns, NC))
    print("   These clear WCAG AA. They are expected to be rejected at Phase 6 by")
    print("   performAccessibilityAudit(.contrast), which reports a near-miss as")
    print("   \"Contrast nearly passed\" - measured at 4.54:1 in v26.3.")
    print("   Fix the Section 0.3 hexes to >= 5.0:1 now; it is far cheaper than")
    print("   discovering it once every screen is built on the palette.")
    print("   PRD Ultimate v6.4 Section 0.3 specifies 5.0:1 for this reason.")
    if STRICT:
        print("   --strict: treating the band as a failure.")
        sys.exit(1)
    print("   Not a failure by default: a WCAG-conformant palette is conformant.")
    sys.exit(0)

print("%s✅ FW-6 CONTRAST PASSED: every checked pair clears WCAG AA with audit margin.%s"
      % (GRN, NC))
sys.exit(0)
PY
exit $?
