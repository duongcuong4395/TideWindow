# /init-prd — Bootstrap + Create PROJECT_CONTEXT.md, PROGRESS.md, CHECKPOINT.md

## Purpose
Read PRD → create PROJECT_CONTEXT.md → create complete PROGRESS.md → create CHECKPOINT.md → ready for /go.

---

## ⚠️ IMPORTANT: READ BEFORE STARTING

You (Claude) **MUST use the Write tool** to write files to disk.
Do NOT just display content in chat. Do NOT skip any step.
Execute each step sequentially, confirm each step is complete before moving to the next.

---

## STEP -1 (optional): Structure a raw idea into PRD-shaped input
If the input given to `/init-prd` is a short unstructured idea rather than a
document following PRD_iOS_Ultimate_v6.4 (27 sections — Section 0 through
Section 26 — and 14 Quality Gates, G-01 → G-14),
invoke `.claude/skills/meta/prompt-master/SKILL.md` first to restructure it into
the fields the STEP 0 parser expects. Skip this step entirely if the input already
looks like a proper PRD. See
`.claude/skills/meta/prompt-master/FRAMEWORK-BRIDGE.md` (Hook 3).

## STEP 0: Create skeleton files IMMEDIATELY — BEFORE ANYTHING ELSE

### 0a. Generate PROGRESS.md — do NOT hand-write it (v26.1, F-01)

```bash
mkdir -p docs
echo "=== INIT-PRD STEP 0: Generating PROGRESS.md from the workflow slice index ==="
bash scripts/gen-progress.sh --force
```

> **Why this is a script and not a skeleton pasted below.** Up to v26.0 three
> different writers hand-rolled their own PROGRESS.md: this command
> (TOTAL_PHASES 11, Phase 6 = 6.0–6.5), `scripts/ensure-session.sh`
> (TOTAL_PHASES 10, Phase 6 = 6.1/6.2/6.3), and `docs/workflow/PHASE_6.md`,
> which actually defines **6.0–6.8**. None of the three emitted a Phase 2.5,
> Phase 3.5, TASK_6.7, TASK_6.8 or Phase 11 row.
>
> `/go` SECTION 2.1 takes the next task from PROGRESS.md and nowhere else, so a
> task with no row is a task that never runs. That is how FW-19 (Phase 3.5 —
> the only *generative* gate) and FW-18 (TASK_6.8 — the only gate a screen can
> fail for being generic) came to be fully specified, fully documented, cited
> by `conformance.sh` section 3, and unreachable at runtime. Section 3 proves
> gate ids are *cited in prose*, not that they are *scheduled*.
>
> `scripts/gen-progress.sh` derives the phase order, names and slice paths from
> `docs/BUILD_WORKFLOW.md`, and each phase's tasks from that phase slice's own
> `### TASK_<id>:` headings. Add a task to a slice and it appears here; there is
> no second list to remember to update.

Verify the schedule actually contains the gated rows before continuing:

```bash
for p in 2.5 3.5 6.7 6.8 11; do
  grep -qE "^\| ${p//./\\.} \|" PROGRESS.md \
    && echo "✅ row $p present" \
    || { echo "❌ row $p MISSING — /go can never schedule it"; exit 1; }
done
```

### 0b. CHECKPOINT.md skeleton (Write tool — write this file if missing):

```
# CHECKPOINT — Session State
> LAST_UPDATED: [timestamp]

## CURRENT_POSITION
PHASE: 2
TASK_ID: 2.0
TASK_NAME: init-prd-running
STATUS: IN_PROGRESS

## INTERRUPTED_FILE
none

## COMPLETED_THIS_SESSION
(none yet)

## NEXT_ACTION
/init-prd is running — will create PROJECT_CONTEXT.md and populate PROGRESS.md from PRD
```

Then verify:
```bash
ls -la PROGRESS.md CHECKPOINT.md
echo "Step 0 complete ✅"
```

---

## STEP 1: Find PRD file

```bash
find . -name "PRD*.md" -o -name "PRD*.docx" 2>/dev/null | head -10
ls docs/ 2>/dev/null
```

**If PRD found:** proceed to Step 2.
**If PRD NOT found:**
- DO NOT stop
- Write a minimal PROJECT_CONTEXT.md with `[NEEDS CONFIRMATION]` placeholders
- Add note: "PRD not found — fill in PROJECT_CONTEXT.md manually or add PRD to docs/ and re-run /init-prd"
- Continue to Step 3 (PROGRESS population with minimal tasks)

---

## STEP 1.5: Resolve PRD sections by CONTENT, not by number (v25.0 — MANDATORY)

```bash
bash scripts/prd-contract-check.sh <path-to-PRD.md>
```

> **Why this step is mandatory.** Every `PRD Section N` integer written in
> prose below — and in `feature-algorithm.md`, `ux-hig-enforcement.md`,
> `architecture.md` — is a hardcoded number from an older PRD numbering
> scheme. Against the shipped `PRD_iOS_Ultimate` template, **7 of 9 are
> wrong**: Section 3 is Stakeholders (not Domain Rules), Section 13 is the
> Component Catalog (the Motion Contract is 14), Section 5 is User Research
> (not feature descriptions). The PRD ships a "Section 0.1 Section Number
> Remapping" table to compensate, but nothing in this framework ever told you
> to read it — correctness depended on you happening to notice an
> unreferenced table.
>
> `prd-contract-check.sh` resolves each block by **heading text**, which
> survives renumbering, and writes `.claude/context/.prd-section-map.md`.

**From here on: read `.claude/context/.prd-section-map.md` and use ITS line
numbers.** Treat every "PRD Section N" integer in the prose below as a
historical label, not an instruction. If the map marks a block unresolved,
write `[NEEDS CONFIRMATION]` into that slice — never paste whatever happens to
sit at a guessed section number.

---

## STEP 2: Extract information from PRD

Read the PRD file completely. Extract and structure:

```
KNOWLEDGE MAP:
├── App Name & Bundle ID
├── Tech Stack (backend, auth, IAP, offline)
├── Color Palette (primary, secondary, background, accent)
├── Data Models (entities, fields, relationships)
├── Domain Rules (business logic)
├── Features (ID, name, priority, milestone)
├── Acceptance Criteria per feature
├── Non-Functional Requirements (performance targets)
└── Milestones & timeline
```

---

## STEP 3: Create PROJECT_CONTEXT.md (LEAN INDEX) + Context Slices

> **v24.10 change**: `PROJECT_CONTEXT.md` is no longer where all
> PRD-derived knowledge lives. It's now a **small index, always read in
> full**. All the detail (domain rules, design system, NFR/security,
> per-feature acceptance criteria) is split into separate **slices** under
> `.claude/context/`, read only when actually needed — the same
> progressive-disclosure principle already used for `.claude/skills/`. This
> avoids re-reading the entire filtered PRD every time `/go` restarts after
> a context compaction, which was costly on multi-page PRDs. Ported from
> the parallel iOS-Codex-Framework lineage (added there as "Context
> Slicing" in v1.3) — see CHANGELOG.md for the comparison.

### 3.1 — Create the slice directory

```bash
mkdir -p .claude/context/features
```

### 3.2 — **Use Write tool** to create `PROJECT_CONTEXT.md` (index, keep SHORT — target under 120 lines):

```markdown
# PROJECT_CONTEXT — [AppName]
> Generated by /init-prd from PRD | Last Updated: [timestamp]
> ⚠️ This file is an INDEX — detailed content lives in .claude/context/, see table below.

## App Identity (always relevant — every task should know this)
**App Name**: [from PRD]
**Bundle ID**: [from PRD]
**Platform**: [from PRD]
**iOS Minimum**: [from PRD]
**Primary Language**: [from PRD]
**Product Category**: [from PRD — used by /release Step 4.5 brand-voice-brief, keep here so that step never has to open the raw PRD]
**Target Audience**: [from PRD]
**Brand Personality**: [from PRD]

## Tech Stack (1-line summary each — detail in domain-model.md if needed)
**Architecture**: MVVM + Clean Architecture
**UI Framework**: SwiftUI + @Observable
**Persistence**: [SwiftData / CoreData / Firebase — from PRD]
**Backend**: [from PRD]
**Authentication**: [from PRD]
**IAP**: [from PRD]
**Third-party**: [from PRD]

## 🗂️ Context Slice Index
| File | Content | Read when |
|---|---|---|
| `.claude/context/domain-model.md` | Data models, domain rules (PRD Section 3-4) | Coding Domain/Data layer |
| `.claude/context/design-system.md` | Color palette, component catalog, motion contract (PRD Section 12-13) | Coding UI/Views, animation |
| `.claude/context/nfr-security.md` | Performance, security, accessibility (PRD Section 7, 14) | Quality gate, security/perf/accessibility audit |
| `.claude/context/ux-behavior.md` | UX psychology, JTBD, cognitive load (PRD Section 15) | FW-13, feature-algorithm.md PRE-STEP |
| `.claude/context/interaction.md` | Interaction choreography + native iOS integration (PRD Section 16-17) | FW-14, feature-algorithm.md PRE-STEP |
| `.claude/context/design-direction.md` | **Visual thesis, reference set, density decision, signature moment, anti-patterns, HIG anchors (v25.0)** | **Before ANY View code — feature-algorithm PRE-STEP, TASK_6.0, ui-reviewer, FW-GATE-15** |
| `.claude/context/features/*.md` | Acceptance criteria for EACH feature separately | Right when coding/testing that feature — see the "Context" column in PROGRESS.md |

## Non-Functional Requirements (summary — full detail in nfr-security.md)
[1-2 line summary of performance targets, memory limits, launch time]
```

### 3.3 — **Use Write tool** to create `.claude/context/domain-model.md`:
```markdown
# Domain Model — [AppName]
> Slice of PROJECT_CONTEXT.md | Read when coding Domain/Data layer

## Data Models
[Paste full data model tables from PRD Section 4]

## Domain Rules
[Paste all domain rules from PRD Section 3]
```

### 3.4 — **Use Write tool** to create `.claude/context/design-system.md`:
```markdown
# Design System — [AppName]
> Slice of PROJECT_CONTEXT.md | Read when coding UI/Views, animation, components

## Color Palette
**Primary**: [#HEX] · **Secondary**: [#HEX] · **Background**: [#HEX] · **Accent**: [#HEX]

## Component Catalog
[From PRD Section 12 — each component: name, variants, states, props]

## Motion Language & Emotion Contract
[From PRD Section 13 — per screen: skeleton, appear animation, feedback; per element: tap feedback, haptic; per list: stagger config]
```

### 3.4b — **Use Write tool** to create `.claude/context/ux-behavior.md`:
> Added v24.11 — closes the gap where FW-13 and
> feature-algorithm.md's PRE-STEP previously told Claude to "read the PRD"
> directly for this content, which meant a full-PRD read on every feature
> in Phase 4+ instead of a scoped slice read. See CHANGELOG.md v24.11 entry.
```markdown
# UX Behavior — [AppName]
> Slice of PROJECT_CONTEXT.md | Read when writing View code (feature-algorithm.md PRE-STEP), FW-13

## JTBD & Cognitive Load
[From PRD Section 15 — primary Job To Be Done per feature/screen, target emotion per screen, cognitive load budget]

## First Value Moment & Error Recovery
[From PRD Section 15 — FVM timing for onboarding features; recovery-emotion intent after error resolution]
```

### 3.4c — **Use Write tool** to create `.claude/context/interaction.md`:
> Added v24.11 — same rationale as 3.4b, for FW-14.
```markdown
# Interaction Choreography — [AppName]
> Slice of PROJECT_CONTEXT.md | Read when writing View code (feature-algorithm.md PRE-STEP), FW-14

## Gestures, Transitions, Haptics
[From PRD Section 16 — per screen: primary gesture + ack timing, pull-to-refresh, swipe actions, long-press, sheet dismiss behavior, navigation transitions, keyboard avoidance]

## Native iOS Integration
[From PRD Section 17 — share sheet, widgets, Live Activities, Handoff, Spotlight, or other native integrations required per feature]
```

### 3.5 — **Use Write tool** to create `.claude/context/nfr-security.md`:
```markdown
# NFR & Security — [AppName]
> Slice of PROJECT_CONTEXT.md | Read when running quality gates, security/perf/accessibility audits

## Non-Functional Requirements
[Performance targets, memory limits, launch time, crash rate ceiling — from PRD Section 7]

## Security Requirements
[Sensitive fields + storage method, network/pinning policy, Keychain keys, Privacy manifest — from PRD Section 14]

## Accessibility Requirements
[From PRD accessibility section]
```

### 3.6 — For EACH feature in the PRD's Features section, **Write tool** creates 1 separate file `.claude/context/features/[feature-slug].md`:
```markdown
# Feature: [Feature name] ([Feature ID])
> Slice of PROJECT_CONTEXT.md | Priority: [P0/P1/P2] | Milestone: [M1/M2...]

## Description
[1-2 sentences from PRD Section 5]

## Acceptance Criteria
[All AC for this feature in full — from PRD — this is the only evidence
/go and /review use to confirm the feature was implemented correctly]
```
(If a feature is small and doesn't have many AC, keep the actual number the
PRD lists — don't invent extra ones.)

> **v24.14 note:** this slice is the source of truth; `.claude/rules/
> feature-algorithm.md`'s PRE-STEP-0 additionally writes a 1-line
> `Features/[FeatureName]/CLAUDE.md` (`@.claude/context/features/[slug].md`)
> the first time that feature's directory is touched, so Claude Code's own
> directory-scoped auto-loading picks this slice up too — not created here
> at `/init-prd` time, since `Features/[FeatureName]/` doesn't exist yet at
> this point in a fresh project.

### 3.6b — Slice the PRD's aesthetic direction; do NOT author the framework's own (v25.2)

**If the PRD has a `Section 0.5 — Premium Aesthetic Direction`** (PRD template
v6.4+), extract it verbatim to `.claude/context/design-direction-prd.md` with a
one-line header noting it is the PRD's direction, not the ratified one.

```bash
bash scripts/prd-contract-check.sh <prd>   # already run at STEP 1.5
grep -n "Premium Aesthetic Direction" <prd> || echo "no Section 0.5 — pre-v6.4 PRD, see below"
```

That file is **input to** `/design-direction`, not a replacement for it.

> **Why this changed in v25.2.** v25.0 declined to derive a direction from the
> PRD, reasoning that "the PRD's design content is tokens (hex values, spring
> constants, a component table) with no stated point of view, and PRD-G-14 is
> declared in the PRD's gate table but defined in no section." That was an
> accurate reading of the *artifact* and a wrong reading of the *pipeline*.
> The upstream PRD generator has a Phase 2M (Premium Aesthetic Direction &
> Visual Identity) that runs for every mode and derives exactly the missing
> point of view — emotional register with rationale, named benchmarks including
> one explicit do-not-copy, a chosen direction, dark-mode strategy, depth
> tiers, the specific micro-interaction moments. Its Instructions.txt then said:
> "this is internal reasoning — do not display it unless the user explicitly
> asks." So the thinking happened and was thrown away at the document boundary,
> and this framework paid for a full cold research pass to re-derive it.
> PRD generator v6.4 writes it out as Section 0.5. This step consumes it.

**If the PRD has no Section 0.5** (pre-v6.4), behave exactly as v25.0/v25.1
did: write nothing here, and let `/design-direction` author from scratch. Say
so out loud, because the user is then paying for research their PRD generator
may already have done.

Either way `.claude/context/design-direction.md` — the *ratified* direction —
is authored in Phase 2.5 by `.claude/skills/ui/design-direction/SKILL.md`.
FW-GATE-15 blocks Phase 3 until it exists, and FW-GATE-18 (v25.2) scores every
rendered screen against it at Phase 6.8.

### 3.7 — Create the initial PRD snapshot baseline (v24.12, new)

> Without this, the first real edit to the PRD after /init-prd would be
> treated as "first run" by `scripts/lib/prd-slice-diff.sh` (no prior
> snapshot to diff against) — silently skipping the very first delta
> report instead of catching it. Establishing the baseline now, against
> the PRD as already fully reflected in the slices just written above,
> means the diff/ledger/audit system is live from day 1, not from
> whatever edit happens to come first.

```bash
source scripts/lib/prd-slice-diff.sh 2>/dev/null && prd_diff_and_ledger "<path-to-PRD.md>"
```

Verify:
```bash
ls -la PROJECT_CONTEXT.md .claude/context/*.md .claude/context/features/*.md 2>/dev/null
echo "PROJECT_CONTEXT.md: $(wc -l < PROJECT_CONTEXT.md) lines (target <120)"
echo "PROJECT_CONTEXT.md created + $(ls .claude/context/features/*.md 2>/dev/null | wc -l) feature slices ✅"
bash scripts/context-slice-audit.sh
```

---

## STEP 4: Populate PROGRESS.md with full Phase 4 task list

STEP 0a already generated every phase and task row. Phase 4 is the one
feature-driven phase, so it ships with a single `F-001 [Not filled]`
placeholder. **Replace that placeholder row** — do not append beneath it, and
do not touch the other phases' tables.

For each feature (each already has its own slice under
`.claude/context/features/` from STEP 3.6), write a row — **the Context
column points at the matching slice, NOT at PROJECT_CONTEXT.md** (this is
the key difference from before v24.10):

```markdown
## PHASE 4 TASKS — Feature Implementation
| Feature ID | Name           | Priority | Milestone | Status     | Files | Context | Updated |
|------------|----------------|----------|-----------|------------|-------|---------|---------|
| F-001      | [feature name] | P0       | M1        | ⏳ PENDING | -     | context/features/f-001-slug.md | -       |
| F-002      | [feature name] | P0       | M1        | ⏳ PENDING | -     | context/features/f-002-slug.md | -       |
| F-003      | [feature name] | P1       | M2        | ⏳ PENDING | -     | context/features/f-003-slug.md | -       |

### PHASE 4 MILESTONES
| Milestone | Name          | Features        | Status     | Updated |
|-----------|---------------|-----------------|------------|---------|
| M1        | [description] | F-001, F-002    | ⏳ PENDING | -       |
| M2        | [description] | F-003           | ⏳ PENDING | -       |
```

For tasks in other phases not tied to a specific feature (e.g. Phase 3
architecture setup, Phase 7 quality gates), the Context column points at
the matching general slice instead of being left blank:
- Domain/Data layer tasks → `context/domain-model.md`
- UI/Views/animation tasks → `context/design-system.md`
- Quality gate / security / perf / accessibility tasks → `context/nfr-security.md`
- FW-13 (UX Psychology) tasks → `context/ux-behavior.md`
- FW-14 (Interaction Choreography) tasks → `context/interaction.md`
- Purely technical tasks unrelated to domain (e.g. CI setup, code signing) → leave as `-`

Every Phase 4 feature row's Context column also implicitly covers
`context/ux-behavior.md` and `context/interaction.md` — feature-algorithm.md's
PRE-STEP reads both directly for every feature (they're small, cross-feature
slices, same pattern as `design-system.md`), so they don't need a separate
PROGRESS.md row per feature. Only add them explicitly to the Context column
if a feature's Files column is blank and this is the ONLY task touching that
feature (e.g. a UX-only fixup task with no code change).

Update CHECKPOINT.md:
```
PHASE: 3
TASK_ID: 3.1
STATUS: IN_PROGRESS
NEXT_ACTION: /init-prd complete — run /go to start Phase 3
```

Update PROGRESS.md Phase 2 → ✅ DONE.

---

## STEP 5: Final verification

```bash
echo "=== INIT-PRD FINAL VERIFICATION ==="
echo "PROJECT_CONTEXT.md: $(wc -l < PROJECT_CONTEXT.md) lines"
echo "PROGRESS.md: $(wc -l < PROGRESS.md) lines"
echo "CHECKPOINT.md: $(wc -l < CHECKPOINT.md) lines"

git add -A
git commit -m "[Phase 2] /init-prd complete: PROJECT_CONTEXT + PROGRESS + CHECKPOINT created"
echo "✅ All files committed"
```

---

## STEP 6: Print summary for user

```
═══════════════════════════════════════════════════════
✅ /init-prd COMPLETE

Files created:
  ├── PROJECT_CONTEXT.md ([N] lines)
  ├── PROGRESS.md ([N] phases, [M] features)
  └── CHECKPOINT.md

Phase 4 tasks populated: [N] features from PRD
PRD section map:        .claude/context/.prd-section-map.md ([N] blocks resolved)

⛔ NEXT STEP — Phase 2.5, required before Phase 3:

  /design-direction

  This authors .claude/context/design-direction.md — the visual thesis,
  density decision, signature moment and anti-patterns for this app.
  FW-GATE-15 blocks Phase 3 until it exists and passes
  scripts/design-direction-check.sh.

  Skipping it does not fail the build; it produces an app that satisfies
  every gate and looks like every other app this framework has produced.

  After that:  bash scripts/start.sh   → Phase 3 begins automatically.
═══════════════════════════════════════════════════════
```
