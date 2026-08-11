# worktrees/ — Git-level Isolation for Parallel Agents

> Each Claude agent gets its own branch + filesystem snapshot.
> Enables TRUE parallel development without conflicts.

## What is a worktree?
A git worktree is a separate working directory linked to the same repository.
Each agent can work on different tasks simultaneously without interfering.

## How to use

### Start a parallel agent task
```bash
# Claude Code command:
claude --worktree feature/auth-redesign

# Or manually:
git worktree add worktrees/feature-auth ../my-app-feature-auth
cd worktrees/feature-auth
claude
```

### List active worktrees
```bash
git worktree list
```

### Remove completed worktree
```bash
git worktree remove worktrees/feature-auth
git branch -d feature/feature-auth
```

## Recommended workflow for iOS teams

```
Main branch (production)
├── worktrees/feat-onboarding/     ← Agent 1: Building onboarding
├── worktrees/feat-payments/       ← Agent 2: Building payments
├── worktrees/fix-crash-login/     ← Agent 3: Fixing P0 crash
└── worktrees/docs-generation/     ← Agent 4: Generating docs
```

## Agent Teams (Experimental)
Multiple Claude sessions collaborate as peers:
- Shared task list via agent-memory/agent-handoffs.md
- Direct messaging via .claude/agent-teams/
- Worktree isolation: each session gets 1M-token context
- Coordination: one "orchestrator" Claude + N "worker" Claude sessions

## iOS-specific worktree tips
- Each worktree has its own DerivedData → no Xcode conflicts
- CLAUDE.local.md is shared (gitignored but path-resolved per worktree)
- SwiftLint/SwiftFormat configs are shared
- Never run xcodebuild in multiple worktrees simultaneously on same Mac
