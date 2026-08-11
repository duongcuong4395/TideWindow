# Skill Overlap Note — Concurrency / Testing / SwiftData trios

> Added by expert audit, 2026-07-05. Additive documentation only — no skill content
> was deleted, so nothing you already rely on breaks. Read this before touching
> `swift-concurrency*`, `swift-testing*`, or `swiftdata-*`.

## The problem

Three pairs of skills in `.claude/skills/core/` have overlapping trigger
descriptions, so Claude Code can legitimately load any one of them for the same
request (e.g. "fix this Sendable warning" could fire any of the three concurrency
skills). That's not fatal, but it means the guidance a task gets is non-deterministic
and depends on wording, not intent.

| Group | Members | Sizes |
|---|---|---|
| Concurrency | `swift-concurrency` (171L), `swift-concurrency-expert` (105L), `swift-concurrency-pro` (124L) |
| Testing | `swift-testing` (295L), `swift-testing-expert` (79L), `swift-testing-pro` (97L) |
| Persistence | `swiftdata-expert` (203L), `swiftdata-pro` (102L) |

These almost certainly came from merging multiple team/version submissions
(same pattern documented in `ANALYSIS.md` for other files) without deduplicating
the skill layer itself.

## Recommended usage until consolidated

Until you do a full content diff and merge (recommended, but requires reading all
files to avoid losing anything unique to each), treat them as tiers by depth:

- **`*-expert`** — most current/opinionated, Swift 6.2-era guidance, best default pick.
- **base name** (`swift-concurrency`, `swift-testing`) — broadest trigger surface,
  most exhaustive reference material.
- **`*-pro`** — leanest, review-oriented, good for quick audits rather than
  greenfield writing.

## Proper fix (not done here, needs your review)

1. Diff each trio pairwise for content that's genuinely unique (not just
  differently worded).
2. Merge into a single `SKILL.md` per topic with the broadest, most precise
  `description:` frontmatter (this is what actually controls triggering).
3. Delete the redundant two, update `settings.json` `skills.registered` and
  `skills/INDEX.md` accordingly, and recheck skill count in
  `CLAUDE.md`/`README.md`/`CHANGELOG.md` (currently "78 skills" — would become 75).
4. Same exercise applies to `.claude/skills/quality/*-accessibility*` (three
  separate auditors: swiftui/uikit/appkit) — those are NOT redundant, they're
  platform-specific, so leave those alone.
