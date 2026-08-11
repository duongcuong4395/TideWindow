#!/bin/bash
# migrate-agent-memory.sh — v26.0
#
# Resolves a namespace collision v25.2 identified and left in place.
#
# The framework hand-maintains FLAT files in .claude/agent-memory/
# (session-log.md, known-issues.md, agent-handoffs.md, architecture-snapshot.md,
# skill-usage.log). Claude Code's native `memory:` field writes PER-AGENT
# SUBDIRECTORIES in the same folder: .claude/agent-memory/<agent-name>/.
#
# Both are correct on their own. Together, the framework's scripts parse the
# directory flat and would eventually read an agent's private notes as project
# state — a latent corruption path, not a style issue.
#
# v26 adopts the native field and gives the framework's own files a namespace.
# Idempotent; safe to re-run.

set -uo pipefail
MEM=".claude/agent-memory"; SHARED="$MEM/_shared"
GRN='\033[0;32m'; YLW='\033[0;33m'; DIM='\033[2m'; NC='\033[0m'
[ -d "$MEM" ] || { echo "no $MEM — nothing to migrate"; exit 0; }

FLAT="session-log.md known-issues.md agent-handoffs.md architecture-snapshot.md team-preferences.md skill-usage.log decisions.md"
mkdir -p "$SHARED"; moved=0

for f in $FLAT; do
  if [ -f "$MEM/$f" ]; then
    if [ -e "$SHARED/$f" ]; then
      printf "${YLW}!${NC} %s exists in _shared — merging with a marker\n" "$f"
      { echo ""; echo "<!-- merged by migrate-agent-memory.sh $(date -u '+%FT%TZ') -->"; cat "$MEM/$f"; } >> "$SHARED/$f"
      rm "$MEM/$f"
    else
      mv "$MEM/$f" "$SHARED/$f"
    fi
    moved=$((moved+1))
  fi
  # Compatibility symlink so any un-updated script keeps working.
  [ -e "$MEM/$f" ] || ln -sf "_shared/$f" "$MEM/$f" 2>/dev/null || true
done

cat > "$MEM/README.md" <<'EOF'
# .claude/agent-memory/ — layout as of v26.0

    _shared/          framework-maintained project state (session log, known
                      issues, handoffs, architecture snapshot, skill usage)
    <agent-name>/     written by Claude Code for agents declaring `memory: project`
    <name>.md         compatibility symlinks into _shared/ — safe to delete once
                      every script references _shared/ directly

Before v26 the framework's flat files and the runtime's per-agent directories
shared this folder with no separation. Nothing had broken yet; it was going to.
EOF

printf "${GRN}✓${NC} migrated %s file(s) into %s, symlinks left for compatibility\n" "$moved" "$SHARED"
printf "${DIM}  Re-run any time; idempotent.${NC}\n"
