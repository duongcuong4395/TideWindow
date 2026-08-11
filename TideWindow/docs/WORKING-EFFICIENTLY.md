# Working efficiently with Claude Code on this framework

Practical notes, written against *this* codebase rather than in general. Where
I make a claim about your framework I cite the file.

---

## 1. Parallelism: what actually helps, and what quietly costs you

The advice you've seen — "use subagents, run multi-agent, parallelise" — is
right about a narrow band of work and wrong about most of what this framework
does. The distinction that matters is **read-only vs. write**, not "can I run
more things at once".

### The rule

> Parallelise **reading**. Serialise **writing**.

Four agents auditing the same codebase is free: no conflicts, no shared state,
four independent reports. Four agents *writing Swift* to one working tree is a
merge conflict generator with extra steps — and worse, they each carry a
partial picture of the architecture, so they diverge in ways that compile
individually and contradict each other in aggregate.

### Where it pays, concretely

**Phase 7 audits.** `security-reviewer`, `perf-auditor`,
`accessibility-auditor` and `ui-reviewer` read the same tree and write nothing.
This is the `review-fanout` preset in `.claude/agent-teams/team-config.json`
(rebuilt in v25.1 — the old presets named seven roles, and **zero of them
matched a file in `.claude/agents/`**, so the entire layer was inert). Real
speedup, zero risk.

**Research fan-out during Phase 2.5.** `/design-direction` STEP 2 fetches
several HIG pages and checks reference apps. Independent lookups, independent
results, merged by you. Good subagent work.

**Doc generation alongside the build.** Phase 11 touches `ProjectDocs/` only.
`docs-and-release` preset.

### Where it costs more than it saves

**Phase 4 feature building.** Three agents writing three features means three
agents inventing three slightly different repository conventions, because each
one loaded `architecture.md` into its own context and made its own micro-calls.
You then spend longer reconciling than you saved. The `feature-fanout` preset
exists but carries four preconditions for a reason:

- Phase 3 architecture **complete and committed** — they must share a settled
  foundation, not invent one in parallel
- Phase 2.5 `design-direction.md` exists — otherwise each agent invents its own
  visual language, which is precisely the failure v25.0 was built to prevent
- Features touch **disjoint directories** — check `.claude/context/features/*.md`
- One `git worktree` each (`scripts/new-worktree.sh`)

Three parallel features is about the ceiling. Beyond that, integration cost
exceeds build cost.

**Anything touching `PROGRESS.md` or `CHECKPOINT.md`.** These are the loop's
program counter. Two writers corrupts it. v25.1 makes this explicit in
`team-config.json`: the orchestrator owns both files exclusively and sub-agents
never write them. **Single-writer for state is the rule that makes everything
else safe.**

### The thing most people get wrong about subagents

A subagent is not a faster version of you — it's a **context firewall**. Its
real value is that a 40k-token audit happens in *its* context and returns 500
tokens of findings to yours. That's why read-only fan-out works so well: you
get the answer without paying the context cost of the investigation.

Which means the question isn't "can this run in parallel?" It's **"will this
generate a lot of intermediate reading I don't need to keep?"** If yes,
subagent it even when you run it alone.

---

## 2. Context economy — where this framework already wins, and where it leaks

Context Slicing (`init-prd.md` STEP 3) is the framework's best idea. Exploding
the PRD once into `.claude/context/*.md` and having `/go` read only the slice
named in `PROGRESS.md`'s Context column means a compaction doesn't force a
re-read of a 1,200-line PRD. `scripts/context-savings-report.sh` measures it
rather than asserting it, which is rarer than it should be.

Three leaks worth closing in practice:

**`CLAUDE.md` is 241 lines and grows every release.** It's in context for every
turn. v24.14 trimmed it for exactly this reason and v25.0/v25.1 pushed it back
up. Every line you add there is paid on every single request for the life of
the project. Rules and skills load on demand; `CLAUDE.md` does not. When it
next needs to grow, move something out instead.

**Skills auto-load by description.** With 83 registered, description quality is
a context-cost decision, not a documentation nicety. A vague description means
the skill loads when it shouldn't.

**`/clear` between phases, not `/compact`.** Phase boundaries are natural
context resets — the state you need is already in `PROGRESS.md` and
`CHECKPOINT.md` by design. Compaction preserves a lossy summary of things you
no longer need; clearing and letting `ensure-session.sh` re-establish state
from disk is cheaper and more accurate. This framework is unusually well set up
for that because its state is genuinely on disk.

---

## 3. The single highest-leverage habit: make the loop verify, not assert

The through-line of both audits is that this framework kept shipping checks
that could not fail. Five of them, across four releases. The cost wasn't the
bugs — it was the *confidence*: you believed force-unwraps, tap targets and
80% coverage were enforced, so you stopped checking.

`scripts/gate-selfaudit.sh` (v25.1) now runs in CI and looks for the shapes
that produce silent passes. Run it before any release. The habit it encodes
generalises well beyond this framework:

> Every automated check needs three outcomes: **pass**, **fail**, and **could
> not evaluate**. If the third one silently becomes the first, the check is
> worse than not having it.

When you add a gate, write the failing case first and watch it fail. A gate
you've never seen fail is a gate you have no evidence works.

---

## 4. Practical loop hygiene

**Let it run long, but bounded.** v26.0 adds `MAX_TASK_ATTEMPTS`,
`MAX_GATE_RETRIES`, `MAX_CONSECUTIVE_TASKS`, `MAX_BUILD_FAILURES` (`go.md`
0.1d). There were none before — an unbounded loop on a metered API. Eight
consecutive tasks before a check-in is a reasonable default; the point isn't to
interrupt progress, it's that a run which has drifted usually drifted early.

**Read the first commit of a long run.** If task 1's output is subtly wrong,
tasks 2–20 inherit it. Five minutes at the start beats an hour of `/rollback`.

**Distinguish crash insurance from restore points.** `session-watchdog.sh`
commits every 5 minutes with `--no-verify` — unvalidated snapshots. `/rollback`
(v25.1) only offers `[gate-pass]` and `[phase-done]` commits as restore points
for exactly this reason. "The last commit" and "the last working state" are
unrelated in this framework.

**If you're using `/rollback` more than once a session, fix a gate.** The
problem isn't recoverability — it's that something let a fault through.

---

## 5. Things I'd stop doing

**Don't add more skills.** 83 is past the point where more helps. The
constraint now is retrieval quality, not coverage. When something goes wrong,
the useful question is "which skill should have fired and didn't?" — usually a
description problem, not a missing skill.

**Don't hand-edit generated artifacts.** With XcodeGen (v26.0), the
`.xcodeproj` is output. Edit `project.yml`. Same for `plugins/`, now generated
from `.claude/skills/` — three of them had already drifted before v25.1 caught
it.

**Don't trust a green run you didn't watch fail once.** This is the whole
lesson of both audits, restated.

---

## 6. If I were prioritising the next month

1. **Run v25.1 on a real macOS host.** Two things are untested here: the
   XcodeGen migration and `ui-visual-capture.sh`'s `xcrun` path. Everything
   else has a reproduction or a fixture.
2. **Verify the MCP package names on npm.** Three were pointing at
   `@anthropic-ai/mcp-server-*`; Anthropic's reference servers publish under
   `@modelcontextprotocol/server-*`. I corrected them without network access to
   confirm.
3. **Build one app end to end with no intervention**, and log every point you
   wanted to step in. That list is your real backlog — better than any audit,
   including mine.
4. **Then consider the container.** `bash-guard.sh` raises the cost of a bad
   command; it is a denylist, not a sandbox. If you ever run this unattended
   overnight, that's the actual boundary you want.
