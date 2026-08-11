# Quality Gates — pointer, not a catalog (v26.1)

**Every gate is defined in `.claude/gates/registry.json`. Nothing is defined here.**

```bash
bash scripts/gate-run.sh --list            # all 23 gates
bash scripts/gate-run.sh FW-11             # run one
bash scripts/gate-run.sh --phase 4         # run a phase's set
bash scripts/gate-run.sh --unreachable     # gates no workflow slice cites
bash scripts/conformance.sh                # proves each one can actually fail
```

Outcomes are three, never two — `0` PASS · `1` FAIL · `78` INCONCLUSIVE.
INCONCLUSIVE never collapses to PASS; see `scripts/lib/gate-preflight.sh`.

## Namespaces — two systems, colliding numbers

| Namespace | Defined in | Meaning |
|---|---|---|
| `FW-n` / `FW-GATE-n` | `.claude/gates/registry.json` | build-time checks Claude runs |
| `UX-n` | `.claude/gates/registry.json` | the UX/HIG subset; prose in `ux-hig-enforcement.md` |
| `PRD-G-nn` | the PRD's own Quality Gates table | product gates a **human** signs off |

`FW-14` (Interaction Choreography) is not `PRD-G-14` (Premium Aesthetic
Direction Locked). PRD-G-14 is satisfied by **FW-15** + `.claude/context/design-direction.md`.

## Before reporting any grep-based gate

Set `APP_DIR` and confirm it contains Swift files. `scripts/ci-checks.sh` does
this for you and refuses to run on an empty tree — zero matches from an
unscanned directory is not compliance, it is the v24.x bug that made GATE 4, 11
and 12 report PASS on every project this framework ever built.

## Pre-commit

`.claude/hooks/pre-commit.sh`, wired via `settings.json` PreToolUse. It had never
fired before v26.1 — see F-21 in `CHANGELOG-v26.1.md`.

---

> **v26.1 (F-09).** This file used to carry full GATE 1–18 bodies with shell
> commands: 17,878 bytes, no `paths:` frontmatter, therefore loaded into every
> session at roughly 4,470 tokens. v26.0 had already demoted it to commentary
> **by banner only**, and it had already drifted — 18 gate bodies and **zero**
> mention of FW-19, which shipped in the same release. Two catalogs, one
> maintained. The full former text is preserved, unmaintained, at
> `docs/archive/quality-gates-catalog-v26.0.md`.
