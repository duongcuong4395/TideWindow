# .claude/skills-optional/ — installed on demand, not resident (v26.2, P1-5)

Claude Code auto-discovers `.claude/skills/` and loads **every** skill's `name` +
`description` frontmatter into every session, whether or not the skill is ever
used. That is the price of auto-discovery, and it is worth paying for skills the
`/go` path actually reaches.

The 25 skills in this directory are not on that path. Each was verified to have
**zero citations** across `docs/workflow/`, `.claude/commands/`, `.claude/agents/`
and `.claude/rules/` before being moved here:

```bash
# the check that put them here — re-run it any time
for s in $(find .claude/skills-optional -name SKILL.md); do
  n=$(basename "$(dirname "$s")")
  grep -rl "$n" docs/workflow .claude/commands .claude/agents .claude/rules || echo "uncited: $n"
done
```

Measured saving: resident SKILL.md frontmatter dropped from **33,008 to 26,106
bytes** — about **1,725 tokens off every session**, with no enforced behaviour
lost, because nothing enforced enforced anything through these.

## What is here, and why it left the resident set

| Group | Skills | Why |
|---|---|---|
| Not iOS | `advanced/visionos-spatial`, `advanced/macos-menubar-tuist`, `advanced/macos-spm-packaging` | visionOS and macOS, in an iOS-only pipeline. Zero citations anywhere. |
| App Store Connect, beyond the release path | 16 × `release/asc-*` | `.claude/commands/release.md` names exactly six ASC skills — `asc-metadata-sync`, `asc-release-flow`, `asc-shots-pipeline`, `asc-testflight`, `asc-whats-new-writer`, `asc-xcode-build`. Those six stay resident. The other sixteen are genuinely useful at ship time and useless before it. |
| Swarm / batch tooling | `quality/bug-hunt-swarm`, `quality/review-swarm`, `quality/orchestrate-batch-refactor`, `quality/project-skill-audit` | Uncited; overlap `@ios-orchestrator`, which the pipeline does dispatch. |
| Non-SwiftUI a11y auditors | `quality/appkit-accessibility-auditor`, `quality/uikit-accessibility-auditor` | This pipeline is SwiftUI-first. `quality/swiftui-accessibility-auditor` stays resident. |

## Enable one

```bash
bash scripts/skills-optional.sh --enable asc-notarization
```

That moves the skill back into `.claude/skills/<category>/` and updates
`.claude/settings.json`'s `skills.registered` list so `scripts/version-check.sh`
stays consistent. Restart the session for Claude Code to re-scan.

## Enable them all again

```bash
bash scripts/skills-optional.sh --enable-all
```

## List what is available

```bash
bash scripts/skills-optional.sh --list
```

## Disabling a resident skill

```bash
bash scripts/skills-optional.sh --disable <skill-name>
```

Refuses to move a skill that is cited by a workflow slice, command, agent or
rule — moving one of those out silently breaks the thing that cites it, which
is the failure mode this whole directory exists to avoid repeating.
