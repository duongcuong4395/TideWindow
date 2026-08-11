# Shared Task Board — Multi-Agent Coordination
# Written by orchestrator (/go), read by all worktree agents

## Status legend
## PENDING — available to pick up
## IN_PROGRESS:[agent] — claimed by agent, do not touch
## DONE:[agent] — complete, ready to merge
## BLOCKED:[reason] — waiting on dependency

---
## (populated by /go when --parallel flag is used)
## Example:
##
## ## Task: Authentication Feature
## Status: PENDING
## Priority: P0
## Branch: feature/auth
## Dependencies: none
##
## ## Task: Feed Feature  
## Status: PENDING
## Priority: P1
## Branch: feature/feed
## Dependencies: Authentication Feature
