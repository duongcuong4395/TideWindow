# /release — Prepare App Store release

## Purpose
Complete workflow from build → TestFlight → App Store submission.

## ⛔ Stop Conditions — ask before proceeding
- **Step 7 (Submit) is irreversible once Apple starts review.** Stop and print a summary of Steps 1–6 results, then ask: "Submit build [X] for App Store Review? (yes/no)" — do NOT submit without explicit yes.
- If any Step 1 pre-flight checkbox is unchecked → stop, report which ones, do not proceed to Step 2.
- If TestFlight upload (Step 3) fails → stop and report the exact error; do not retry silently more than once.

## Process

### Step 1: Pre-flight check
Read `.claude/skills/release/asc-release-flow/SKILL.md`

Read `.claude/context/nfr-security.md` for the coverage target. Do not open
`docs/PRD.md` directly for this — the slice holds the exact content needed.

Gates are not read, they are RUN. `.claude/rules/quality-gates.md` stopped being
a catalog in v26.1 (F-09); `.claude/gates/registry.json` is the definition and
`scripts/gate-run.sh` is the runner. FW-13/FW-14 point at
`.claude/context/ux-behavior.md` / `interaction.md` for their rubrics.

Check:
- [ ] All P0 features implemented and pass acceptance criteria? (per-feature
      slices under `.claude/context/features/`)
- [ ] Unit test coverage ≥ target in `.claude/context/nfr-security.md`?
- [ ] No open Critical bugs?
- [ ] Version number and build number bumped?
- [ ] Privacy manifest updated?
- [ ] App icons at all required sizes?
- [ ] Every registry gate passes? `bash scripts/gate-run.sh --phase 7` and
      `--phase 9`, plus `bash scripts/ci-checks.sh`. **78 (INCONCLUSIVE) is not
      a pass** — resolve or record it as INCONCLUSIVE, never as PASSED.

### Step 2: Build & Archive
Read `.claude/skills/release/asc-xcode-build/SKILL.md`
Build release scheme, archive, export IPA.

### Step 3: TestFlight
Read `.claude/skills/release/asc-testflight/SKILL.md`
Upload IPA, configure test groups, send beta notes.

### Step 4: Screenshots
Read `.claude/skills/release/asc-shots-pipeline/SKILL.md`
Capture screenshots at all required sizes (iPhone 6.7", iPad 12.9" if universal).

### Step 4.5: Brand Voice Brief via Prompt Master (once per app, reused every release)
Skip if `.claude/agent-memory/brand-voice-brief.md` already exists AND the PRD's
Product Category / Target Audience / Brand Personality sections are unchanged.
Otherwise:
1. Read Product Category, Target Audience, Brand Personality from
   `PROJECT_CONTEXT.md` (App Identity section — v24.11/v24.13; this index
   already carries this, no need to open the raw PRD)
2. Invoke `.claude/skills/meta/prompt-master/SKILL.md` to produce a short brief:
   target audience, 3 tone adjectives, words to avoid, 1 example sentence in that tone
3. Save to `.claude/agent-memory/brand-voice-brief.md` (via `memory-manager` agent)
See `.claude/skills/meta/prompt-master/FRAMEWORK-BRIDGE.md` (Hook 4) for why —
CoinTrack (finance) needs a trustworthy tone, HaHa!/LOLy (entertainment) need a
playful tone; the underlying writer skills below have no per-app tone awareness.

### Step 5: Metadata
Read `.claude/skills/release/asc-metadata-sync/SKILL.md` +
`.claude/agent-memory/brand-voice-brief.md`
- App name, subtitle, description
- Keywords (ASO)
- Localization per PRD requirements

### Step 6: Release Notes
Read `.claude/skills/release/asc-whats-new-writer/SKILL.md` +
`.claude/agent-memory/brand-voice-brief.md`
Write What's New from git log / PRD milestones, matching the tone locked in
brand-voice-brief.md.

### Step 7: Submit
**STOP here first — see Stop Conditions above.** Only after explicit user confirmation:
Submit for App Store Review.
Monitor review status.
