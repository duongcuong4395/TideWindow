#!/bin/bash
# scripts/lib/prd-slice-diff.sh — shared library (v24.12)
#
# Extracted from the v24.11 file-changed.sh PRD-diff block so the SAME
# section-hash logic can run from two trigger points instead of one:
#
#   1. .claude/hooks/file-changed.sh   — PostToolUse on Write|Edit|str_replace|
#      MultiEdit. This DOES fire when Claude itself edits the PRD (contrary
#      to that hook's old header comment, which said "outside Claude" —
#      PostToolUse fires on Claude's own tool calls; that comment was wrong
#      and is fixed in this release).
#   2. .claude/hooks/session-start.sh  — the one case PostToolUse can NEVER
#      catch: the PRD edited by a human directly (Xcode, VS Code, git pull)
#      while Claude Code was not running. Nothing fires mid-session for
#      that, so v24.12 runs the same diff once at SessionStart against
#      whatever changed since the last snapshot.
#
# Also adds a verification LEDGER (v24.12) that v24.11 didn't have:
# v24.11's hook printed "regenerate these slices" but never checked whether
# anyone actually did. This library appends one line per flagged slice to
# .claude/context/.prd-snapshot/pending-verification.log, and callers who
# regenerate a slice (Write/Edit on .claude/context/*.md) clear the matching
# line via clear_pending_for_slice(). Anything still pending is a real,
# checkable signal — used by session-start.sh (warns) and
# scripts/context-slice-audit.sh (fails CI).
#
# Usage: source this file, then call:
#   prd_diff_and_ledger "<path-to-PRD.md>"
#   report_pending                     # prints unresolved ledger entries
#   clear_pending_for_slice "<slice>"  # called when a slice file is written

_SNAPSHOT_DIR=".claude/context/.prd-snapshot"
_CUR_DIR="$_SNAPSHOT_DIR/current"
_PREV_DIR="$_SNAPSHOT_DIR/prev"
_LEDGER="$_SNAPSHOT_DIR/pending-verification.log"

hash_of() {
  if command -v sha256sum >/dev/null 2>&1; then
    sha256sum "$1" | cut -d' ' -f1
  else
    shasum -a 256 "$1" | cut -d' ' -f1
  fi
}

slugify() {
  echo "$1" | tr '[:upper:]' '[:lower:]' | sed -E 's/[^a-z0-9]+/-/g; s/^-+|-+$//g' | cut -c1-80
}

# Map a PRD "## " heading line to the .claude/context/ slice it feeds.
# Same section-number convention used across .claude/rules/*.md, with a
# keyword fallback for PRDs that don't number sections the same way.
map_heading_to_slice() {
  local h="$1"
  local hl num
  hl=$(echo "$h" | tr '[:upper:]' '[:lower:]')
  num=$(echo "$h" | grep -oE '[0-9]+' | head -n1)
  case "$num" in
    3|4) echo ".claude/context/domain-model.md"; return ;;
    5) echo ".claude/context/features/*.md (see feature IDs below)"; return ;;
    7) echo ".claude/context/nfr-security.md"; return ;;
    12|13) echo ".claude/context/design-system.md"; return ;;
    14) echo ".claude/context/nfr-security.md"; return ;;
    15) echo ".claude/context/ux-behavior.md"; return ;;
    16|17) echo ".claude/context/interaction.md"; return ;;
  esac
  case "$hl" in
    *data\ model*|*domain\ rule*|*entit*) echo ".claude/context/domain-model.md" ;;
    *color*|*component*|*design\ token*|*motion*) echo ".claude/context/design-system.md" ;;
    *performance*|*security*|*privacy*|*accessibilit*) echo ".claude/context/nfr-security.md" ;;
    *psycholog*|*cognitive*|*jtbd*) echo ".claude/context/ux-behavior.md" ;;
    *choreograph*|*gesture*|*haptic*|*native\ ios*) echo ".claude/context/interaction.md" ;;
    *feature*|*acceptance\ criteria*) echo ".claude/context/features/*.md (see feature IDs below)" ;;
    *) echo "(unmapped — no matching slice; check if PROJECT_CONTEXT.md needs a manual update)" ;;
  esac
}

# Append one ledger line per (slice, heading) pair. Idempotent-ish: doesn't
# dedupe against existing pending lines for the same slice, since a second
# unresolved change to the same slice is meaningful (still not regenerated).
_ledger_add() {
  local slice="$1" heading="$2"
  mkdir -p "$_SNAPSHOT_DIR"
  printf '%s\t%s\t%s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$slice" "$heading" >> "$_LEDGER"
}

# Call when a .claude/context/*.md slice file is written/edited — clears any
# pending ledger entries for that exact slice path (real-time loop close).
clear_pending_for_slice() {
  local slice_path="$1"
  [ -f "$_LEDGER" ] || return 0
  local tmp
  tmp="$(mktemp)"
  grep -vF "	${slice_path}	" "$_LEDGER" > "$tmp" 2>/dev/null || true
  local before after
  before=$(wc -l < "$_LEDGER" 2>/dev/null | tr -d ' ')
  after=$(wc -l < "$tmp" 2>/dev/null | tr -d ' ')
  mv "$tmp" "$_LEDGER"
  if [ "${before:-0}" != "${after:-0}" ]; then
    echo "✅ [ContextSlice] ${slice_path} regenerated — verification cleared"
  fi
}

# Print any still-unresolved ledger entries (grouped by slice). Returns
# non-zero exit status if any exist, so callers can use it as a check.
report_pending() {
  [ -f "$_LEDGER" ] && [ -s "$_LEDGER" ] || return 0
  local count
  count=$(wc -l < "$_LEDGER" | tr -d ' ')
  echo "⚠️  [ContextSlice] ${count} PRD change(s) flagged but NOT yet reflected in their slice:"
  # unique slice paths, each with its most recent flagged heading
  cut -f2 "$_LEDGER" | sort -u | while read -r slice; do
    last_heading=$(grep -F "	${slice}	" "$_LEDGER" | tail -1 | cut -f3)
    echo "   - ${slice}  (last flagged: ${last_heading})"
  done
  return 1
}

# Core diff: split $1 (a PRD file) into "## " sections, hash each, diff
# against $_PREV_DIR, report + ledger any changes, then roll current → prev.
# First run (no $_PREV_DIR) just establishes the baseline, silently.
prd_diff_and_ledger() {
  local prd_file="$1"
  [ -f "$prd_file" ] || return 0

  mkdir -p "$_SNAPSHOT_DIR"
  shopt -s nullglob
  rm -rf "$_CUR_DIR" && mkdir -p "$_CUR_DIR"

  awk -v out="$_CUR_DIR" '
    /^## / {
      heading = $0; idx++
      hfile = sprintf("%s/%03d.heading", out, idx)
      print heading > hfile
      close(hfile)
      next
    }
    idx > 0 {
      bfile = sprintf("%s/%03d.body", out, idx)
      print >> bfile
    }
  ' "$prd_file"

  for hfile in "$_CUR_DIR"/*.heading; do
    [ -e "$hfile" ] || continue
    n="${hfile%.heading}"
    heading="$(cat "$hfile")"
    body="$n.body"
    key="$(slugify "$heading")"
    [ -z "$key" ] && key="section-$(basename "$n")"
    cat "$hfile" "$body" 2>/dev/null > "$_CUR_DIR/${key}.section" 2>/dev/null
    rm -f "$hfile" "$body"
  done

  local first_run=0
  [ -d "$_PREV_DIR" ] || first_run=1

  if [ "$first_run" = "1" ]; then
    echo "📋 [ContextSlice] PRD snapshot created (first run) — no prior version to diff against, nothing to report."
  else
    local changed=()
    for f in "$_CUR_DIR"/*.section; do
      [ -e "$f" ] || continue
      key="$(basename "$f" .section)"
      if [ ! -f "$_PREV_DIR/${key}.section" ] || [ "$(hash_of "$f")" != "$(hash_of "$_PREV_DIR/${key}.section")" ]; then
        changed+=("$(head -n1 "$f")")
      fi
    done
    for f in "$_PREV_DIR"/*.section; do
      [ -e "$f" ] || continue
      key="$(basename "$f" .section)"
      if [ ! -f "$_CUR_DIR/${key}.section" ]; then
        changed+=("$(head -n1 "$f") [REMOVED]")
      fi
    done

    if [ ${#changed[@]} -eq 0 ]; then
      echo "📋 [ContextSlice] PRD touched but no section content changed — nothing to regenerate."
    else
      echo "📋 [ContextSlice] PRD changed — ${#changed[@]} section(s) affected. Regenerate ONLY these slices (do not re-run all of /init-prd STEP 3):"
      for h in "${changed[@]}"; do
        slice=$(map_heading_to_slice "$h")
        echo "   - ${h}"
        echo "     → ${slice}"
        if echo "$slice" | grep -q "features/\*.md"; then
          key="$(slugify "$h")"
          ids=$(grep -ohE "F-[0-9]{3}" "$_CUR_DIR/${key}.section" 2>/dev/null | sort -u | tr '\n' ' ')
          [ -n "$ids" ] && echo "     feature IDs in this section: $ids — grep .claude/context/features/*.md for these to find the exact file(s) to regenerate"
          # Ledger per-feature so verification is precise, not just "features/*.md"
          for id in $ids; do
            fid_lower=$(echo "$id" | tr '[:upper:]' '[:lower:]')
            match=$(ls .claude/context/features/${fid_lower}-*.md 2>/dev/null | head -1)
            _ledger_add "${match:-.claude/context/features/${fid_lower}-*.md}" "$h"
          done
          [ -z "$ids" ] && _ledger_add "$slice" "$h"
        else
          _ledger_add "$slice" "$h"
        fi
      done
    fi
  fi

  rm -rf "$_PREV_DIR"
  mv "$_CUR_DIR" "$_PREV_DIR"
}
