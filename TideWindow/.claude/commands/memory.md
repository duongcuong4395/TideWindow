# /memory — Agent Memory Manager

## Purpose
View, update, and sync persistent knowledge in `.claude/agent-memory/`.
This is how Claude remembers your project across sessions.

## ⛔ Stop Conditions
- `/memory --update` and `/memory --architecture` overwrite existing memory files — if a file has uncommitted manual edits, show a diff and ask before overwriting instead of silently replacing.
- `/memory --clear-logs` deletes data — list what will be deleted before deleting.

## Usage
```
/memory                    # Show all memory files summary
/memory --update           # Update all memory files from current project state
/memory --issues           # Show / update known-issues.md only
/memory --decisions        # Show / update project-decisions.md only
/memory --architecture     # Refresh architecture-snapshot.md from codebase
/memory --clear-logs       # Delete old session logs (keeps last 10)
```

## What it does

### /memory (view)
Prints a summary of all 5 agent-memory files:
- Current phase from architecture-snapshot
- Count of open known issues
- Last 3 architectural decisions
- Team preferences summary
- API contracts count

### /memory --update
Invokes @memory-manager agent to:
1. Scan codebase for new ViewModels, Services, Repositories
2. Update architecture-snapshot.md
3. Run git log to find recent decisions → add to project-decisions.md
4. Check test coverage → update architecture-snapshot.md

### /memory --architecture
Deep scan of entire codebase:
- Maps all modules and their public interfaces
- Updates ViewState patterns in use
- Counts files per feature
- Updates architecture-snapshot.md fully

## When to run
- After every phase completes: `/memory --update`
- When starting a new session: `/memory` (quick check)
- Before onboarding a new agent: `/memory --architecture`
- After fixing a bug: `/memory --issues`
