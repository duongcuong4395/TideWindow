# Credits & Lineage

This file exists because an independent review (2026-07-05) traced part of
this framework's skill catalog to public sources that earlier versions of
`CHANGELOG.md`/`ANALYSIS.md` did not disclose. Added transparently in
v24.8-OPTIMAL rather than silently — see the CHANGELOG entry for that version.

## Naming lineage — core Swift/SwiftUI skills

The following skills in `.claude/skills/core/` and `.claude/skills/advanced/`
share naming conventions and scope with two public collections:

- **[Dimillian/Skills](https://github.com/Dimillian/Skills)** — Thomas
  Ricouard (author of the open-source SwiftUI app IceCubesApp).
- **[steipete/agent-scripts](https://github.com/steipete/agent-scripts)** —
  Peter Steinberger.

Affected skill names: `swift-concurrency` / `swift-concurrency-expert`,
`swiftui-liquid-glass`, `swiftui-ui-patterns`, `swiftui-view-refactor`,
`swiftui-performance-audit`, `ios-debugger-agent`.

This framework's own `ANALYSIS.md` (v21.0 entry) documents that its skill
base originated from merging three independently-developed team branches
("Team1", "Team2", "Team3" → v19-FINAL → v20-COMPLETE). The most likely
explanation is that one or more of those branches incorporated an earlier
fork or adaptation of Dimillian/Skills and/or steipete/agent-scripts (a
pattern also visible in the public
[patrickserrano/skills](https://github.com/patrickserrano/skills) repo, which
explicitly credits both as its source and has near-identical skill names to
the ones above). No prior CHANGELOG entry in this repo disclosed this lineage.

This is a naming/scope lineage observation, not a claim that any specific
file in this repo is a verbatim copy — the current SKILL.md content here was
written/edited independently across this framework's own version history.
If you can trace a more specific origin (a particular commit, fork, or
version), please correct this file.

## Comparative-audit sources (design inspiration, not copied content)

Several v24.5–v24.7 additions were built to close specific gaps identified by
comparing this framework's coverage against other public Claude Code
skill/plugin collections for Apple platforms. In each case the *gap* was
borrowed, not the *content* — the SKILL.md files and scripts here are
original:

- **[CharlesWiltgen/Axiom](https://github.com/CharlesWiltgen/Axiom)** —
  ~254 skills / 40 agents, with real Go/TypeScript executable tooling
  (`xclog`, `xcsym`, `xcui`, `xcprof`) for log capture, crash symbolication,
  simulator UI automation, and performance profiling. Inspired
  `quality/build-diagnostics`, `quality/memory-concurrency-audit`, and the
  v24.7 scripts `scripts/sim-log-capture.sh` / `scripts/crash-symbolicate.sh`
  (bash-only, much simpler equivalents — not a port).
- **[rshankras/claude-code-apple-skills](https://github.com/rshankras/claude-code-apple-skills)**
  — 147 skills / 23 categories, including a 62-skill `generators/` category
  producing copy-pasteable production code. Inspired this framework's own
  `generators/` category (`paywall-generator`, `auth-flow`,
  `analytics-setup` in v24.5; `networking-layer`, `deep-linking` in v24.7).

## Why this file exists at all
Because the alternative — quietly benefiting from prior art without saying
so — is worse than admitting the lineage is unclear. If you maintain any of
the projects named above and believe this framework used more of your work
than the naming-lineage observation above suggests, please open an issue;
this file will be corrected.
