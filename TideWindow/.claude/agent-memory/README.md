# agent-memory/ — Persistent Knowledge Across Sessions

> Claude reads these files at session start to restore project context
> without re-reading all source files every time.

## How it works
- Each file is a structured knowledge snapshot Claude maintains
- Updated automatically via SessionEnd hook
- Read automatically via SessionStart hook
- Git-committed → shared across team

## Files
| File | Updated by | Purpose |
|---|---|---|
| `project-decisions.md` | Claude (SessionEnd) | Architecture & tech decisions log |
| `known-issues.md` | Claude (PostToolUse) | Bugs found, not yet fixed |
| `patterns-learned.md` | Claude (SessionEnd) | Project-specific patterns discovered |
| `agent-handoffs.md` | Agents (SubagentStop) | What each agent found/did |
| `session-log.md` | Claude (SessionStart/End) | Session history summary |

## Usage
Claude reads these automatically. You can also ask:
"Check agent-memory for known issues before starting"
"Update agent-memory with today's decisions"
