# /design-direction — Phase 2.5: lock the visual thesis before any View exists

## Purpose
Authors `.claude/context/design-direction.md` — the artifact that decides
everything the PRD leaves open, and the only thing standing between "passes
every gate" and "was designed".

Satisfies **FW-GATE-15** and **PRD-G-14 (Premium Aesthetic Direction Locked)**,
which the PRD declares in its gate table and defines in no section.

**Runs between `/init-prd` and `/go`.** Blocking: Phase 3 will not start
without it.

---

## Why this command exists

The framework enforces a floor with real rigour — `ux-hig-enforcement.md` alone
carries ~60 checkboxes across six gates. It has never had a ceiling. Between
`.claude/context/design-system.md` (hex values, spring constants, a component
table) and Swift code there was no document saying *what this app should feel
like*, so every decision the PRD didn't answer resolved to the nearest
checklist item. Output converged on a common shape: correct, accessible,
instrumented, and indistinguishable.

This command produces the missing constraint document. Its job is to make some
choices obviously wrong.

---

## STEP 1 — Preconditions

```bash
test -f PROJECT_CONTEXT.md || { echo "Run /init-prd first."; exit 1; }
test -f .claude/context/ux-behavior.md || echo "⚠️  no ux-behavior.md — direction will be provisional"
ls .claude/context/.prd-section-map.md 2>/dev/null || bash scripts/prd-contract-check.sh

# v25.2 — is there an upstream direction to ratify?
if [ -f .claude/context/design-direction-prd.md ]; then
  echo "✅ PRD Section 0.5 found → RATIFY MODE (cheaper, and keeps one thesis)"
else
  echo "ℹ️  no PRD Section 0.5 → AUTHOR MODE (full cold research pass)"
fi
```

### STEP 1b — RATIFY MODE (v25.2, preferred)

If `.claude/context/design-direction-prd.md` exists, your job shifts from
**authoring** a thesis to **ratifying** one. This is both cheaper and better:
cheaper because you skip re-deriving what the PRD generator's Phase 2M already
derived, better because the project ends up with ONE thesis instead of two
independent ones that nothing reconciles.

```
1. Read .claude/context/design-direction-prd.md in full.
2. VERIFY, don't assume — this is the part a parser cannot do and the reason
   this command still exists:
   □ WebFetch each HIG anchor in 0.5.8. Is the cited rule still what that page
     says? HIG pages change; a PRD written three months ago may cite a rule
     that has moved or been reworded.
   □ WebSearch each benchmark app in 0.5.2. Does it still do the thing the PRD
     says it does? UI knowledge goes stale fast — this is exactly why STEP 3
     was made mandatory in v25.0.
   □ Is the "do-not-copy" row still a real differentiator, or has the category
     converged on it since?
3. ADD what the PRD cannot know — framework-specific consequences:
   □ The GATE 8 exception list: which single-use signature component must
     survive TASK_6.1's "extract any repeated UI to a Component" sweep
   □ The "Consequence for AppFonts.swift / AppTheme.swift" block that Phase 3
     TASK_3.4 reads to generate tokens (density → rowHeight/sectionGap)
   □ Anything in 0.5.7's anti-patterns that needs restating as a checkable rule
4. RECORD DISAGREEMENT rather than silently overriding. If you conclude the
   PRD's direction is wrong for this app, say which row and why, in the
   Decision Log. Do not quietly substitute your own — the PRD is a signed
   product document and a silent divergence here is how the build ends up
   contradicting its own spec.
5. Write .claude/context/design-direction.md as the ratified merge, then
   continue to STEP 4's gate as normal.
```

If no PRD Section 0.5 exists, skip STEP 1b and proceed to STEP 2/STEP 3 as
before — full author mode, nothing lost.

If `.claude/context/design-direction.md` already exists, do **not** silently
overwrite it. Show the user the existing Visual Thesis and ask whether to
revise (STEP 1 + STEP 5 only) or replace.

---

## STEP 2 — Invoke the skill

Read `.claude/skills/ui/design-direction/SKILL.md` and follow all seven steps.
Do not shortcut to STEP 6's template — the output is only as good as the
research in STEP 2 and the prohibitions in STEP 5.

The worked example at
`.claude/skills/ui/design-direction/references/example-design-direction.md`
shows the required level of specificity. "Clean like Things 3" fails; "Things
3's single-tint discipline: one accent hue, status carried by weight and
position" passes.

---

## STEP 3 — Research is mandatory, not optional

This is the step the framework has never had. Before v25.0 there was **no**
`WebSearch`/`WebFetch` permission anywhere in `settings.json`, no HIG lookup
instruction in any skill or rule, and no reference-app analysis outside the
App Store keyword tooling. That absence is the mechanical reason output was
generic.

```
□ WebFetch >=3 applicable HIG pages; record the RULE taken from each, not a summary
□ Identify >=3 shipping reference apps; name the SPECIFIC device borrowed from each
□ WebSearch to confirm what those apps currently do — UI knowledge goes stale fast
□ Name >=1 rejected approach in the category, with the reason
```

If the network is unavailable: mark HIG Anchors `[UNVERIFIED — no network]`
and say so out loud. Never fabricate a citation.

---

## STEP 4 — Gate your own output

```bash
bash scripts/design-direction-check.sh
```

Checks: six required headings present · no placeholders · Visual Thesis free of
the banned adjectives (modern, beautiful, clean, sleek, intuitive, seamless,
elegant, premium) · ≥3 references + ≥1 rejection · ≥5 anti-patterns that don't
merely restate existing gates · exactly one signature moment · ≥3 cited HIG
anchors.

Iterate until it passes. A direction that fails this gate would not have
changed a single line of generated code.

---

## STEP 5 — Commit and hand off

```bash
git add .claude/context/design-direction.md
git commit -m "[Phase 2.5] design direction locked (FW-GATE-15 / PRD-G-14)"
```

```
═══════════════════════════════════════════════════════
✅ DESIGN DIRECTION LOCKED

Thesis:    [one line]
Density:   [compact/comfortable/spacious] — row [N]pt, gap [N]pt
Signature: [the one moment]
Prohibits: [N] anti-patterns
HIG:       [N] anchors cited

Consequences for Phase 3 TASK_3.4 (create-design-system):
  • AppFonts.swift   → [tokens this direction requires]
  • AppTheme.swift   → rowHeight [N], sectionGap [N]
  • GATE 8 exception → [single-use signature component, if any]

NEXT: bash scripts/start.sh   → Phase 3 begins
═══════════════════════════════════════════════════════
```

---

## Flags

| Flag | Effect |
|---|---|
| `/design-direction --revise` | Re-run STEP 1 + STEP 5 only; keep references and HIG anchors |
| `/design-direction --retrofit` | Existing project: derive the direction from the shipped UI, then list where the code already contradicts it |
| `/design-direction --check` | Run `design-direction-check.sh` only; author nothing |
| `/design-direction --ratify` | Force RATIFY MODE (v25.2) even if you'd otherwise author — errors if `design-direction-prd.md` is absent |
| `/design-direction --author` | Force full AUTHOR MODE (v25.2), ignoring any PRD Section 0.5 |

---

## Gotchas

- **Not a mood board.** If the output contains no prohibitions it will not
  change any generated code. Write the Anti-Patterns section first if that
  helps.
- **One signature moment.** Four signature moments is zero signature moments.
- **Re-read it before Phase 6**, not just Phase 3. TASK_6.1's "extract any
  repeated UI to a Component" sweep will genericise the signature moment unless
  the GATE 8 exception is respected — that is precisely how character gets
  sanded off a codebase between "feature complete" and "polished".
