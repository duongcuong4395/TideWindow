# Agent Teams — Multi-Agent Coordination (Experimental)

> Multiple Claude sessions work as peers — not just delegation, but collaboration.
> Each session has 1M-token context. They share a task list and communicate
> via agent-memory/agent-handoffs.md.

## Architecture

```
Orchestrator Claude (Main session)
├── Plans overall strategy
├── Assigns tasks to worker agents
├── Monitors progress via PROGRESS.md
└── Resolves conflicts

Worker Agent 1 (worktrees/feat-auth/)
├── Isolated context: only sees auth code
├── Reports back via agent-handoffs.md
└── Own git branch: feature/auth

Worker Agent 2 (worktrees/feat-payments/)
├── Isolated context: only sees payment code
├── Reports back via agent-handoffs.md
└── Own git branch: feature/payments

Worker Agent 3 (worktrees/docs/)
├── Isolated context: all completed features
├── Generates documentation in parallel
└── Own git branch: docs/v2.0
```

## Start an agent team

```bash
# Terminal 1 — Orchestrator
claude

# Terminal 2 — Worker agent (parallel)
claude --worktree feature/auth

# Terminal 3 — Worker agent (parallel)
claude --worktree feature/payments
```

## Communication protocol
Workers write to: `agent-memory/agent-handoffs.md`
Orchestrator reads: `agent-memory/agent-handoffs.md`
Shared state: `PROGRESS.md` (git-committed after each task)

## iOS-specific agent team example

| Agent Role | Worktree | Task |
|---|---|---|
| Orchestrator | main | Overall build, conflict resolution |
| Feature Builder | feat-onboarding | Build 3 onboarding screens |
| Security Agent | security-audit | Full OWASP audit in parallel |
| Docs Writer | docs | Generate all 17 doc files |
| Release Prep | release | Build IPA + App Store metadata |

## Current active agents
