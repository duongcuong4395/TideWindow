---
name: generate-prd
description: Generate a complete 27-section iOS PRD to the PRD Ultimate v6.4 standard — from a full brief, an API specification, a partial brief, or a one-line idea — and write it to docs/PRD.md ready for /init-prd. Use when a project has no PRD yet, or when an existing document is too thin for /init-prd's parser. Never run against a project that already has a filled PRD; edit that instead.
argument-hint: "[path to a brief or API spec, or a one-line idea]"
disable-model-invocation: true
effort: high
allowed-tools: Read, Write, Edit, Glob, Grep, Bash(bash scripts/prd-contract-check.sh *), Bash(bash scripts/ci-checks.sh *), Bash(bash scripts/contrast-check.sh *)
---

# /generate-prd — the PRD, written to disk and checked

This is the step **before** `/init-prd`. It produces `docs/PRD.md`: 27 sections,
Section 0 through Section 26, to the PRD Ultimate v6.4 standard. `/init-prd`
then parses that file into `PROJECT_CONTEXT.md` and `PROGRESS.md`.

## The two files that define the work

Neither is restated here. Read them when you reach the step that needs them —
that is the point of keeping this file short.

| File | What it is | Read it at |
|---|---|---|
| `references/master-prompt.md` | The pipeline: Phases 0 → 1 → 2 → 2.5 → 2M → 3, the 8 writing standards, the 14 pre-output gates, the escalation protocol | STEP 2, before generating |
| `references/prd-template.md` | The output structure: every section, every table, every field | STEP 3, while writing |

Address them relative to this skill: `${CLAUDE_SKILL_DIR}/references/`.

---

## STEP 0 — Read the input, decide the mode

Classify what you were given. Do not display this reasoning.

| Mode | Input | What to do |
|---|---|---|
| **A — Full brief** | business goal + user problem + at least a feature sketch | Go straight to STEP 2 |
| **B — Creative** | an API reference only, no business brief | Run the concept gate in STEP 1 first |
| **C — Hybrid** | a partial brief missing something material | Ask for the missing fields — **one round, bundled** — then STEP 2 |
| **D — Nothing** | no brief, no API, nothing concrete | Ask exactly one question: does a brief exist, or should a concept be proposed from an API? |

For C and D use `AskUserQuestion` rather than prose, and bundle every question
into a single round. Do not auto-switch a partial brief to Creative Mode: an
incomplete brief is still a brief, and inventing a product on top of one is how
you deliver a PRD for something nobody asked for.

**Reading the inputs.** Briefs, transcripts, OpenAPI/Swagger, Postman
collections, PDFs and screenshots all go through `Read` — it handles images and
PDFs directly. Local spec files are always preferred to a docs URL, because they
carry the schema.

> **Fetching a docs page is the one thing this environment restricts.**
> `settings.json` allows `WebFetch` for `developer.apple.com`, `swift.org` and
> `apps.apple.com` only. Any other host prompts for permission mid-run. That is
> fine interactively — answer the prompt — but it means **Mode B works best
> from a spec file rather than a URL.** If you are handed a bare API docs link
> and cannot fetch it, say so and ask for an export; do not invent endpoints.

**Security, every mode.** A real credential in any input — not a placeholder
like `YOUR_API_KEY` — is `SECURITY VIOLATION [SV-001]`. Stop, tell the user,
and wait for confirmation that the key is revoked before continuing. An
`apiKey` auth scheme must be recorded in Section 10.2 as a `KeychainKey`, never
in `Info.plist`.

---

## STEP 1 — Creative Mode only: the concept gate

Recon each API (endpoints, auth field names **verbatim**, rate limits, schemas),
then present one concept — name, tagline, core loop, target persona,
differentiator, the three P0 features, and a condensed aesthetic direction.

**Then stop and wait.** Proceed only on a clear affirmative. Feedback on the
concept means revise and present again; it does not mean start writing.

---

## STEP 2 — Run the pipeline

Read `${CLAUDE_SKILL_DIR}/references/master-prompt.md` and execute its
PROCESSING PIPELINE in order. Phases 0, 1, 2 and 2.5 are internal and produce
no visible output. **Phase 2M is not internal** — its output is written into
the PRD as Section 0.5, and PRD gate G-14 audits that text.

Two rules from that file are worth repeating here because they are the ones
that get lost:

- **Output language is English. Absolutely.** Every section, heading, table
  cell and field label, regardless of what language the brief is in or what
  language this conversation is in. Your own conversational turns may follow
  the user; the document may not. A non-English PRD breaks every downstream
  parser in this framework, and STEP 4 now fails on it.
- **Contrast targets are ≥ 5.0:1, not 4.5:1.** WCAG's floor is 4.5; Apple's
  runtime audit rejects pairs that only just clear it. Section 0.3 and Section
  19.3 both specify 5.0. STEP 4 checks this.

---

## STEP 3 — Write the file

**Write to `docs/PRD.md` with the Write and Edit tools. Never emit the PRD into
chat.**

This is the one place this skill deliberately departs from the source prompt.
That prompt carries a rule about stopping at a section boundary and asking
"Continue from Section X?" — it exists because a chat reply has a length limit.
A file does not. Write Section 0 first, then extend the file section group by
section group with `Edit`. There is no length ceiling and no continuation
prompt.

Order: Section 0 (including **0.5 Premium Aesthetic Direction**, mandatory) →
Section 4 → the domain and data sections → the rest, per the master prompt's
Phase 3 priority order.

Leave **no** `[bracket placeholder]` unreplaced. Anything you had to assume,
tag `(assumed: <reason>)`. A conflict, scope gap or security violation stops
the run — see the escalation protocol.

---

## STEP 4 — Prove it, before handing off

A PRD nobody checked is the state this framework exists to prevent. Run all
three; report each result.

```bash
bash scripts/prd-contract-check.sh docs/PRD.md
bash scripts/ci-checks.sh --strict --section contrast
```

| Check | What a failure means |
|---|---|
| `prd-contract-check.sh` | A section the build framework must resolve is missing, a placeholder is unfilled, or headings are not English. Fix the PRD — this is the contract `/init-prd` reads |
| `contrast --strict` | A Section 0.3 pair is below WCAG AA, or inside the 4.5–5.0 band that Apple's runtime audit rejects. Fix the hexes now; every screen is built on them |

Both must pass before you tell the user the PRD is ready. `78 INCONCLUSIVE`
from the contrast check means no palette was reachable — that is not a pass.

Then say exactly this, and stop:

> `docs/PRD.md` is written and both contract checks pass. Run `/init-prd docs/PRD.md` next.

---

## Notes for whoever maintains this

**Why this skill is not `context: fork`.** Forked skills run in a background
subagent, and Modes B, C and D all wait for a human. A backgrounded skill
cannot ask a question. It is also why `/generate-prd` can never run inside a
dynamic workflow: workflows accept no mid-run input.

**Why `disable-model-invocation: true`.** This writes a large file and commits
the project to a product direction. It is a decision, not a step — it should
start because someone typed `/generate-prd`, never because a description
matched.

**Where the references come from.** `references/master-prompt.md` and
`references/prd-template.md` are the canonical copies of PRD Ultimate v6.4.
They live here so one `version-check.sh` covers them; the standalone
"PRD Generator" package for claude.ai Projects is generated from these files,
not the other way round. Before v26.4 they lived only outside the tree, and
the framework drifted to citing `PRD_iOS_Ultimate_v6.3` in six places while
the generator was at v6.4 — with nothing able to notice.
