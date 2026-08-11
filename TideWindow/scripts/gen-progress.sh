#!/usr/bin/env bash
# =============================================================================
# gen-progress.sh — THE canonical PROGRESS.md generator (v26.1, fixes F-01)
# =============================================================================
# Before v26.1 three different writers hand-rolled their own PROGRESS.md
# skeleton: ensure-session.sh (TOTAL_PHASES 10, Phase 6 = 6.1/6.2/6.3),
# .claude/commands/init-prd.md (TOTAL_PHASES 11, Phase 6 = 6.0-6.5) and
# docs/workflow/PHASE_6.md (which actually defines 6.0-6.8). None of them
# emitted a Phase 2.5, Phase 3.5, TASK_6.7, TASK_6.8 or Phase 11 row.
#
# /go SECTION 2.1 takes its next task from PROGRESS.md. A task with no row is a
# task that never runs — so FW-19 (Phase 3.5, the only generative gate) and
# FW-18 (TASK_6.8, the only gate a screen can fail for being generic) were
# unreachable at runtime while passing every conformance check, because
# conformance.sh section 3 tests that gate ids are CITED in prose, not that
# they are REACHABLE by the scheduler.
#
# This script is now the single writer. It derives the schedule from
# docs/BUILD_WORKFLOW.md's slice index (phase order + names + slice paths) and
# from each slice's own `### TASK_<id>:` headings — so a task added to a phase
# slice appears in PROGRESS.md automatically and cannot drift again.
#
# Usage:
#   bash scripts/gen-progress.sh [--app-name NAME] [--out FILE] [--root DIR]
#                                [--stdout] [--force]
#
# Exit codes: 0 ok · 1 error · 78 INCONCLUSIVE (workflow index unreadable)
# =============================================================================

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
FRAMEWORK_ROOT="$(dirname "$SCRIPT_DIR")"

APP_NAME=""
OUT=""
PROJECT_ROOT=""
TO_STDOUT=0
FORCE=0

while [ $# -gt 0 ]; do
  case "$1" in
    --app-name) APP_NAME="${2:-}"; shift 2 ;;
    --out)      OUT="${2:-}"; shift 2 ;;
    --root)     PROJECT_ROOT="${2:-}"; shift 2 ;;
    --stdout)   TO_STDOUT=1; shift ;;
    --force)    FORCE=1; shift ;;
    -h|--help)  sed -n '2,30p' "${BASH_SOURCE[0]}"; exit 0 ;;
    *) echo "gen-progress.sh: unknown argument '$1'" >&2; exit 1 ;;
  esac
done

PROJECT_ROOT="${PROJECT_ROOT:-$(pwd)}"
OUT="${OUT:-$PROJECT_ROOT/PROGRESS.md}"

# The workflow index and slices always live with the framework, not with the
# generated project — a project scaffolded elsewhere still schedules correctly.
INDEX="$FRAMEWORK_ROOT/docs/BUILD_WORKFLOW.md"
SLICE_DIR="$FRAMEWORK_ROOT/docs/workflow"

if [ ! -f "$INDEX" ]; then
  echo "⊘ INCONCLUSIVE: cannot read the phase slice index at $INDEX" >&2
  echo "   PROGRESS.md is generated FROM that index; refusing to invent a schedule." >&2
  exit 78
fi

# ── App name ─────────────────────────────────────────────────────────────────
if [ -z "$APP_NAME" ] && [ -f "$PROJECT_ROOT/PROJECT_CONTEXT.md" ]; then
  APP_NAME=$(grep -m1 '^\*\*App Name\*\*:' "$PROJECT_ROOT/PROJECT_CONTEXT.md" \
    | sed 's/^\*\*App Name\*\*: *//' | tr -d '[:space:]')
fi
APP_NAME="${APP_NAME:-[AppName]}"

TS=$(date '+%Y-%m-%d %H:%M:%S')

# ── 1. Canonical phase ORDER, from the index's arrow chain ───────────────────
# "1 → 2 → 2.5 → 3 → 3.5 → 4 → 5 → 6 → 7 → 8 → 9 → 10 → 11"
# Read from the arrow chain and NOT from the table's row order, because the
# table lists 3.5 above 2.5 while the chain has the execution order right.
PHASE_ORDER=$(grep -m1 -E '^[0-9][0-9.]* *→' "$INDEX" \
  | tr '→' '\n' | tr -d ' ' | grep -E '^[0-9][0-9.]*$')

if [ -z "$PHASE_ORDER" ]; then
  echo "⊘ INCONCLUSIVE: no phase order chain found in $INDEX" >&2
  exit 78
fi

# ── 2. Phase NAME + SLICE path, from the index table ─────────────────────────
phase_name() {
  grep -m1 -E "^\| *\`$1\` *\|" "$INDEX" \
    | awk -F'|' '{print $3}' \
    | sed -e 's/\*\*//g' -e 's/ *(.*//' -e 's/^ *//' -e 's/ *$//'
}
phase_slice() {
  grep -m1 -E "^\| *\`$1\` *\|" "$INDEX" \
    | awk -F'|' '{print $4}' | tr -d ' `'
}

# ── 3. Which gates guard a phase, from the gate registry ─────────────────────
REGISTRY="$FRAMEWORK_ROOT/.claude/gates/registry.json"
phase_gates() {
  [ -f "$REGISTRY" ] || { echo "-"; return; }
  local p="$1" ids
  ids=$(grep -oE '"id": *"[A-Z]+-[0-9.]+"[^}]*"phases": *\[[^]]*\]' "$REGISTRY" \
    | grep -E "\"phases\": *\[[^]]*\"$p\"" \
    | grep -oE '"id": *"[A-Z]+-[0-9.]+"' | grep -oE '[A-Z]+-[0-9.]+' \
    | paste -sd' ' -)
  echo "${ids:--}"
}

# ── 4. Default context slice for a task, by what the task is about ───────────
task_context() {
  local n="$1"
  case "$n" in
    *domain*|*data-model*|*persistence*|*repository*) echo "context/domain-model.md" ;;
    *design-system*|*animation*|*motion*|*emotion*|*theme*|*component*|*dark-mode*|*ui-consistency*) echo "context/design-system.md" ;;
    *direction*|*vocabulary*|*visual*|*alternatives*|*prototype*|*polish-pass*) echo "context/design-direction.md" ;;
    *accessibility*|*security*|*performance*|*memory*|*battery*|*thermal*|*hardening*|*coverage*|*quality-gate*) echo "context/nfr-security.md" ;;
    *writing*|*copy*|*string*) echo "context/ux-behavior.md" ;;
    *navigation*|*deep-link*|*gesture*|*interaction*|*choreograph*) echo "context/interaction.md" ;;
    *) echo "-" ;;
  esac
}

# ── 5. Emit ──────────────────────────────────────────────────────────────────
TOTAL_PHASES=$(echo "$PHASE_ORDER" | wc -l | tr -d ' ')
FIRST_PHASE=$(echo "$PHASE_ORDER" | head -1)

emit() {
cat <<EOF
# PROGRESS — ${APP_NAME} Build Progress
> Engine: iOS Claude Code Framework v26.7 | Auto-maintained by /go
> Generated: ${TS} | Last Updated: ${TS}
> ⚠️ GENERATED by scripts/gen-progress.sh from docs/BUILD_WORKFLOW.md's slice
> index. /go SECTION 2.1 schedules from this file — a phase or task with no row
> here does not run. Do not hand-edit the SHAPE of these tables; edit the phase
> slice and regenerate. Statuses and the Files/Updated columns are meant to be
> written back by /go.

## 🎯 OVERALL STATUS
CURRENT_PHASE: ${FIRST_PHASE}
COMPLETION: 0%
TOTAL_PHASES: ${TOTAL_PHASES}
PHASE_ORDER: $(echo "$PHASE_ORDER" | tr '\n' ' ' | sed -e 's/ *$//' -e 's/ / → /g')

## PHASE STATUS TABLE
| Phase | Name | Slice | Gates | Status | Updated | Notes |
|-------|------|-------|-------|--------|---------|-------|
EOF

for p in $PHASE_ORDER; do
  printf '| %s | %s | %s | %s | ⏳ PENDING | - | - |\n' \
    "$p" "$(phase_name "$p")" "$(phase_slice "$p")" "$(phase_gates "$p")"
done

for p in $PHASE_ORDER; do
  slice="$SLICE_DIR/PHASE_$p.md"
  echo
  echo "---"
  echo
  echo "## PHASE $p TASKS — $(phase_name "$p")"

  if [ "$p" = "4" ]; then
    cat <<'EOF'
> Feature-driven. /init-prd STEP 4 replaces the placeholder row below with one
> row per PRD feature, Context pointing at that feature's own slice.

| Feature ID | Name | Priority | Milestone | Status | Files | Context | Updated |
|------------|------|----------|-----------|--------|-------|---------|---------|
| F-001      | [Not filled — run /init-prd] | P0 | M1 | ⏳ PENDING | - | context/features/f-001-slug.md | - |

### PHASE 4 MILESTONES
| Milestone | Name | Features | Status | Updated |
|-----------|------|----------|--------|---------|
| M1        | TBD  | F-001    | ⏳ PENDING | - |
EOF
    continue
  fi

  if [ ! -f "$slice" ]; then
    echo "| Task ID | Name | Status | Context | Files | Updated |"
    echo "|---------|------|--------|---------|-------|---------|"
    echo "| $p.1 | [slice docs/workflow/PHASE_$p.md not found] | ⏳ PENDING | - | - | - |"
    continue
  fi

  tasks=$(grep -E '^### TASK_[0-9]' "$slice" || true)
  if [ -z "$tasks" ]; then
    # A phase with no TASK_ headings is a single-step phase (9 = /release,
    # 10 = on-demand post-launch). Emit one row so it is still schedulable.
    echo "| Task ID | Name | Status | Context | Files | Updated |"
    echo "|---------|------|--------|---------|-------|---------|"
    status="⏳ PENDING"; [ "$p" = "10" ] && status="⏳ ON_DEMAND"
    echo "| $p.1 | $(phase_name "$p" | tr 'A-Z ' 'a-z-') | $status | - | - | - |"
    continue
  fi

  echo "| Task ID | Name | Status | Context | Files | Updated |"
  echo "|---------|------|--------|---------|-------|---------|"
  while IFS= read -r line; do
    id=$(echo "$line"   | sed -E 's/^### TASK_([0-9][0-9.]*):.*/\1/')
    raw=$(echo "$line"  | sed -E 's/^### TASK_[0-9][0-9.]*: *//')
    name=$(echo "$raw"  | sed -E -e 's/ *\(.*//' -e 's/ *—.*//' -e 's/ *$//')
    status="⏳ PENDING"
    case "$raw" in *MANUAL_GATE*|*MANUAL*) status="⏳ MANUAL_GATE" ;; esac
    printf '| %s | %s | %s | %s | - | - |\n' \
      "$id" "$name" "$status" "$(task_context "$name")"
  done <<< "$tasks"
done

cat <<'EOF'

---

## FILES CREATED LOG
| Timestamp | Phase | File | Commit |
|-----------|-------|------|--------|
EOF
}

if [ "$TO_STDOUT" = "1" ]; then
  emit
  exit 0
fi

if [ -f "$OUT" ] && [ "$FORCE" != "1" ]; then
  echo "gen-progress.sh: $OUT already exists — refusing to overwrite (use --force)" >&2
  exit 1
fi

emit > "$OUT" || { echo "gen-progress.sh: failed to write $OUT" >&2; exit 1; }

echo "✅ gen-progress.sh: wrote $OUT"
echo "   phases: $(echo "$PHASE_ORDER" | paste -sd',' -)"
echo "   tasks:  $(grep -cE '^\| [0-9]+(\.[0-9]+)* \|' "$OUT" | tr -d ' ')"
