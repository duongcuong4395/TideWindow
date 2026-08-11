---
name: generate-project-docs
description: Fast-path project documentation generator — produces 27 Markdown files in ProjectDocs/ from an existing Swift codebase. Use at Phase 11 or for the /docs command when the full generate-docs suite is more than needed. Prefer generate-docs when career materials or Mermaid diagrams are wanted.
---

<!-- v25.2: added frontmatter — see the note in generate-docs/SKILL.md for why
     this was undiscoverable and what now checks for it. -->

# SKILL: Generate Project Documentation
**Version:** 4.0 ULTIMATE  
**Trigger:** Phase 11 `/docs` command | Any "generate documentation" request  
**Output:** 27 professional Markdown files in `ProjectDocs/`

---

## OVERVIEW

This skill auto-generates complete professional documentation from an existing
iOS Swift codebase. It is designed to run AFTER the app is built — as Phase 11
of the ios-framework build pipeline.

**Output categories:**
- 16 technical documentation files (architecture, security, testing, deployment)
- 5 Mermaid architecture diagrams
- 5 portfolio/career assets (interview, CV, LinkedIn, App Store)
- 1 final unified document

**Total: 27 files covering ~95% of what senior engineers need for:**
- Architect-level job interviews
- Freelance/consulting client proposals
- Internal team knowledge bases
- App Store submission preparation
- New developer onboarding

---

## ENVIRONMENT RULES

1. **Read entire workspace first** — scan all Swift files before generating any doc
2. **Never invent** — if a fact isn't in source code: write "Not found in codebase"
3. **One prompt → one complete file** — no partial outputs, no chat explanations
4. **Sequential order mandatory** — prompts 01→16 build on each other
5. **Commit after each file** — `git add docs/ && git commit -m "docs: [filename]"`

---

## PHASE 11 EXECUTION PROTOCOL

### Step 1: Create output structure
```bash
mkdir -p ProjectDocs/docs ProjectDocs/diagrams ProjectDocs/portfolio
echo "# [PROJECT_NAME] Documentation" > ProjectDocs/README.md
```

### Step 2: Set Global System Prompt context
Load this context ONCE before running any documentation prompt:
```
You are a Senior iOS Software Architect with 15+ years of experience.
[See full prompt in PROMPTS_GENERATE_DOCS_v4_ULTIMATE.md Section A]
```

### Step 3: Run documentation prompts in sequence
Execute prompts 1–16 from `PROMPTS_GENERATE_DOCS_v4_ULTIMATE.md` Section B.
After each file is generated and saved, commit:
```bash
git add ProjectDocs/docs/[filename].md
git commit -m "[Phase 11] docs: [filename]"
```

### Step 4: Generate Mermaid diagrams
Execute diagram prompts 1–5 from Section C.

### Step 5: Generate portfolio assets
Execute portfolio prompts D1–D5 from Section D.

### Step 6: Final verification
```bash
ls -la ProjectDocs/docs/ | wc -l        # Should show 16 files
ls -la ProjectDocs/diagrams/ | wc -l    # Should show 5 files
ls -la ProjectDocs/portfolio/ | wc -l   # Should show 5 files
```

---

## ANTI-HALLUCINATION SAFEGUARDS

Append this to EVERY documentation prompt:
```
CRITICAL ANTI-INVENTION RULE:
- Base EVERYTHING on actual source code found in workspace
- If a pattern or metric is NOT in the code: write "Not found in codebase"
- Do NOT invent: test coverage %, user counts, performance numbers
- Do NOT assume patterns exist — verify in actual files first
- Output ONLY the Markdown file content, nothing else
```

---

## QUALITY GATES

Before marking Phase 11 complete, verify:

- [ ] No `[placeholder]` text in any generated file
- [ ] No invented metrics (search for "%" in all files — verify each one)
- [ ] All class/protocol names in docs match actual source code
- [ ] All Mermaid diagrams render correctly (test in GitHub preview)
- [ ] Interview controller has real code examples, not generic ones
- [ ] CV bullets follow DECISION → ACTION → IMPACT structure
- [ ] Security analysis covers OWASP Mobile Top 10

---

## TYPICAL RUNTIME

| Section | Prompts | Estimated Time |
|---------|---------|----------------|
| Setup + Global Context | 1 | 2 min |
| Core docs (01–13) | 13 | 20–30 min |
| Extended docs (14–16) | 3 | 8–10 min |
| Mermaid diagrams (1–5) | 5 | 8–10 min |
| Portfolio assets (D1–D5) | 5 | 10–12 min |
| **Total** | **27** | **~50–65 min** |

---

## OUTPUT REFERENCE

```
ProjectDocs/
├── README.md
├── docs/
│   ├── 01_PROJECT_OVERVIEW.md
│   ├── 02_ARCHITECTURE_OVERVIEW.md
│   ├── 03_MODULE_SPM_DOCUMENTATION.md
│   ├── 04_DOMAIN_MODEL_DDD.md
│   ├── 05_DATA_FLOW_STATE_MANAGEMENT.md
│   ├── 06_CONCURRENCY_ASYNC_MODEL.md
│   ├── 07_ERROR_HANDLING_RESILIENCE.md
│   ├── 08_PERFORMANCE_OPTIMIZATION.md
│   ├── 09_TESTING_STRATEGY.md
│   ├── 10_ARCHITECTURE_DECISION_RECORDS.md
│   ├── 11_TECHNICAL_DEBT_LIMITATIONS.md
│   ├── 12_LESSONS_LEARNED_IMPROVEMENTS.md
│   ├── 13_FINAL_UNIFIED_DOCUMENTATION.md
│   ├── 14_SECURITY_ANALYSIS.md
│   ├── 15_DEPLOYMENT_GUIDE.md
│   └── 16_DEVELOPER_ONBOARDING.md
├── diagrams/
│   ├── diagram_01_clean_architecture.md
│   ├── diagram_02_module_dependencies.md
│   ├── diagram_03_data_flow_sequence.md
│   ├── diagram_04_state_machines.md
│   └── diagram_05_error_flow.md
└── portfolio/
    ├── INTERVIEW_CONTROLLER_ARCHITECT.md
    ├── PORTFOLIO_PUBLIC.md
    ├── CV_ARCHITECT_MINDSET.md
    ├── LINKEDIN_EXPERIENCE_and_POST.md
    └── APP_STORE_CASE_STUDY.md
```
