#!/bin/bash
# =============================================================================
# bootstrap.sh
# Creates minimal PROGRESS.md + CHECKPOINT.md IMMEDIATELY.
# Use when /init-prd fails to create these files.
#
# USAGE:
#   bash scripts/bootstrap.sh
#
# After running: open Claude Code → type /init-prd to populate from PRD.
# Or if you want to skip the PRD step: type /go to start Phase 3 directly.
# =============================================================================

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
TS=$(date '+%Y-%m-%d %H:%M:%S')

cd "$PROJECT_ROOT"

echo "=================================================="
echo "  iOS Claude Framework v25.1 — Bootstrap Script"
echo "  $(date)"
echo "=================================================="
echo ""

# ── Check git ────────────────────────────────────────────────────────────────
if ! git rev-parse --git-dir > /dev/null 2>&1; then
  echo "⚠️  No git repo found. Initializing..."
  git init
  git add . 2>/dev/null || true
  git commit -m "Initial commit" --no-verify -q 2>/dev/null || true
  echo "✅ Git initialized"
fi

# ── Get app name from PROJECT_CONTEXT.md if available ──────────────────────
APP_NAME="AppName"
if [ -f "$PROJECT_ROOT/PROJECT_CONTEXT.md" ]; then
  EXTRACTED=$(grep -m1 "^\*\*App Name\*\*:" "$PROJECT_ROOT/PROJECT_CONTEXT.md" \
    | sed 's/\*\*App Name\*\*: //' | tr -d '[:space:]' 2>/dev/null || echo "")
  [ -n "$EXTRACTED" ] && APP_NAME="$EXTRACTED"
fi

# ── Create PROGRESS.md ─────────────────────────────────────────────────────
if [ -f "$PROJECT_ROOT/PROGRESS.md" ]; then
  echo "ℹ️  PROGRESS.md already exists ($(wc -l < "$PROJECT_ROOT/PROGRESS.md") lines) — keeping as-is"
else
  echo "📝 Creating PROGRESS.md..."
  cat > "$PROJECT_ROOT/PROGRESS.md" << EOF
# PROGRESS — ${APP_NAME} Build Progress
> Engine: iOS Claude Framework v24.8-OPTIMAL | Auto-maintained by /go
> Generated: ${TS} | Last Updated: ${TS}
> NOTE: Created by bootstrap.sh — run /init-prd to populate fully from PRD

## 🎯 OVERALL STATUS
CURRENT_PHASE: 3
COMPLETION: 0%
TOTAL_PHASES: 10

## PHASE STATUS TABLE
| Phase | Name                    | Status        | Updated         | Notes |
|-------|-------------------------|---------------|-----------------|-------|
| 0     | Environment Setup       | ✅ DONE       | manual          | Done by user |
| 1     | Xcode Init              | ✅ DONE       | manual          | Done by user |
| 2     | PRD Bootstrap           | ✅ DONE       | ${TS} | bootstrap.sh |
| 3     | Architecture Setup      | ⏳ PENDING    | -               | Next |
| 4     | Feature Implementation  | ⏳ PENDING    | -               | After Ph3 |
| 5     | Testing & Quality       | ⏳ PENDING    | -               | Parallel 4 |
| 6     | UI Polish               | ⏳ PENDING    | -               | After P0 done |
| 7     | Performance & Debug     | ⏳ PENDING    | -               | Pre-release |
| 8     | Release Prep            | ⏳ PENDING    | -               | Before 9 |
| 9     | App Store Submission    | ⏳ PENDING    | -               | Final |
| 10    | Post-Launch             | ⏳ ON_DEMAND  | -               | Ongoing |

---

## PHASE 3 TASKS
| Task ID | Name                    | Status     | File(s)                         | Updated |
|---------|-------------------------|------------|--------------------------------|---------|
| 3.1     | design-architecture     | ⏳ PENDING | CHECKPOINT.md (plan)           | -       |
| 3.2     | create-folder-structure | ⏳ PENDING | App/, Core/, Features/         | -       |
| 3.3     | create-app-entry        | ⏳ PENDING | App/${APP_NAME}App.swift        | -       |
| 3.4     | create-design-system    | ⏳ PENDING | UI/Theme/AppColors.swift       | -       |
| 3.5     | create-data-models      | ⏳ PENDING | Core/Persistence/              | -       |
| 3.6     | build-verify-phase3     | ⏳ PENDING | -                              | -       |

---

## PHASE 4 FEATURES
| Feature ID | Name                          | Priority | Milestone | Status     | Files | Updated |
|------------|-------------------------------|----------|-----------|------------|-------|---------|
| F-001      | [Not filled — run /init-prd]  | P0       | M1        | ⏳ PENDING | -     | -       |

## PHASE 4 MILESTONES
| Milestone | Name | Features | Status     | Updated |
|-----------|------|----------|------------|---------|
| M1        | TBD  | F-001    | ⏳ PENDING | -       |

---

## PHASE 5 TASKS
| Task ID | Name              | Status     | Target    | Updated |
|---------|-------------------|------------|-----------|---------|
| 5.1     | coverage-check    | ⏳ PENDING | ≥80%      | -       |
| 5.2     | increase-coverage | ⏳ PENDING | if needed | -       |

---

## PHASE 6 TASKS
| Task ID | Name          | Status     | Updated |
|---------|---------------|------------|---------|
| 6.1     | animations    | ⏳ PENDING | -       |
| 6.2     | accessibility | ⏳ PENDING | -       |
| 6.3     | localization  | ⏳ PENDING | -       |

---

## PHASE 7 TASKS
| Task ID | Name              | Status     | Updated |
|---------|-------------------|------------|---------|
| 7.1     | swiftlint-clean   | ⏳ PENDING | -       |
| 7.2     | performance-audit | ⏳ PENDING | -       |

---

## PHASE 8 TASKS
| Task ID | Name                      | Status     | Updated |
|---------|---------------------------|------------|---------|
| 8.1     | acceptance-criteria-check | ⏳ PENDING | -       |
| 8.2     | version-bump              | ⏳ PENDING | -       |
| 8.3     | app-metadata              | ⏳ PENDING | -       |
| 8.4     | app-icon-check            | ⏳ PENDING | MANUAL  |

---

## PHASE 9 TASKS
| Task ID | Name          | Status     | Updated |
|---------|---------------|------------|---------|
| 9.1     | release-build | ⏳ PENDING | -       |
| 9.2     | archive       | ⏳ PENDING | -       |
| 9.3     | submit-review | ⏳ PENDING | MANUAL  |

---

## FILES CREATED LOG
| Timestamp | Phase | File | Commit |
|-----------|-------|------|--------|
EOF
  echo "✅ PROGRESS.md created ($(wc -l < "$PROJECT_ROOT/PROGRESS.md") lines)"
fi

# ── Create CHECKPOINT.md ──────────────────────────────────────────────────────
if [ -f "$PROJECT_ROOT/CHECKPOINT.md" ]; then
  echo "ℹ️  CHECKPOINT.md already exists ($(wc -l < "$PROJECT_ROOT/CHECKPOINT.md") lines) — keeping as-is"
else
  echo "📝 Creating CHECKPOINT.md..."
  cat > "$PROJECT_ROOT/CHECKPOINT.md" << EOF
# CHECKPOINT — Session State
> LAST_UPDATED: ${TS}

## CURRENT_POSITION
PHASE: 3
TASK_ID: 3.1
TASK_NAME: design-architecture
STATUS: PENDING

## INTERRUPTED_FILE
none

## COMPLETED_THIS_SESSION
- ${TS} | PROGRESS.md | bootstrap.sh
- ${TS} | CHECKPOINT.md | bootstrap.sh

## NEXT_ACTION
Run /go to start Phase 3.
Or run /init-prd first to populate features from PRD into PROGRESS.md.

## RESUME_COMMAND
/go
EOF
  echo "✅ CHECKPOINT.md created"
fi

# ── Create PROJECT_CONTEXT.md placeholder if missing ──────────────────────
if [ ! -f "$PROJECT_ROOT/PROJECT_CONTEXT.md" ]; then
  echo "📝 Creating PROJECT_CONTEXT.md placeholder..."
  cat > "$PROJECT_ROOT/PROJECT_CONTEXT.md" << EOF
# ${APP_NAME} — Project Context
> Generated by bootstrap.sh | Updated: ${TS}
> ⚠️  PLACEHOLDER — Run /init-prd to populate fully from PRD

## App Overview
**App Name**: ${APP_NAME}
**Description**: [Fill from PRD]
**Platform**: iOS 17+
**Bundle ID**: [Fill from PRD]
**Audience**: [Fill from PRD]

## Tech Stack
- UI Framework: SwiftUI
- Game Engine: none
- Backend: none
- Auth: none
- IAP: none

## DOMAIN RULES ← Claude Code reads this before writing any logic
[NOT FILLED — Run /init-prd to populate from PRD]

## Data Models
[NOT FILLED — Run /init-prd to populate from PRD]

## Screens & Navigation
[NOT FILLED — Run /init-prd to populate from PRD]

## Features
### P0 (Must-have MVP)
[NOT FILLED — Run /init-prd to populate from PRD]

## Non-Functional Requirements
- Performance: 60fps
- Offline: TBD
- Accessibility: TBD
- Localization: TBD
EOF
  echo "✅ PROJECT_CONTEXT.md placeholder created"
fi

# ── Git commit ────────────────────────────────────────────────────────────────
echo ""
echo "📦 Committing files..."
git add PROGRESS.md CHECKPOINT.md PROJECT_CONTEXT.md 2>/dev/null || true
git commit -m "[bootstrap] Created PROGRESS + CHECKPOINT + PROJECT_CONTEXT at ${TS}" \
  --no-verify -q 2>/dev/null && echo "✅ Git commit OK" || echo "ℹ️  Git commit skipped (nothing new)"

# ── Summary ──────────────────────────────────────────────────────────────────
echo ""
echo "=================================================="
echo "  ✅ Bootstrap complete!"
echo "=================================================="
echo ""
echo "Files created:"
for f in PROGRESS.md CHECKPOINT.md PROJECT_CONTEXT.md; do
  if [ -f "$PROJECT_ROOT/$f" ]; then
    echo "  ✅ $f ($(wc -l < "$PROJECT_ROOT/$f") lines)"
  else
    echo "  ❌ $f — ERROR: could not create"
  fi
done
echo ""
echo "Next steps:"
echo "  Option A (with PRD):    bash scripts/start.sh → /init-prd → /go"
echo "  Option B (without PRD): bash scripts/start.sh → /go (start Phase 3 directly)"
echo ""
