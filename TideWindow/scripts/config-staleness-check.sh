#!/bin/bash
# config-staleness-check.sh — iOS Claude Code Framework v26.7 (new)
# Usage: bash scripts/config-staleness-check.sh
#
# Anthropic's own guidance on running Claude Code in large codebases is
# explicit that skills/hooks/rules built to compensate for a specific
# model's limitations become overhead once that limitation no longer
# exists, and recommends a real configuration review roughly every 3-6
# months — not just when something visibly breaks. This framework had no
# tooling for that before v24.14; audits only ever happened reactively
# (see CHANGELOG.md v24.8/v24.9/v24.13 — all triggered by a person noticing
# something, not by a scheduled check). This script doesn't replace human
# judgment on what to prune — it just surfaces candidates.
#
# Every check here is best-effort and non-blocking. Exit code is always 0;
# this is a report, not a gate.

echo "=== Config Staleness Check ($(date -u '+%Y-%m-%d')) ==="
echo ""

# --- 1. Model pin age -------------------------------------------------
echo "--- Agent model pins ---"
TODAY_EPOCH=$(date -u +%s)
for f in .claude/agents/*.md; do
  [ -f "$f" ] || continue
  NAME=$(basename "$f" .md)
  MODEL_LINE=$(grep -m1 "^model:" "$f" 2>/dev/null | sed 's/^model: *//')
  [ -n "$MODEL_LINE" ] || { echo "  ⚠️  ${NAME}: no 'model:' field set (falls back to default)"; continue; }

  # Many Claude model strings embed a YYYYMMDD date, e.g. claude-sonnet-4-20250514.
  # Aliases like claude-sonnet-5 / claude-opus-4-8 don't carry a date — those
  # roll forward automatically and can't be dated this way; note and skip.
  DATE_PART=$(echo "$MODEL_LINE" | grep -oE '[0-9]{8}$' || true)
  if [ -z "$DATE_PART" ]; then
    echo "  ℹ️  ${NAME}: ${MODEL_LINE} (rolling alias, not a dated snapshot — can't auto-check age)"
    continue
  fi

  Y=${DATE_PART:0:4}; M=${DATE_PART:4:2}; D=${DATE_PART:6:2}
  MODEL_EPOCH=$(date -u -d "${Y}-${M}-${D}" +%s 2>/dev/null || date -u -j -f "%Y-%m-%d" "${Y}-${M}-${D}" +%s 2>/dev/null || echo "")
  if [ -z "$MODEL_EPOCH" ]; then
    echo "  ℹ️  ${NAME}: ${MODEL_LINE} (couldn't parse date, skipping age check)"
    continue
  fi
  AGE_DAYS=$(( (TODAY_EPOCH - MODEL_EPOCH) / 86400 ))
  if [ "$AGE_DAYS" -gt 180 ]; then
    echo "  ⚠️  ${NAME}: ${MODEL_LINE} — snapshot is ${AGE_DAYS} days old (>6 months). Check if a newer model fits better."
  else
    echo "  ✓  ${NAME}: ${MODEL_LINE} — ${AGE_DAYS} days old"
  fi
done

# --- 2. CLAUDE.md size -------------------------------------------------
echo ""
echo "--- CLAUDE.md size ---"
if [ -f "CLAUDE.md" ]; then
  LINES=$(wc -l < CLAUDE.md | tr -d ' ')
  if [ "$LINES" -gt 250 ]; then
    echo "  ⚠️  CLAUDE.md is ${LINES} lines. Claude Code's own best-practices docs warn"
    echo "     that a bloated CLAUDE.md causes Claude to miss its own instructions."
    echo "     Look for prose that belongs in CHANGELOG.md, a skill, or a rule instead."
  else
    echo "  ✓  CLAUDE.md is ${LINES} lines (under the 250-line watch threshold)"
  fi
else
  echo "  ℹ️  No CLAUDE.md found in current directory."
fi

# --- 3. Skill usage (delegates to skill-usage-report.sh if present) ---
echo ""
echo "--- Skill usage ---"
if [ -f "scripts/skill-usage-report.sh" ]; then
  bash scripts/skill-usage-report.sh 2>/dev/null | grep -A2 "Never triggered" | head -3
  echo "  (full report: bash scripts/skill-usage-report.sh)"
else
  echo "  ℹ️  scripts/skill-usage-report.sh not found."
fi

# --- 4. Files untouched for a long time (git-based, best-effort) ------
echo ""
echo "--- Rules/hooks not modified in 6+ months (git history, best-effort) ---"
if command -v git >/dev/null 2>&1 && git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  SIX_MONTHS_AGO=$(date -u -d "-180 days" '+%Y-%m-%d' 2>/dev/null || date -u -v-180d '+%Y-%m-%d' 2>/dev/null || echo "")
  FOUND_ANY=0
  for f in .claude/rules/*.md .claude/hooks/*.sh; do
    [ -f "$f" ] || continue
    LAST_COMMIT=$(git log -1 --format=%cd --date=short -- "$f" 2>/dev/null)
    [ -n "$LAST_COMMIT" ] || continue
    if [ -n "$SIX_MONTHS_AGO" ] && [[ "$LAST_COMMIT" < "$SIX_MONTHS_AGO" ]]; then
      echo "  - $f (last touched ${LAST_COMMIT})"
      FOUND_ANY=1
    fi
  done
  [ "$FOUND_ANY" -eq 0 ] && echo "  (none — everything has been touched within 6 months, or this is a fresh clone with squashed/shallow history)"
  echo ""
  echo "  A file not being touched isn't itself a problem — it may just be correct"
  echo "  and stable. Worth a second look only if it also compensates for a specific"
  echo "  old-model limitation that may no longer apply."
else
  echo "  ℹ️  Not a git repo (or git not available) — skipping."
fi

echo ""
echo "=== End of report. This is informational — nothing here fails a build. ==="

mkdir -p .claude/agent-memory 2>/dev/null || true
date -u '+%Y-%m-%dT%H:%M:%SZ' >> .claude/agent-memory/.last-staleness-check 2>/dev/null || true

exit 0
