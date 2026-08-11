# PHASE_11: Documentation & Portfolio Generation (NEW in v4.4-WITH-DOCS)
> Slice of `docs/BUILD_WORKFLOW.md` (v25.2 Workflow Slicing) — `/go` reads ONLY this file
> for the current phase. Index + the rule for which slice to load: `docs/BUILD_WORKFLOW.md`.

---

## PHASE_11
**gate:** FW-7 (no placeholder text) — `bash scripts/gate-run.sh FW-7`: Documentation & Portfolio Generation (NEW in v4.4-WITH-DOCS)
**Command:** `/docs`  
**Skill:** `skills/docs/generate-project-docs/SKILL.md`  
**Trigger:** After Phase 10 (or standalone on any completed project)  
**Output:** `ProjectDocs/` — 26 professional files

### Why Phase 11 Exists
A shipped app without documentation is a missed opportunity. Phase 11 converts
your working codebase into:
- Senior-level hiring portfolio material
- Client-ready consulting case studies  
- Internal team knowledge base
- Interview preparation kit (20 Q&A, storytelling scripts, diagrams)

### TASK_11.1: Initialize ProjectDocs
**type:** setup
```bash
mkdir -p ProjectDocs/docs ProjectDocs/diagrams ProjectDocs/portfolio
git add ProjectDocs/ && git commit -m "[Phase 11] docs: Initialize structure"
```

### TASK_11.2: Generate Core Documentation (Docs 01–13)
**type:** prompt_execute  
**skill:** `skills/docs/generate-project-docs/SKILL.md`  
Run prompts 01–13 from `skills/docs/generate-project-docs/references/prompts.md` Section B.  
Each prompt → 1 Markdown file → git commit.

### TASK_11.3: Generate Extended Documentation (Docs 14–16)
**type:** prompt_execute  
Run prompts 14 (Security), 15 (Deployment), 16 (Onboarding).  
**Quality gate:** Security analysis must explicitly address OWASP Mobile Top 10.

### TASK_11.4: Generate Architecture Diagrams (1–5)
**type:** prompt_execute  
Run diagram prompts from Section C.  
**Quality gate:** All diagrams must use ACTUAL class/type names from codebase.

### TASK_11.5: Generate Portfolio Assets (D1–D5)
**type:** prompt_execute  
Run portfolio prompts D1–D5.  
**Priority output:** `INTERVIEW_CONTROLLER_ARCHITECT.md` — 20 Q&A with actual code examples.

### TASK_11.6: Final Verification + Commit
**type:** verification
```bash
TOTAL=$(ls ProjectDocs/docs/*.md ProjectDocs/diagrams/*.md ProjectDocs/portfolio/*.md 2>/dev/null | wc -l)
echo "Generated: $TOTAL/26 files"
grep -r "\[placeholder\]" ProjectDocs/ && echo "WARN: Placeholders found" || echo "PASS: No placeholders"
git add ProjectDocs/ && git commit -m "[Phase 11] docs: COMPLETE — $TOTAL files"
```

---


## UPGRADE SUMMARY v4.2 → v4.3

| Phase | What changed |
|-------|-------------|
| Phase 3 | +TASK_3.4 creates AppMotion + full component library |
| Phase 3 | +TASK_3.5 creates AppError, ViewState<T>, AppRoute |
| Phase 3 | +TASK_3.6 creates KeychainManager + AppLogger (NEW) |
| Phase 4 | Algorithm upgraded: Animation/Security contracts read per-feature |
| Phase 4 | Post-feature mini-check with 9 quality gates |
| Phase 6 | +TASK_6.0 Emotion Audit (10-question delight check) |
| Phase 6 | +TASK_6.4 Writing for Interfaces |
| Phase 6 | +TASK_6.5 Animation Polish pass |
| Phase 7 | +TASK_7.2 Runtime Instruments checklist |
| Phase 7 | +TASK_7.3 Security Audit (was never called in v4.2!) |
| Phase 7 | +TASK_7.4 Battery/Thermal Audit (NEW) |
| Phase 7 | +TASK_7.5 Memory Audit (NEW) |
| Phase 8 | +TASK_8.0 Final Production Readiness Gate (NEW) |

---
*BUILD_WORKFLOW PHASE_11 slice · iOS Claude Code Framework v26.7*
*Emotion-Driven · Protocol-First · Memory-Safe · Battery-Efficient · Secure*
