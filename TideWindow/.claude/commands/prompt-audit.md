# /prompt-audit — Audit framework prompts with prompt-master

## Purpose
Run the `meta/prompt-master` skill's Diagnostic Checklist (35-pattern reference in
`references/patterns.md`) against this framework's own prompt artifacts — slash
commands, sub-agents, and skill files — and report fixable issues.

This is a **quality gate for the framework itself**, the same way `/ci` is a quality
gate for the app being built. Run it after adding/editing any command, agent, or skill,
and before cutting a new framework release.

## ⛔ Scope
Read-only. This command produces a report; it does not edit files. Applying suggested
fixes is always a separate, explicit follow-up.

## Process

### Step 1: Load the skill
Read `.claude/skills/meta/prompt-master/SKILL.md` and, for the diagnostic pass,
`.claude/skills/meta/prompt-master/references/patterns.md`.

### Step 2: Collect targets
```bash
echo "=== Commands ==="; find .claude/commands -name "*.md" ! -name "README.md"
echo "=== Agents ==="; find .claude/agents -name "*.md"
echo "=== Skills ==="; find .claude/skills -name "SKILL.md"
```

Default scope is everything above. Narrow with flags (see Usage).

### Step 3: Run the Diagnostic Checklist per file
For each file, check against prompt-master's categories and flag only real findings
(silence is fine — do not manufacture issues to fill the report):

- **Task failures** — vague verbs, two tasks merged into one, no success criteria
- **Context failures** — assumes prior knowledge without a memory block, invites
  hallucination without a grounding constraint
- **Format failures** — no explicit output format/length, vague quality bars
  ("make it good") instead of measurable specs
- **Scope failures** — for anything with `Bash`/`Write`/`Edit` tools: no file/directory
  scope lock, no stop conditions before destructive or irreversible actions
  (`git push`, App Store submit, deleting files, force-overwriting memory)
- **Agentic failures** — no starting/target state, silent execution with no per-step
  progress output, unrestricted filesystem access

### Step 4: Report
```
## 🔴 Missing stop conditions (destructive/irreversible action, no confirmation gate)
- [.claude/commands/X.md] [what's missing] → [suggested fix]

## 🟡 Scope not locked (Bash/Write/Edit tool with no file/dir boundary)
- [.claude/agents/Y.md] → [suggested fix]

## 🟢 Format/clarity improvements (non-blocking)
- [.claude/skills/Z/SKILL.md] → [suggested fix]

## ✅ Clean
- [files with no findings]

## Summary: [N] 🔴 · [M] 🟡 · [K] 🟢 · [J] files audited
```

## Usage
```
/prompt-audit                  # audit everything (commands + agents + skills)
/prompt-audit --commands       # .claude/commands/ only
/prompt-audit --agents         # .claude/agents/ only
/prompt-audit --skills         # .claude/skills/**/SKILL.md only
/prompt-audit --file <path>    # single file
/prompt-audit --fix <path>     # after review, apply the fixes for one file only
                                # (still asks for confirmation before writing)
```

## When to run
- After creating or editing any command, agent, or skill
- Before bumping the framework version / cutting a release (alongside `/ci`)
- When a command has produced unexpected or "too eager" behavior — audit it first
  before manually rewriting
