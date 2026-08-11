#!/bin/bash
# gen-motion-tokens.sh — v26.1 (F-05) — AppMotion.swift, generated from the PRD
#
# WHY THIS EXISTS
# Before v26.1 the motion tokens were written out by hand in THREE places, with
# three different sets of numbers, and the Swift type had two different names:
#
#   PRD Section 14 "2H Motion Language System"   AppSpring / AppDuration / AppMotion
#   .claude/skills/ui/emotion-design/SKILL.md    enum AppAnimation, hardcoded springs
#   docs/workflow/PHASE_3.md TASK_3.4            "micro/short/medium/long" durations
#
# Measured on the shipped v26.0 tree: of the five spring tokens that map between
# the PRD and the skill, FOUR contradicted the PRD —
#
#     cardTap     0.4 /0.7   vs PRD card        0.35/0.80
#     appear      0.5 /0.8   vs PRD navigation  0.4 /0.86
#     modalSlide  0.45/0.85  vs PRD modal       0.5 /0.88
#     success     0.6 /0.5   vs PRD success     0.4 /0.5
#
# — the PRD's `list` spring had no equivalent at all, `AppDuration` did not exist
# in any form, TASK_3.4's four durations matched neither list, and SkeletonView
# was specified at 1.2s against the PRD's 1.60s. The PRD says "AppMotion.swift =
# single source of truth, do NOT edit manually" (rule H-01), so every one of
# those hand-written numbers was an unauthorised fork of a contract document.
#
# The tokens are DERIVED. Deriving them by hand is how they drifted.
#
# SECTION RESOLUTION
# Deliberately keyed on CONTENT, never on "Section 14". The section integers
# scattered through this framework are mostly wrong for the shipped template —
# that is the whole reason scripts/prd-contract-check.sh exists — and a
# renumbered PRD must not silently produce an empty token file.
#
# ── v26.2 (P0-1): the parser read a format the PRD never contained ───────────
# Up to v26.1 this script grepped the marker lines
#     "SPRING TOKEN LIBRARY (AppSpring):"
#     "DURATION TOKEN LIBRARY (AppDuration):"
#     "NAMED PRESETS (AppMotion):"
# followed by an INDENTED plain-text block. Those markers exist in exactly one
# place in the whole pipeline: the PRD generator's MASTER-PROMPT, inside its
# INTERNAL Phase 2H reasoning scaffold, which never reaches the emitted
# document. The shipped PRD template emits §14.1/14.2/14.3 as MARKDOWN TABLES:
#
#   | AppSpring.navigation | [response: 0.4 / dampingFraction: 0.86 / ...] | ... |
#   | AppDuration.skeleton | 1.6s looped | Skeleton shimmer cycle ... |
#   | AppMotion.screenEnter | AppSpring.navigation / AppDuration.standard | ... |
#
# Run against the real template, the old parser found neither marker and exited
# 1 — so Phase 3 TASK_3.4 could not generate AppMotion.swift at all, and
# hand-writing it is exactly what produced the four contradicting spring tokens
# described above. The parser below reads the tables the template actually
# emits, keyed on the `AppSpring.` / `AppDuration.` / `AppMotion.` cell prefix
# rather than on a heading number, so renumbering §14 cannot break it. The
# pre-v26.2 marker format is still honoured as a fallback for PRDs written
# against it.
#
# UNFILLED IS NOT A FAILURE. The v6.3 template ships §14.1 bracketed and blank
# (`[response: __ / dampingFraction: __]`) precisely so motion is decided per
# app instead of being identical in every PRD. A blank table means the PRD is
# not finished — INCONCLUSIVE (78), not FAIL — and generating from the
# reference-baseline column would silently reinstate the one-motion-language
# bug v6.3 exists to fix.
#
# Usage:
#   bash scripts/gen-motion-tokens.sh --prd <PRD.md> --out <AppMotion.swift>
#   bash scripts/gen-motion-tokens.sh --prd <PRD.md> --stdout
#   bash scripts/gen-motion-tokens.sh --prd <PRD.md> --check <AppMotion.swift>
#
# Exit: 0 PASS · 1 FAIL (drift / no motion tables at all) · 2 usage
#       78 INCONCLUSIVE (no PRD · no python3 · §14 present but unfilled)

set -uo pipefail

PRD=""; OUT=""; MODE="write"; CHECK_FILE=""

# `shift 2` with only one argument left FAILS and shifts NOTHING. This file runs
# under `set -uo pipefail` — no `-e` — so the loop then spins on the same $1
# forever. `gen-motion-tokens.sh --check` (the natural way to ask "is AppMotion
# in sync?", and how FW's motion-tokens gate invokes it when no path is given)
# hung with zero output until SIGKILL. A hang is the worst outcome a gate can
# have: it is not PASS, FAIL or INCONCLUSIVE, and this framework has no
# `timeout` binary on macOS to bound it (see F-22). take_value() shifts exactly
# what it consumed. Found by executing the script, not by reading it. (v26.1)
take_value() {                      # take_value <flag>; sets VALUE, sets SHIFTED
  if [ $# -lt 2 ] || case "${2:-}" in --*) true ;; *) false ;; esac; then
    VALUE=""; SHIFTED=1
  else
    VALUE="$2"; SHIFTED=2
  fi
}

while [ $# -gt 0 ]; do
  case "$1" in
    --prd)    take_value "$@"; PRD="$VALUE";        shift "$SHIFTED" ;;
    --out)    take_value "$@"; OUT="$VALUE";        shift "$SHIFTED" ;;
    --check)  take_value "$@"; CHECK_FILE="$VALUE"; MODE="check"; shift "$SHIFTED" ;;
    --stdout) MODE="stdout"; shift ;;
    -h|--help) sed -n '1,40p' "$0"; exit 0 ;;
    *) echo "gen-motion-tokens.sh: unknown argument '$1'" >&2; exit 2 ;;
  esac
done

# ── Locate the PRD if not given ────────────────────────────────────────────
if [ -z "$PRD" ]; then
  for c in PRD.md docs/PRD.md ProjectDocs/PRD.md .claude/context/PRD.md; do
    [ -f "$c" ] && { PRD="$c"; break; }
  done
fi
if [ -z "$PRD" ] || [ ! -f "$PRD" ]; then
  echo "⊘ INCONCLUSIVE: no PRD found (looked for PRD.md, docs/PRD.md, ProjectDocs/PRD.md)." >&2
  echo "   Pass one explicitly: --prd path/to/PRD.md" >&2
  echo "   Not a FAIL — the generator was never told what to derive from." >&2
  exit 78
fi

command -v python3 >/dev/null 2>&1 || { echo "⊘ INCONCLUSIVE: python3 not on PATH" >&2; exit 78; }

GEN="$(PRD="$PRD" python3 - <<'PY'
import os, re, sys

src = open(os.environ["PRD"], encoding="utf-8", errors="replace").read()

springs, durations, presets = [], [], []
unfilled = []          # (token, cell) pairs still carrying a [__] placeholder

# ── PRIMARY PARSER: the §14.1/14.2/14.3 markdown tables ─────────────────────
# Scoped to the Motion Language section when the PRD has one (resolved by
# HEADING TEXT, never by number), so a token name mentioned in a Features table
# elsewhere cannot be mistaken for a definition. Falls back to the whole
# document for PRDs that carry the tables without that heading.
m = re.search(r'^#{1,3}[^\n]*MOTION LANGUAGE[^\n]*$', src, re.M | re.I)
if m:
    nxt = re.search(r'^#{1,2} [^\n]*$', src[m.end():], re.M)
    motion_src = src[m.end():m.end() + nxt.start()] if nxt else src[m.end():]
else:
    motion_src = src

def table_rows(prefix):
    """Every markdown table row whose FIRST cell is `<prefix>.<name>`.

    Returns [(name, [remaining cells])]. Keyed on the cell prefix rather than
    on a heading number: §14 can be renumbered, retitled or reordered and this
    still resolves. Non-token rows do not match, because there the token is
    not in column one: the `**Derivation note**` row that closes §14.1, and
    §14.5 rows of the form `| [Screen A] → [Screen B] | AppMotion.screenEnter |`.

    (Apostrophes are avoided throughout this heredoc, deliberately. bash 3.2 —
    the /bin/bash that macOS still ships — tracks quote state inside a quoted
    heredoc when that heredoc sits in a $(...) substitution. An unpaired
    apostrophe in a PYTHON comment here is therefore a syntax error in the
    SHELL, reported several hundred lines away at the closing paren. Verified:
    bash -n rejects it. Use the U+2019 character or reword.)
    """
    out = []
    pat = re.compile(r'^\*{0,2}`?' + prefix + r'\.([A-Za-z0-9_]+)`?\*{0,2}$')
    for line in motion_src.splitlines():
        s = line.strip()
        if not s.startswith("|"):
            continue
        cells = [c.strip() for c in s.strip("|").split("|")]
        if len(cells) < 2:
            continue
        k = pat.match(cells[0])
        if k:
            out.append((k.group(1), cells[1:]))
    return out

def note_of(cells):
    """The Use Case column is always last; a 2-column table has no note."""
    return cells[-1] if len(cells) >= 2 else ""

for name, cells in table_rows("AppSpring"):
    val = cells[0]
    if "__" in val:
        unfilled.append(("AppSpring." + name, val)); continue
    v = re.search(r'response:\s*([\d.]+).*?dampingFraction:\s*([\d.]+)', val, re.S)
    if not v:                       # bare `0.4 / 0.86 / 0` form
        v = re.match(r'\[?\s*([\d.]+)\s*/\s*([\d.]+)', val)
    if v:
        springs.append((name, v.group(1), v.group(2), note_of(cells)))

for name, cells in table_rows("AppDuration"):
    val = cells[0]
    if "__" in val:
        unfilled.append(("AppDuration." + name, val)); continue
    v = re.search(r'([\d.]+)\s*s\b', val)
    if v:
        durations.append((name, v.group(1), note_of(cells)))

for name, cells in table_rows("AppMotion"):
    spec  = cells[0]
    scope = cells[1] if len(cells) > 1 else ""
    if "__" in spec:
        unfilled.append(("AppMotion." + name, spec)); continue
    presets.append((name, spec, scope))

# ── FALLBACK PARSER: the pre-v26.2 indented marker blocks ───────────────────
# Kept so a PRD authored against the old "SPRING TOKEN LIBRARY (AppSpring):"
# format still generates. Tried only when the tables yielded nothing.
if not springs and not durations:
    def block(marker):
        mm = re.search(re.escape(marker), src)
        if not mm:
            return []
        out = []
        for line in src[mm.end():].splitlines()[1:]:
            if not line.strip() or not line.startswith((" ", "\t")):
                break
            out.append(line)
        return out

    for line in block("SPRING TOKEN LIBRARY (AppSpring):"):
        mm = re.match(r'\s*(\w+):\s*response:\s*([\d.]+)\s+dampingFraction:\s*([\d.]+)\s*(?:→\s*(.*))?', line)
        if mm:
            springs.append((mm.group(1), mm.group(2), mm.group(3), (mm.group(4) or "").strip()))
    for line in block("DURATION TOKEN LIBRARY (AppDuration):"):
        mm = re.match(r'\s*(\w+):\s*([\d.]+)\s*s\b\s*(?:(looped))?\s*(?:→\s*(.*))?', line)
        if mm:
            durations.append((mm.group(1), mm.group(2), (mm.group(4) or "").strip()))
    for line in block("NAMED PRESETS (AppMotion):"):
        mm = re.match(r'\s*([\w/ ]+?):\s*(.+)$', line)
        if mm:
            presets.append((mm.group(1).strip(), mm.group(2).strip(), ""))

# ── Outcome triage: FAIL vs INCONCLUSIVE ────────────────────────────────────
if not springs and not durations:
    if unfilled:
        sys.stderr.write(
            "⊘ INCONCLUSIVE: the PRD's Motion Language tables are present but\n"
            "  UNFILLED — every value is still the `[__]` template placeholder:\n")
        for tok, cell in unfilled[:8]:
            sys.stderr.write("      %-24s %s\n" % (tok, cell))
        sys.stderr.write(
            "  Fill §14.1/14.2/14.3 from §0.5.5's motion personality, then rerun.\n"
            "  Not a FAIL — the PRD is unfinished, not wrong. AppMotion.swift is\n"
            "  NOT generated from the reference-baseline column: that column is a\n"
            "  starting point, and deriving from it is how every app this\n"
            "  generator produced ended up with one identical motion language.\n")
        sys.exit(78)
    sys.stderr.write(
        "FAIL: no Motion Language System tables found in the PRD.\n"
        "      Expected §14.1/14.2/14.3 markdown tables whose first column is\n"
        "      `AppSpring.<name>` / `AppDuration.<name>` / `AppMotion.<name>`\n"
        "      (or the legacy 'SPRING TOKEN LIBRARY (AppSpring):' blocks).\n"
        "      AppMotion.swift is derived from those tables; without them there\n"
        "      is nothing to derive and an empty token file would be worse than\n"
        "      no file. Add Section 14 Motion Language System.\n")
    sys.exit(1)

# Partially filled is still INCONCLUSIVE: half a motion contract generates a
# token file that silently omits whatever the author had not decided yet.
if unfilled:
    sys.stderr.write(
        "⊘ INCONCLUSIVE: %d Motion Language value(s) still unfilled:\n" % len(unfilled))
    for tok, cell in unfilled[:8]:
        sys.stderr.write("      %-24s %s\n" % (tok, cell))
    sys.stderr.write("  Fill them from §0.5.5, then rerun. Not a FAIL — unfinished, not wrong.\n")
    sys.exit(78)

def camel(s):
    parts = re.split(r'[^A-Za-z0-9]+', s)
    return parts[0][:1].lower() + parts[0][1:] + "".join(p.capitalize() for p in parts[1:])

L = []
w = L.append
w("// AppMotion.swift — GENERATED from the PRD Motion Language System.")
w("// DO NOT EDIT MANUALLY (PRD motion rule H-01: AppMotion is the single")
w("// source of truth). Regenerate with:")
w("//     bash scripts/gen-motion-tokens.sh --prd <PRD.md> --out <this file>")
w("//")
w("// Every value below is transcribed from the PRD's token tables. If a value")
w("// here looks wrong, the PRD is wrong — change it there and regenerate.")
w("")
w("import SwiftUI")
w("")

if springs:
    w("/// Spring tokens — PRD §14.1 Spring Tokens (`AppSpring`).")
    w("public enum AppSpring {")
    for name, resp, damp, note in springs:
        if note:
            w(f"    /// {note}")
        w(f"    public static let {camel(name)} = Animation.spring(response: {resp}, dampingFraction: {damp})")
    w("}")
    w("")

if durations:
    w("/// Duration tokens — PRD §14.2 Duration Tokens (`AppDuration`).")
    w("public enum AppDuration {")
    for name, secs, note in durations:
        if note:
            w(f"    /// {note}")
        w(f"    public static let {camel(name)}: TimeInterval = {secs}")
    w("}")
    w("")

w("/// Named presets — PRD §14.3 Named Presets (`AppMotion`).")
w("///")
w("/// PRD motion rule H-04 requires `@Environment(\\.accessibilityReduceMotion)`")
w("/// in every View that uses a spring. Use `AppMotion.respecting(_:reduceMotion:)`")
w("/// rather than reading `UIAccessibility.isReduceMotionEnabled`: the UIKit")
w("/// global is not observed by SwiftUI, so a View reading it does not re-render")
w("/// when the user changes the setting.")
w("public enum AppMotion {")

sp = [camel(n) for n, _, _, _ in springs]
du = [camel(n) for n, _, _ in durations]

def preset_ref(pname, spec):
    """Resolve one PRD preset line to a Swift Animation expression.

    FOUR derivation rules, in priority order. They are rules, not a lookup
    table: a hand-written table of preset->animation would be exactly the
    fourth hand-maintained copy of the motion contract that this script was
    written to abolish.

      1. The spec names a spring explicitly ("AppSpring.navigation").
      2. The preset NAME contains a spring token's name — buttonPress→button,
         successBounce→success, listItemAppear→list. The PRD names its presets
         after the token they are built from; that is the affordance being used.
      3. The spec names, or the preset name contains, a duration token.
         "loop"/"looped" in the spec makes it a linear repeatForever (the PRD
         only ever loops the shimmer, and says "linear loop" in that line).
      4. A bare "N.NNs" literal in the spec (errorShake's 0.40s).

    Returns None if none apply — the caller then emits the preset as a comment
    only, rather than inventing a value.
    """
    low = re.sub(r'[^a-z0-9]', '', pname.lower())

    m = re.search(r'AppSpring\.(\w+)', spec)
    if m and camel(m.group(1)) in sp:
        return f"AppSpring.{camel(m.group(1))}"

    for s in sp:
        if s.lower() in low:
            return f"AppSpring.{s}"

    looped = bool(re.search(r'\bloop(ed)?\b', spec, re.I))
    dref = None
    m = re.search(r'AppDuration\.(\w+)', spec)
    if m and camel(m.group(1)) in du:
        dref = f"AppDuration.{camel(m.group(1))}"
    else:
        for d in du:
            if d.lower() in low:
                dref = f"AppDuration.{d}"
                break
    # Rule 3b (v26.7): the spec says "linear" WITHOUT saying "loop".
    # Must be checked before the easeInOut fallbacks below, because for a token
    # representing real elapsed time — the TideWindow windowBandFill band is the
    # case that exposed this — easing the curve misstates the clock. A PRD that
    # writes "Linear" does so precisely to forbid easing, so returning an eased
    # animation here would invert the contract this script exists to transcribe.
    # NOTE: no apostrophes in this block. The Python body is a heredoc inside a
    # command substitution, where bash still scans for matching quotes.
    linear = bool(re.search(r'\blinear\b', spec, re.I))

    if dref:
        if looped:
            return f"Animation.linear(duration: {dref}).repeatForever(autoreverses: false)"
        if linear:
            return f"Animation.linear(duration: {dref})"
        return f"Animation.easeInOut(duration: {dref})"

    m = re.search(r'([\d.]+)\s*s\b', spec)
    if m:
        if looped:
            return f"Animation.linear(duration: {m.group(1)}).repeatForever(autoreverses: false)"
        if linear:
            return f"Animation.linear(duration: {m.group(1)})"
        return f"Animation.easeInOut(duration: {m.group(1)})"
    return None

for pname, spec, scope in presets:
    w(f"    /// PRD: {pname}: {spec}")
    ref = preset_ref(pname, spec)
    if ref is None:
        w(f"    // NOT DERIVABLE from the PRD line above — no spring, duration or")
        w(f"    // literal to key on. Add one to the PRD and regenerate.")
        continue
    # "screenEnter / screenExit" is one PRD line declaring two presets.
    for part in pname.split("/"):
        key = camel(part.strip())
        if key:
            w(f"    public static let {key} = {ref}")

# H-05 stagger constants, transcribed from whichever preset row carries them.
# Scanned across the preset spec AND its Scope column: the §14.3 table puts
# the interval in "Spring + Duration" (`AppSpring.list + stagger 0.04s`) and
# the cap in "Scope / Use" (`LazyVStack items; max 6 staggered`), so a scan of
# the spec alone would find the interval and silently drop the cap.
for pname, spec, scope in presets:
    row = spec + " " + scope
    m = re.search(r'stagger\s*([\d.]+)\s*s', row, re.I)
    if m:
        w("")
        w(f"    /// PRD H-05 stagger interval ({pname}).")
        w(f"    public static let staggerInterval: TimeInterval = {m.group(1)}")
    m = re.search(r'HARD CAP\s*(\d+)', row, re.I) or re.search(r'max\s*(\d+)\s*stagger', row, re.I)
    if m:
        w(f"    /// PRD H-05: items past this index appear instantly, un-staggered.")
        w(f"    public static let staggerCap: Int = {m.group(1)}")
w("")
w("    /// H-04. Collapses any preset to a short linear fade when the user has")
w("    /// asked for reduced motion. Pass the value from")
w("    /// `@Environment(\\.accessibilityReduceMotion) private var reduceMotion`.")
w("    public static func respecting(_ preferred: Animation, reduceMotion: Bool) -> Animation {")
# The fallback duration is DERIVED, not chosen. A hardcoded literal here is
# the same unauthorised fork this generator exists to abolish: it sat at 0.15s
# while TideWindow PRD 19.4 specifies the reduce-motion alternative at
# AppDuration.fast (0.18s in that PRD, 0.20s at the reference baseline).
# Emitting the token keeps it correct for every PRD instead of one.
w("        reduceMotion ? .easeInOut(duration: AppDuration.fast) : preferred")
w("    }")
w("}")
print("\n".join(L))
PY
)"
rc=$?
[ $rc -ne 0 ] && exit $rc

case "$MODE" in
  stdout) printf '%s\n' "$GEN" ;;
  write)
    [ -z "$OUT" ] && { echo "gen-motion-tokens.sh: --out <file> required (or --stdout)" >&2; exit 2; }
    mkdir -p "$(dirname "$OUT")"
    printf '%s\n' "$GEN" > "$OUT"
    echo "✅ wrote $OUT ($(printf '%s\n' "$GEN" | wc -l | tr -d ' ') lines) from $PRD"
    ;;
  check)
    # `--check` with no path: discover AppMotion.swift the same way the PRD is
    # discovered, rather than diffing against the empty string. (v26.1)
    if [ -z "$CHECK_FILE" ]; then
      CHECK_FILE=$(find . -name "AppMotion.swift" -not -path "*/.build/*" 2>/dev/null | head -1)
    fi
    if [ -z "$CHECK_FILE" ]; then
      echo "⊘ INCONCLUSIVE: no AppMotion.swift found under $(pwd)." >&2
      echo "   Pass one explicitly: --check path/to/AppMotion.swift" >&2
      echo "   Not a FAIL — there is nothing to compare the PRD against yet." >&2
      exit 78
    fi
    [ -f "$CHECK_FILE" ] || { echo "⊘ INCONCLUSIVE: $CHECK_FILE does not exist yet" >&2; exit 78; }
    if printf '%s\n' "$GEN" | diff -u "$CHECK_FILE" - >/dev/null 2>&1; then
      echo "✅ $CHECK_FILE matches the PRD motion tables"
      exit 0
    fi
    echo "❌ $CHECK_FILE has DRIFTED from $PRD" >&2
    echo "   (left = on disk, right = derived from the PRD)" >&2
    printf '%s\n' "$GEN" | diff -u "$CHECK_FILE" - | sed 's/^/   /' >&2
    echo "   Fix the PRD, then: bash scripts/gen-motion-tokens.sh --prd $PRD --out $CHECK_FILE" >&2
    exit 1
    ;;
esac
