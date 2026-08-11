# Multi-Agent System — iOS Claude Code Framework v26.7

## Specialist Agents Available

| Agent | Purpose | Invoke when |
|---|---|---|
| `@accessibility-auditor` | VoiceOver, Dynamic Type, WCAG audit | Phase 6 polish |
| `@ui-reviewer` | SwiftUI best practices, HIG compliance | Any UI phase |
| `@perf-auditor` | Instruments, memory leaks, hangs | Phase 7 quality |
| `@security-reviewer` | OWASP Mobile Top 10 | Phase 7 + pre-release |
| `@docs-generator` | LITE/STANDARD/ENTERPRISE doc suite | Phase 11 |
| `@ios-orchestrator` | Multi-agent parallelism coordinator | Large features, parallel workstreams |
| `@memory-manager` | Maintain `.claude/agent-memory/` files | Phase completion, knowledge update |

## /memory command

| Command | Purpose |
|---|---|
| `/memory` | Show all agent-memory summary |
| `/memory --update` | Update all memory files from codebase |
| `/memory --issues` | Show/update known-issues.md |
| `/memory --decisions` | Show/update project-decisions.md |
| `/memory --architecture` | Refresh architecture-snapshot.md |

## Parallel Development with Worktrees

```bash
# Orchestrator creates worktrees for parallel work:
bash scripts/new-worktree.sh <task-name>
# Agents work in isolation in worktrees/<task>/
# Merges coordinated via .claude/worktrees/SHARED_TASKS.md
```

## Agent Memory — Canonical Paths

| File | Location | Who writes |
|---|---|---|
| `team-preferences.md` | `.claude/agent-memory/` | Memory Manager agent |
| `api-contracts.md` | `.claude/agent-memory/` | Architecture agent |
| `architecture-snapshot.md` | `.claude/agent-memory/` | Memory Manager on phase completion |
| `known-issues.md` | `.claude/agent-memory/` | Any agent on error |
| `project-decisions.md` | `.claude/agent-memory/` | Any agent on arch decision |
| `session-logs/` | `.claude/agent-memory/` | SessionEnd hook (auto-commit) |
| `agent-handoffs.md` | `.claude/agent-memory/` | SubagentStop hook |
| `patterns-learned.md` | `.claude/agent-memory/` | Memory Manager |

## Commands-as-Skills Available

All slash commands are now skills in `.claude/skills/commands/` and can be:
- Invoked manually: `/init-prd`, `/go`, `/docs`, `/review`, `/test`, `/debug`, `/release`, `/ci`, `/memory`
- Auto-invoked: Claude Code triggers them when task context matches the skill description

For full commands documentation see `.claude/docs/skills-index.md` → COMMANDS section.
