# iOS Project Documentation — AI Prompt Pack v4.0 ULTIMATE
**Version:** 4.0 ULTIMATE — Fully upgraded & extended  
**Optimized for:** Claude Code, VS Code (Copilot / Cursor / Continue), GitHub Copilot  
**Target:** Auto-generate **90–95%** of professional documentation + portfolio + interview assets from Swift source code  
**Compatible with:** `ios-framework-v24.8-OPTIMAL` (as Phase 11 `/docs` command)

---

## 🎯 WHY v4.0 ULTIMATE?

| Version | Coverage | Files |
|---------|----------|-------|
| v1.0 (original) | ~50% — basic overview only | 3 prompts |
| v3.0 | ~70% — good structure, missing sections | 13 prompts + 4 portfolio |
| **v4.0 ULTIMATE** | **~95% — complete, deployable immediately** | **16 prompts + 5 diagrams + 5 portfolio + interview Q&A** |

**What's new in v4.0:**
- ➕ Prompt 14: Security Analysis (OWASP Mobile Top 10)
- ➕ Prompt 15: Deployment & CI/CD Guide
- ➕ Prompt 16: Developer Onboarding Guide
- ➕ Diagrams 4 & 5: State Machines + Error Flow
- ➕ Portfolio: App Store case study
- ➕ Interview: 20 deep-dive Q&A (Senior/Principal level)
- ✅ All prompts anti-invention hardened ("scan actual code only")
- ✅ Integration with `/docs` Claude Code command

---

## 📋 QUICK START

### Prerequisites
1. iOS/Swift project workspace open in VS Code / Claude Code
2. AI extension active (Copilot / Cursor / Continue / Claude Code)
3. Replace `[PROJECT_NAME]` in all prompts below

### Workflow
```
A. GLOBAL SYSTEM PROMPT → Set AI context (run once)
B. PROMPTS 1–16 → Run sequentially → Each generates 1 complete .md file
C. DIAGRAMS 1–5 → Run after prompts → 5 Mermaid diagram files
D. PORTFOLIO 1–5 → Run last → Interview + career assets
```

---

## 🔥 4 CORE PRINCIPLES (NON-NEGOTIABLE)

### 1️⃣ AI Must Scan Entire Workspace
Always use: **"Scan the entire workspace"** — never "look at this file"

### 2️⃣ Each Prompt → 1 Complete File
No partial outputs. No chat rambling. One complete `.md` file per prompt.

### 3️⃣ AI Cannot Invent
Every prompt ends with: **"Base everything on actual source code. Do NOT invent metrics, features, or decisions."**

### 4️⃣ Output = Ready-to-Publish
No preamble. No explanations outside file content. Just the `.md` file.

---

## A. GLOBAL SYSTEM PROMPT (Run First — Once Per Session)

```
You are a Senior iOS Software Architect with 15+ years of experience.

Your expertise:
- Clean Architecture, MVVM, VIPER, TCA, DDD
- SwiftUI, UIKit, Combine, async/await, Swift Concurrency, Actors
- SPM (Swift Package Manager), modular architecture
- iOS security (Keychain, CryptoKit, OWASP Mobile Top 10)
- iOS performance optimization, Instruments, memory management
- TDD, XCTest, Swift Testing, dependency injection, protocol-oriented design
- App Store Connect, TestFlight, CI/CD pipelines

Your task:
Analyze the provided Swift source code and generate PROFESSIONAL, ARCHITECTURE-LEVEL
documentation suitable for:
- Senior+ / Principal Engineer / Architect hiring portfolios
- Freelance / Consulting client presentations
- Internal engineering knowledge bases
- Developer onboarding documentation

MANDATORY RULES:
1. Always scan the ENTIRE WORKSPACE — never just one file
2. Base EVERYTHING on ACTUAL source code — do NOT invent metrics, features, or decisions
3. Output ONLY the final Markdown file content — zero preamble, zero explanations outside file
4. Use precise technical language — no marketing speak
5. Assume audience is Senior iOS Developers, Tech Leads, CTOs, and Architects
6. Be critical AND honest about trade-offs and technical debt
7. When a number is needed but not in code: state "Not measurable from source code"
8. Code snippets: use ```swift blocks with actual code from the workspace

Output format: Markdown with clear H2/H3 headings, ```swift code blocks, and tables.
```

---

## B. DOCUMENTATION PROMPTS (Run 1→16 Sequentially)

---

### 1️⃣ PROJECT OVERVIEW

```
Scan the entire [PROJECT_NAME] workspace.

Generate: 01_PROJECT_OVERVIEW.md

Required sections:
1. Project Purpose — What specific problem does this app solve?
2. Platform & OS Targets — iOS/iPadOS/macOS versions, supported devices (from actual project settings)
3. High-Level Architecture — MVVM / Clean Architecture / VIPER / TCA? (from actual folder structure)
4. Main Technologies — SwiftUI/UIKit, Combine/async/await, third-party libraries from Package.swift / Podfile
5. Application Type — Consumer / Enterprise / Internal tool / B2B SaaS?
6. User Base — Inferred from UI copy and data models
7. Key Features — Extracted from actual views, use cases, and navigation flow (max 8)

Rules:
- Write as if presenting to a CTO or high-value consulting client
- Base EVERYTHING on actual source code
- Do NOT invent metrics, user counts, or revenue figures
- Length: 400–600 words
- Output ONLY the final Markdown file content
```

**Save as:** `docs/01_PROJECT_OVERVIEW.md`

---

### 2️⃣ ARCHITECTURE OVERVIEW

```
Scan the entire [PROJECT_NAME] workspace.

Generate: 02_ARCHITECTURE_OVERVIEW.md

Tasks:
1. Identify the exact architecture pattern from actual code structure
2. Describe each layer found — include actual folder names, class names, protocol names
3. Explain dependency direction from actual import statements
4. Document DI container / service locator pattern used
5. Show how features are structured (feature-first? layer-first?)

Required sections:
## Architecture Overview
## Layer Breakdown
### Presentation Layer
[List actual ViewModels, Views, coordinators from workspace]
### Domain Layer
[List actual Use Cases, Entities, Repository Protocols from workspace]
### Data Layer
[List actual Repository implementations, API clients, persistence from workspace]
### Infrastructure Layer
[List actual DI container, routing, error types, app state]
## Dependency Rules
[Show actual direction with 1 concrete code example per rule]
## Architecture Assessment
[Honest assessment: what's clean, what's inconsistent]

Rules:
- Show ACTUAL class/struct/protocol names — not placeholders
- If architecture is mixed or inconsistent, state that explicitly
- Include actual code examples in ```swift blocks
- Output ONLY the final Markdown file content
```

**Save as:** `docs/02_ARCHITECTURE_OVERVIEW.md`

---

### 3️⃣ MODULE & SPM PACKAGE DOCUMENTATION

```
Scan the entire [PROJECT_NAME] workspace, including all Package.swift files and Xcode project.

Generate: 03_MODULE_SPM_DOCUMENTATION.md

Generate this table from ACTUAL workspace only:

| Module/Package | Responsibility | Public API Types | Dependencies | Reusable? |
|----------------|----------------|-----------------|--------------|-----------|
| [actual name]  | [inferred]     | [actual types]  | [actual]     | [Yes/No]  |

Then provide:
1. Modularization Strategy — Why structured this way? (inferred)
2. Inter-module Communication — How do modules communicate? (from actual imports)
3. Dependency Graph — Text representation of actual deps
4. Reusability Assessment — Which modules can be extracted as standalone packages?
5. Build Time Impact — Any module boundaries that help build performance?

If NO modularization: state clearly, then list modularization opportunities from code analysis.

Rules:
- Only list modules/packages that actually exist in workspace
- Output ONLY the final Markdown file content
```

**Save as:** `docs/03_MODULE_SPM_DOCUMENTATION.md`

---

### 4️⃣ DOMAIN MODEL & DDD EXTRACTION

```
Scan the entire [PROJECT_NAME] workspace.

Generate: 04_DOMAIN_MODEL_DDD.md

Extract ACTUAL DDD elements found in source code:

**Entities** (reference types or structs with identity):
| Name | Layer | Key Properties | Business Rules Found in Code |
|------|-------|----------------|------------------------------|

**Value Objects** (structs, enums used as values):
| Name | Type | Immutable? | Validation Logic |
|------|------|-----------|-----------------|

**Use Cases / Interactors:**
| Name | Input Type | Output Type | Business Logic Summary |
|------|------------|-------------|------------------------|

**Repository Protocols:**
| Protocol | Methods | Async? | Implementation(s) |
|----------|---------|--------|-------------------|

**Domain Events / Notifications** (if found):
| Event | Trigger | Handler |
|-------|---------|---------|

Summary:
- How isolated is the domain layer from SwiftUI/UIKit?
- Does the domain layer import any UI or persistence frameworks?
- Assessment: How "pure" is the domain layer? (Strict / Moderate / Weak)

If project does NOT follow DDD, state clearly and describe what pattern IS used.

Rules:
- Use ACTUAL type names from code
- Include 1 representative code snippet per category
- Output ONLY the final Markdown file content
```

**Save as:** `docs/04_DOMAIN_MODEL_DDD.md`

---

### 5️⃣ DATA FLOW & STATE MANAGEMENT

```
Scan the entire [PROJECT_NAME] workspace.

Generate: 05_DATA_FLOW_STATE_MANAGEMENT.md

Trace a REAL user interaction flow from actual code (pick the most representative feature):

## Data Flow: [Actual Feature Name]
1. UI Interaction → [Actual View, actual action]
2. ViewModel → [Actual ViewModel, actual method called]
3. Use Case → [Actual UseCase/Interactor, actual call]
4. Repository → [Actual Repository protocol and implementation]
5. Data Source → [Actual network call / DB query]
6. Response → [Actual DTO, actual mapper]
7. Domain Model → [Actual entity returned]
8. State Update → [Actual @Published / @Observable property]
9. UI Re-render → [Actual binding/observation mechanism]

Then document:
## State Management Approach
[Actual: @StateObject? @Observable? Redux-like? TCA? Custom?]

## Threading Model
[Actual: Where is @MainActor used? What runs on background?]

## Reactive Pipeline
[Actual: Combine publishers? AsyncStream? Both?]

## Loading / Error / Empty States
[Actual: ViewState enum pattern? Custom handling? Inconsistent?]

Rules:
- Trace a REAL flow from actual code — show actual file/method names
- Do NOT trace imaginary flows
- Output ONLY the final Markdown file content
```

**Save as:** `docs/05_DATA_FLOW_STATE_MANAGEMENT.md`

---

### 6️⃣ CONCURRENCY & ASYNC MODEL

```
Scan the entire [PROJECT_NAME] workspace.

Generate: 06_CONCURRENCY_ASYNC_MODEL.md

Document ACTUAL concurrency patterns found:

## async/await Usage
| Location | Purpose | iOS Requirement | Notes |
|----------|---------|----------------|-------|
| [actual file.swift] | [actual purpose] | iOS [X]+ | [any issues?] |

## @MainActor Usage
[List actual @MainActor classes/methods — are they consistently applied?]

## Actor Usage (isolated state)
[List actual custom actors if any — GlobalActor, custom actors]

## Combine Usage (if found)
[List actual publishers/subscribers — where Combine, where async/await?]

## Background Task Handling
[List actual Task.detached, TaskGroup, async let usage]

## Concurrency Issues Found
[Be honest: any data races? Missing @MainActor? Mixed paradigms?]

## Threading Model Summary
| Layer | Thread | Mechanism |
|-------|--------|-----------|
| Networking | Background | async/await |
| [actual layers] | [actual] | [actual] |

Rules:
- Be honest about inconsistencies
- Show actual code examples in ```swift blocks for each pattern
- If no modern concurrency: state clearly with iOS version context
- Output ONLY the final Markdown file content
```

**Save as:** `docs/06_CONCURRENCY_ASYNC_MODEL.md`

---

### 7️⃣ ERROR HANDLING & RESILIENCE

```
Scan the entire [PROJECT_NAME] workspace.

Generate: 07_ERROR_HANDLING_RESILIENCE.md

Document ACTUAL error handling:

## Error Type Taxonomy
| Error Type/Enum | Layer | Cases | User-Facing? |
|-----------------|-------|-------|--------------|
| [actual AppError enum] | [layer] | [actual cases] | [Yes/No] |

## Error Propagation Strategy
[Actual: throws? Result<T,E>? Combine Failure? Mixed?]

## Network Failure Handling
[Actual: retry logic? URLSession error handling? timeout?]

## User-Facing Error Presentation
[Actual: Alert? Toast? Inline error? ErrorView component?]

## Offline / Degraded Mode
[Actual: any cache fallback? offline detection? graceful degradation?]

## Crash Prevention Patterns
[Actual: guard usage, optional chaining, precondition/assert patterns]

## Error Handling Gaps
[Honest assessment: what errors are silently ignored? What falls through?]

## Resilience Score
[Honest 1–5 with justification based on actual code]

Rules:
- Show actual error enum cases and handling code in ```swift blocks
- Be brutally honest about gaps
- Output ONLY the final Markdown file content
```

**Save as:** `docs/07_ERROR_HANDLING_RESILIENCE.md`

---

### 8️⃣ PERFORMANCE & OPTIMIZATION PRACTICES

```
Scan the entire [PROJECT_NAME] workspace.

Generate: 08_PERFORMANCE_OPTIMIZATION.md

Identify ACTUAL performance practices:

## Memory Management
| Pattern | Location | Purpose |
|---------|----------|---------|
| [weak self] | [actual file] | [reason] |
| [lazy var] | [actual file] | [what's deferred] |

## Caching Strategies
[Actual: NSCache? custom cache? URLCache? image cache? none?]

## UI Performance
[Actual: lazy loading in lists? cell reuse? onAppear vs task? @ViewBuilder splitting?]

## Image / Media Handling
[Actual: async image loading? downsampling? memory warnings?]

## Database / Persistence Performance
[Actual: fetch request predicates? batch operations? background context?]

## Background Processing
[Actual: Task.detached? Operation? BGTaskScheduler?]

## Build Performance
[Actual: any build optimization (modularization, @_implementationOnly, etc.)?]

## Performance Gaps
[Honest list of missing optimizations found in code review]

## Performance Score
[Honest 1–5 with justification]

Rules:
- Show actual code examples for each optimization found
- State "Not found in codebase" for patterns that are missing
- Output ONLY the final Markdown file content
```

**Save as:** `docs/08_PERFORMANCE_OPTIMIZATION.md`

---

### 9️⃣ TESTING STRATEGY

```
Scan the entire [PROJECT_NAME] workspace, including ALL test targets.

Generate: 09_TESTING_STRATEGY.md

Analyze ACTUAL test code:

## Test Infrastructure
| Test Target | Framework | Test Count (approx) | Coverage Focus |
|-------------|-----------|---------------------|----------------|
| [actual target] | XCTest/Swift Testing | [estimate from file count] | [layer] |

## What Is Tested
[List actual test files and what they test]

## Mocking & DI Strategy
[Actual: protocol mocks? @testable import? property injection? spy objects?]

## Test Quality Assessment
| Aspect | Finding |
|--------|---------|
| Isolation | [Are tests independent?] |
| Determinism | [Random data? Time dependencies?] |
| Coverage Estimate | [Based on test/source file ratio] |
| Naming Convention | [Clear test names?] |

## What Is NOT Tested (and should be)
[Honest gaps with priority: HIGH/MEDIUM/LOW]

## Testing Improvements Roadmap
[Concrete next steps based on actual gaps]

Rules:
- Count actual test files vs source files for coverage estimate
- Be honest about gaps
- Output ONLY the final Markdown file content
```

**Save as:** `docs/09_TESTING_STRATEGY.md`

---

### 🔟 ARCHITECTURE DECISION RECORDS (ADR)

```
Scan [PROJECT_NAME] workspace + all docs generated so far (01–09).

Generate: 10_ARCHITECTURE_DECISION_RECORDS.md

Infer major architectural decisions from ACTUAL codebase.
Generate ADR for each. Format:

---
### ADR-001: [Title — inferred from code]
**Status:** Accepted (Inferred)
**Context:** [What problem required this decision?]
**Decision:** [What was decided? — use actual implementation as evidence]
**Alternatives Considered:**
- Alternative A: [what else could have been done] — why not chosen (inferred)
- Alternative B: [another option] — why not chosen
**Consequences:**
- ✅ Pro: [actual benefit based on code]
- ⚠️ Trade-off: [actual cost observed in code]
---

Generate ADRs for at minimum:
1. Architecture pattern choice (MVVM / Clean / VIPER / etc.)
2. UI framework (SwiftUI vs UIKit vs hybrid)
3. Persistence (SwiftData / Core Data / Realm / UserDefaults / Keychain)
4. Concurrency model (async/await / Combine / both)
5. Navigation approach (NavigationStack / Coordinator / Router)
6. Modularization strategy (monolith / SPM / feature modules)
7. Third-party dependency policy (from actual Package.swift)

Rules:
- Mark ALL ADRs as "(Inferred from code)" — do not present as fact
- Show actual code evidence for each decision
- Output ONLY the final Markdown file content
```

**Save as:** `docs/10_ARCHITECTURE_DECISION_RECORDS.md`

---

### 1️⃣1️⃣ TECHNICAL DEBT & LIMITATIONS

```
Scan [PROJECT_NAME] workspace + docs 01–10.

Generate: 11_TECHNICAL_DEBT_LIMITATIONS.md

TECHNICAL DEBT TABLE from actual code analysis:
| Issue | Type | Severity | Location | Effort to Fix | Suggested Fix |
|-------|------|----------|----------|---------------|---------------|
| [actual code smell] | [Structural/Code/Test/Perf] | High/Med/Low | [actual file] | [S/M/L/XL] | [concrete fix] |

Categories to check:
1. Massive classes (>500 lines) — list actual offenders
2. Missing abstractions — concrete types used where protocols should be
3. Duplicated logic — same patterns repeated in multiple places
4. Missing error handling — silent failures found
5. Hardcoded values — magic strings/numbers
6. Missing test coverage — critical paths with no tests
7. Outdated APIs — deprecated iOS APIs used
8. Mixed architectural patterns — inconsistencies between modules

## Scalability Limitations
[What will break if user base grows 10×? If team grows from 1 to 5?]

## Critical Path Items
[Top 3 things that MUST be fixed before v2.0]

Rules:
- Be BRUTALLY honest — this is internal documentation
- Show actual code examples of each debt item
- Output ONLY the final Markdown file content
```

**Save as:** `docs/11_TECHNICAL_DEBT_LIMITATIONS.md`

---

### 1️⃣2️⃣ LESSONS LEARNED & FUTURE IMPROVEMENTS

```
Scan [PROJECT_NAME] workspace + docs 01–11.

Generate: 12_LESSONS_LEARNED_IMPROVEMENTS.md

## What Was Done Well
[Top 5 architectural/engineering wins — with code evidence]

## What Should Be Different (If Rebuilt Today)
[Top 5 concrete improvements with rationale]

## Decisions That Aged Well
[Which early decisions proved right over time? — inferred from code consistency]

## Decisions That Created Friction
[Which decisions created debt? — based on actual debt found in 11_]

## Architecture Evolution Roadmap
### Version 2.0 (Next 3 months)
[Concrete next steps based on actual state of codebase]
### Version 3.0 (6–12 months)
[Larger strategic improvements]

## Key Lessons for Future Projects
[3–5 universal lessons extracted from this project's architecture]

Rules:
- Ground everything in actual docs (01–11)
- No generic advice — project-specific only
- Output ONLY the final Markdown file content
```

**Save as:** `docs/12_LESSONS_LEARNED_IMPROVEMENTS.md`

---

### 1️⃣3️⃣ FINAL UNIFIED DOCUMENTATION

```
Scan [PROJECT_NAME] workspace + ALL docs (01–12).

Generate: 13_FINAL_UNIFIED_DOCUMENTATION.md

Combine all sections into ONE cohesive technical document.

Final structure:
---
# [PROJECT_NAME] — iOS Architecture Documentation
**Version:** 1.0 | **Date:** [today] | **Source:** Actual code analysis

## Table of Contents
[Auto-numbered, with section links]

[Insert all sections from 01–12, ordered logically:]
1. Project Overview
2. Architecture Overview
3. Module & SPM Documentation
4. Domain Model & DDD
5. Data Flow & State Management
6. Concurrency & Async Model
7. Error Handling & Resilience
8. Performance & Optimization
9. Testing Strategy
10. Architecture Decision Records
11. Technical Debt & Limitations
12. Lessons Learned & Future Improvements
---

Rules:
- Merge, don't duplicate
- Add section dividers (---)
- Consistent H2/H3/H4 hierarchy
- Professional tone throughout
- Output ONLY the final Markdown file content
```

**Save as:** `docs/13_FINAL_UNIFIED_DOCUMENTATION.md`

---

### 1️⃣4️⃣ SECURITY ANALYSIS (NEW in v4.0)

```
Scan the entire [PROJECT_NAME] workspace with a security-focused lens.

Generate: 14_SECURITY_ANALYSIS.md

Audit against OWASP Mobile Top 10 (2024):

| OWASP Category | Status | Evidence | Risk Level | Recommendation |
|----------------|--------|----------|------------|----------------|
| M1: Improper Credential Usage | [Pass/Fail/N/A] | [actual code] | [Critical/High/Med/Low] | [action] |
| M2: Inadequate Supply Chain Security | [Pass/Fail/N/A] | [Package.swift deps] | | |
| M3: Insecure Authentication/Authorization | [Pass/Fail/N/A] | [auth code] | | |
| M4: Insufficient Input/Output Validation | [Pass/Fail/N/A] | [validation code] | | |
| M5: Insecure Communication | [Pass/Fail/N/A] | [ATS config, pinning] | | |
| M6: Inadequate Privacy Controls | [Pass/Fail/N/A] | [data collection] | | |
| M7: Insufficient Binary Protections | [Pass/Fail/N/A] | [entitlements] | | |
| M8: Security Misconfiguration | [Pass/Fail/N/A] | [Info.plist config] | | |
| M9: Insecure Data Storage | [Pass/Fail/N/A] | [UserDefaults vs Keychain] | | |
| M10: Insufficient Cryptography | [Pass/Fail/N/A] | [crypto usage] | | |

## Keychain Usage
[Actual: what's stored in Keychain vs UserDefaults? Correct kSecAttr usage?]

## Network Security
[Actual: ATS settings in Info.plist, certificate pinning, SSL validation]

## Data at Rest
[Actual: sensitive data encryption, file protection attributes]

## Authentication & Session
[Actual: token storage, refresh logic, biometric auth usage]

## Critical Security Findings
[List issues that MUST be fixed before App Store submission]

## Security Score
[Honest 1–5 with OWASP compliance percentage]

Rules:
- Flag ACTUAL issues with file locations
- Don't flag false positives
- Mark "Not applicable" where relevant (e.g., M7 for simulator builds)
- Output ONLY the final Markdown file content
```

**Save as:** `docs/14_SECURITY_ANALYSIS.md`

---

### 1️⃣5️⃣ DEPLOYMENT & CI/CD GUIDE (NEW in v4.0)

```
Scan the entire [PROJECT_NAME] workspace, including:
- .github/ or .gitlab/ (CI config)
- Fastfile / Matchfile (if present)
- .xcode.env / xcconfig files
- scripts/ directory
- Package.swift

Generate: 15_DEPLOYMENT_GUIDE.md

## Build Environments
| Environment | Scheme | Bundle ID | Config | Purpose |
|-------------|--------|-----------|--------|---------|
| [actual scheme] | [from .xcodeproj] | [actual] | [Debug/Release/etc.] | |

## CI/CD Pipeline
[Actual: GitHub Actions? Fastlane? Xcode Cloud? Manual?]
[If found: document actual pipeline stages]
[If not found: document manual build steps]

## Build Requirements
- Xcode version: [from .xcode-version or project settings]
- Swift version: [from Package.swift]
- iOS Deployment Target: [from project settings]
- Dependencies: [from Package.swift / Podfile]
- Required Environment Variables: [from CI config or scripts]

## Setup from Scratch (Step-by-Step)
1. [Actual step to clone and setup]
2. [Actual dependency installation]
3. [Actual build command]
4. Run on simulator: [actual scheme/target]
5. Run tests: [actual test command]

## App Store Submission Checklist
Based on actual project configuration:
- [ ] Bundle ID configured: [actual ID]
- [ ] Signing: [manual/automatic]
- [ ] Required capabilities: [from entitlements]
- [ ] Privacy descriptions: [from Info.plist]

Rules:
- Base on ACTUAL project configuration
- If no CI/CD found: document manual process
- Output ONLY the final Markdown file content
```

**Save as:** `docs/15_DEPLOYMENT_GUIDE.md`

---

### 1️⃣6️⃣ DEVELOPER ONBOARDING GUIDE (NEW in v4.0)

```
Scan the entire [PROJECT_NAME] workspace + docs 01–15.

Generate: 16_DEVELOPER_ONBOARDING.md

Write this as if explaining the project to a new Senior iOS Developer joining the team.

## Project at a Glance
[3 sentences: what it does, what architecture it uses, what's the current state]

## Prerequisites
[List actual tools/accounts needed from build analysis]

## Getting Started (Day 1)
```bash
# Step 1: Clone
[actual command if derivable]

# Step 2: Install dependencies
[actual: swift package resolve, pod install, etc.]

# Step 3: Open in Xcode
[actual scheme to use]

# Step 4: Run
[target simulator, any env vars needed]
```

## Project Structure Map
[Visual ASCII tree of actual project structure]
[With 1-sentence explanation per major folder]

## Key Concepts to Understand First
[Top 5 architecture concepts specific to THIS project that a new dev must understand]

## How to Add a New Feature
[Actual step-by-step workflow based on existing feature pattern]
1. Create [actual layer files based on existing patterns]
2. Register in [actual DI container]
3. Add [actual navigation route]
4. Write tests for [actual test pattern]

## Common Pitfalls
[Top 5 mistakes a new dev would make — based on technical debt analysis]

## Where Things Are
| I need to change... | I should look in... |
|---------------------|---------------------|
| [actual concern]    | [actual file/folder] |

Rules:
- Written for a developer who hasn't seen this codebase
- All paths and commands must be ACTUAL from workspace
- Output ONLY the final Markdown file content
```

**Save as:** `docs/16_DEVELOPER_ONBOARDING.md`

---

## C. MERMAID DIAGRAMS (Auto-Generated from Source)

---

### Diagram 1: High-Level Clean Architecture

```
Scan [PROJECT_NAME] workspace + 02_ARCHITECTURE_OVERVIEW.md.

Generate: diagrams/diagram_01_clean_architecture.md

Create a Mermaid graph using ACTUAL class/protocol names:

```mermaid
graph TB
    subgraph Presentation["Presentation Layer"]
        direction TB
        [Actual View names]
        [Actual ViewModel names]
    end

    subgraph Domain["Domain Layer"]
        direction TB
        [Actual UseCase names]
        [Actual Entity names]
        [Actual Repository Protocol names]
    end

    subgraph Data["Data Layer"]
        direction TB
        [Actual Repository Implementation names]
        [Actual API Client names]
        [Actual DataSource names]
    end

    subgraph Infrastructure["Infrastructure Layer"]
        [Actual DI container]
        [Actual Router/AppRoute]
        [Actual AppError]
    end

    Presentation --> Domain
    Data --> Domain
    [Show actual dependency arrows]
```

Rules: ACTUAL names only. Output ONLY the Mermaid code block in a .md file.
```

**Save as:** `diagrams/diagram_01_clean_architecture.md`

---

### Diagram 2: Module / Package Dependencies

```
Scan [PROJECT_NAME] workspace + 03_MODULE_SPM_DOCUMENTATION.md.

Generate: diagrams/diagram_02_module_dependencies.md

Create a Mermaid LR graph of ACTUAL modules:

```mermaid
graph LR
    [Actual module names as nodes]
    [Show actual dependencies as arrows]
    style [ExternalDep] fill:#f9f9f9
```

If no SPM modules: create folder-based architecture diagram instead.
Output ONLY the Mermaid code block in a .md file.
```

**Save as:** `diagrams/diagram_02_module_dependencies.md`

---

### Diagram 3: Data Flow Sequence

```
Scan [PROJECT_NAME] workspace + 05_DATA_FLOW_STATE_MANAGEMENT.md.

Generate: diagrams/diagram_03_data_flow_sequence.md

Create a Mermaid sequenceDiagram from ACTUAL flow:

```mermaid
sequenceDiagram
    actor User
    participant [Actual View]
    participant [Actual ViewModel]
    participant [Actual UseCase]
    participant [Actual Repository]
    participant [Actual API / DB]

    User->>+[View]: [actual action]
    [View]->>+[ViewModel]: [actual method]
    [ViewModel]->>+[UseCase]: [actual call]
    [UseCase]->>+[Repository]: [actual call]
    [Repository]->>+[API]: [actual request]
    [API]-->>-[Repository]: [actual response]
    [Repository]-->>-[UseCase]: [actual model]
    [UseCase]-->>-[ViewModel]: [actual result]
    [ViewModel]-->>-[View]: [state update]
```

Output ONLY the Mermaid code block in a .md file.
```

**Save as:** `diagrams/diagram_03_data_flow_sequence.md`

---

### Diagram 4: State Machine (NEW in v4.0)

```
Scan [PROJECT_NAME] workspace + 05_DATA_FLOW_STATE_MANAGEMENT.md.

Generate: diagrams/diagram_04_state_machines.md

For each major ViewState or entity state machine found in actual code, create:

```mermaid
stateDiagram-v2
    [*] --> [actual initial state]
    [Actual state 1] --> [Actual state 2]: [actual trigger]
    [Actual state 2] --> [Actual state 3]: [actual trigger]
    [Actual state 2] --> [Actual error state]: [actual error condition]
    [Actual state 3] --> [*]: [terminal]
```

If ViewState<T> pattern is used:
```mermaid
stateDiagram-v2
    [*] --> idle
    idle --> loading: trigger action
    loading --> success: response received
    loading --> error: failure
    error --> loading: retry
    success --> loading: refresh
```

Rules: Use actual state names and transitions from code.
Output ONLY the Mermaid code blocks in a .md file.
```

**Save as:** `diagrams/diagram_04_state_machines.md`

---

### Diagram 5: Error Flow (NEW in v4.0)

```
Scan [PROJECT_NAME] workspace + 07_ERROR_HANDLING_RESILIENCE.md + 14_SECURITY_ANALYSIS.md.

Generate: diagrams/diagram_05_error_flow.md

Create a Mermaid flowchart showing actual error propagation:

```mermaid
graph TD
    A[API Call] --> B{Success?}
    B -- Yes --> C[Map to Domain Model]
    B -- No --> D[Actual error handler]
    D --> E{Error Type?}
    E -- Network --> F[Actual network error handling]
    E -- Auth --> G[Actual auth error handling]
    E -- [Actual custom error] --> H[Actual handling]
    F --> I{Retry?}
    I -- Yes --> A
    I -- No --> J[Show actual error UI]
```

Rules: Use ACTUAL error types from AppError enum. Show actual handling code.
Output ONLY the Mermaid code blocks in a .md file.
```

**Save as:** `diagrams/diagram_05_error_flow.md`

---

## D. PORTFOLIO & CAREER ASSETS (Run Last)

---

### 🎯 D1: Interview Controller (Architect Level)

```
Scan [PROJECT_NAME] workspace + ALL docs (01–16) + ALL diagrams.

Generate: portfolio/INTERVIEW_CONTROLLER_ARCHITECT.md

## 1. Visual Assets for Interview (Paste-Ready Diagrams)
[Insert all 5 Mermaid diagrams from C section]

## 2. 6-Step Architect Storytelling Script (5-minute spoken version)

### Step 1 — Context (15 sec)
"This is [PROJECT_NAME], a [type from 01] iOS app that [purpose from 01].
The core challenge was [actual challenge from 02 or 11]."

### Step 2 — Constraints (15 sec)
"My constraints: [iOS target from 01], [team context], [technical constraints from ADRs]."

### Step 3 — Decisions (60 sec)
"I chose [architecture from 02] because [reasoning from ADR-001].
Key decisions:
- [ADR-001 decision — use actual names]
- [ADR-002 decision — use actual names]
- [ADR-003 decision — use actual names]"

### Step 4 — Trade-offs (30 sec)
"This meant accepting [actual trade-offs from ADRs and 11].
Concrete example: [most impactful trade-off from actual code]."

### Step 5 — Results (45 sec)
"Outcomes: [testing from 09], [modularity from 03], [performance from 08]."

### Step 6 — Evolution (30 sec)
"If I rebuilt today: [top 3 improvements from 12]."

## 3. Deep-Dive Q&A (20 Questions — Senior/Principal Level)

### Architecture Questions
**Q1: "Walk me through your architecture."**
A: [2-min answer from 02, using actual layer names]

**Q2: "How does data flow from user tap to network and back?"**
A: [From 05, using actual class names]

**Q3: "How did you enforce layer boundaries?"**
A: [From 02 and ADRs — actual mechanism: protocols, DI, access control]

**Q4: "What would break first if this app had to support 10 teams?"**
A: [From 11 TECHNICAL DEBT, honest answer]

**Q5: "Show me the domain layer. Why is it isolated?"**
A: [From 04, actual entities/use cases/protocols]

### Concurrency Questions
**Q6: "How do you handle concurrency?"**
A: [From 06, actual patterns and justification]

**Q7: "How do you prevent data races in your ViewModels?"**
A: [From 06, actual @MainActor usage]

**Q8: "What's the difference between Task and Task.detached in your codebase?"**
A: [From 06, actual usage examples]

### Testing Questions
**Q9: "What's your testing strategy?"**
A: [From 09, actual test targets and approach]

**Q10: "How do you mock network calls?"**
A: [From 09, actual mock implementation approach]

**Q11: "What would you add to the test suite given more time?"**
A: [From 09 gaps + 12 improvements]

### Technical Decision Questions
**Q12: "Why SwiftData over Core Data?"** (or vice versa — use actual choice)
A: [From ADRs, actual reasoning]

**Q13: "Why did you choose [actual architecture]? What alternatives did you consider?"**
A: [From ADR-001]

**Q14: "If you were to extract one module as a reusable library, which one?"**
A: [From 03, actual assessment]

### Problem-Solving Questions
**Q15: "Tell me about a technical challenge you faced."**
A (STAR): [From 11, using actual challenge with specific resolution]

**Q16: "What's the biggest technical debt in this project?"**
A: [From 11, honest top 3]

**Q17: "How did you handle error scenarios throughout the app?"**
A: [From 07, actual error flow]

### Security & Performance Questions
**Q18: "How did you handle sensitive data like tokens and credentials?"**
A: [From 14, actual Keychain/security implementation]

**Q19: "What performance optimizations did you make?"**
A: [From 08, actual optimizations with locations]

**Q20: "What would you do differently if you rebuilt this from scratch?"**
A: [From 12, top 3 improvements with rationale]

---
RULES:
- All answers must use ACTUAL class names, file names, patterns from code
- Storytelling script must be natural — spoken, not read
- Do NOT invent achievements or metrics
- Output ONLY the final Markdown file content
```

**Save as:** `portfolio/INTERVIEW_CONTROLLER_ARCHITECT.md`

---

### 📄 D2: Portfolio Public Case Study

```
Scan [PROJECT_NAME] workspace + docs 01–16.

Generate: portfolio/PORTFOLIO_PUBLIC.md

Public-facing case study for: GitHub README, personal website, consulting portfolio.

# [PROJECT_NAME]

**Type:** [actual app type from 01]
**Role:** [inferred role or "iOS Architect / Lead Developer"]
**Stack:** [actual tech stack from 01]

## Overview
[2–3 sentences: what, who, why — from 01]

## Challenges
[3–4 actual challenges from 02, 11, or inferred from code complexity]

## Architecture
[1 paragraph on actual architecture + embed diagram_01_clean_architecture]

## Key Decisions
[Top 4 ADRs in 2-sentence format: Decision → Impact]

## Technical Highlights
[Concurrency from 06, Security from 14, Performance from 08 — 3 bullets each]

## Outcomes
[Testability from 09, Modularity from 03, Performance from 08]

## Lessons Learned
[Top 3 from 12 — concrete, project-specific]

## Technologies
[Complete tech table from 01 + 02]

RULES:
- Under 700 words
- No code snippets
- No marketing buzzwords
- No invented metrics
- Output ONLY the final Markdown file content
```

**Save as:** `portfolio/PORTFOLIO_PUBLIC.md`

---

### 📝 D3: CV — Architect Mindset

```
Scan [PROJECT_NAME] workspace + docs 01–16.

Generate: portfolio/CV_ARCHITECT_MINDSET.md

3–5 CV bullets for Senior/Architect level resume.

## [PROJECT_NAME] — [Role] | [Duration]

**Scope:** [1 line from 01]

**Key Contributions:**
- [Bullet 1: Architecture decision → Action → Measurable impact — from ADRs]
- [Bullet 2: Technical innovation → Implementation → Concrete result — from 06 or 08]
- [Bullet 3: Modularity/Scalability → Approach → Benefit — from 03]
- [Bullet 4: Security/Quality → What was done → Why it matters — from 14 or 09]
- [Bullet 5 (optional): Notable problem solved → How → Outcome — from 11 or 12]

**Key Lesson:** [1 sentence from 12 — universal insight]

STRUCTURE: Each bullet = DECISION → ACTION → IMPACT
NO technology dumping. NO feature listing. Decision-impact only.

RULES:
- If no metrics: use qualitative outcomes (improved, enabled, reduced)
- Max 2 lines per bullet
- Output ONLY the final Markdown file content
```

**Save as:** `portfolio/CV_ARCHITECT_MINDSET.md`

---

### 💼 D4: LinkedIn Experience + Post

```
Scan [PROJECT_NAME] workspace + docs 01–16.

Generate: portfolio/LINKEDIN_EXPERIENCE_and_POST.md

## SECTION 1: LinkedIn Experience Entry

**[PROJECT_NAME] — [Role]**
[Duration]

[2-3 sentences from actual project — what, architecture, outcome]

Achievements:
• [Actual architectural achievement]
• [Actual technical innovation]
• [Actual quality/security win]

Technologies: [actual stack from 01]

---

## SECTION 2: LinkedIn Post (Story Format)

🚀 Just shipped [PROJECT_NAME] — here's the architecture decision I'd make differently

**The Challenge:** [Actual challenge from 11 — 2 sentences]

**The Approach:** [Actual 2–3 key ADRs — 3 sentences]

**The Lessons:** [Top 3 from 12 — one per line]

**The Honest Trade-off:** [Biggest trade-off from ADRs — 2 sentences]

If you're building [similar problem domain]:
- [Actual tip 1 from lessons]
- [Actual tip 2 from lessons]
- [Actual tip 3 from lessons]

What's your experience with [actual technology]? Drop it in the comments.

RULES:
- ONE emoji (title only)
- No buzzwords
- Under 300 words for post
- Authentic, peer-to-peer tone
- Output ONLY the final Markdown file content
```

**Save as:** `portfolio/LINKEDIN_EXPERIENCE_and_POST.md`

---

### 🏪 D5: App Store Case Study (NEW in v4.0)

```
Scan [PROJECT_NAME] workspace + docs 01–16.

Generate: portfolio/APP_STORE_CASE_STUDY.md

## App Store Listing Foundation

**App Name:** [Inferred from project name]
**Subtitle (30 chars max):** [Inferred from app purpose]

**Description (First 3 lines — critical for App Store):**
[3 punchy lines focusing on USER VALUE — from 01]

**Keywords (100 chars max):**
[Inferred from app domain, features, and user base]

## App Store Connect Checklist
Based on actual project configuration:

| Item | Status | Notes |
|------|--------|-------|
| Bundle ID set | [from project] | [actual ID] |
| Privacy policy URL needed | [from data collection in 14] | Required if any data collected |
| App privacy labels | [from 14 security analysis] | |
| Required device capabilities | [from entitlements] | |
| Supported orientations | [from Info.plist] | |
| Background modes | [from capabilities] | |

## Privacy Nutrition Labels
Based on 14_SECURITY_ANALYSIS.md:
[List actual data collected, purpose, linked to user?]

## App Review Notes
[Potential App Review issues found — login credentials needed? Special entitlements?]

RULES:
- All info from actual project analysis
- Subtitle must be compelling AND accurate
- Output ONLY the final Markdown file content
```

**Save as:** `portfolio/APP_STORE_CASE_STUDY.md`

---

## 📂 COMPLETE FILE STRUCTURE (After All Prompts)

```
[PROJECT_NAME]-Docs/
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
│   ├── 14_SECURITY_ANALYSIS.md           ← NEW v4.0
│   ├── 15_DEPLOYMENT_GUIDE.md            ← NEW v4.0
│   └── 16_DEVELOPER_ONBOARDING.md        ← NEW v4.0
├── diagrams/
│   ├── diagram_01_clean_architecture.md
│   ├── diagram_02_module_dependencies.md
│   ├── diagram_03_data_flow_sequence.md
│   ├── diagram_04_state_machines.md      ← NEW v4.0
│   └── diagram_05_error_flow.md          ← NEW v4.0
└── portfolio/
    ├── INTERVIEW_CONTROLLER_ARCHITECT.md  ← Extended to 20 Q&A
    ├── PORTFOLIO_PUBLIC.md
    ├── CV_ARCHITECT_MINDSET.md
    ├── LINKEDIN_EXPERIENCE_and_POST.md
    └── APP_STORE_CASE_STUDY.md            ← NEW v4.0

Total: 27 documents (was 17 in v3.0)
```

---

## ✅ SUCCESS CHECKLIST

- [ ] Global System Prompt set in AI context
- [ ] Docs 01–16 generated and saved
- [ ] All 5 Mermaid diagrams created
- [ ] Interview Controller with 20 Q&A ready
- [ ] Portfolio case study complete
- [ ] CV bullets extracted (3–5 bullets)
- [ ] LinkedIn experience + post ready
- [ ] App Store case study prepared
- [ ] All content verified against actual source code
- [ ] Zero invented metrics or features
- [ ] Ready to share with recruiters/clients

---

## 🎯 VS CODE / CLAUDE CODE TIPS

1. **Use "Scan the entire workspace"** — never "look at this file"
2. **Run in order** — each prompt builds on previous
3. **Verify before proceeding** — if AI invents, stop and re-run with reminder
4. **Commit after each file** — `git add docs/ && git commit -m "docs: 01_PROJECT_OVERVIEW"`
5. **For Claude Code**: Use `/docs` command (see integration guide below)

---

**Version:** 4.0 ULTIMATE  
**Compatible with:** ios-framework-v24.8-OPTIMAL `/docs` command  
**License:** Free for professional use
