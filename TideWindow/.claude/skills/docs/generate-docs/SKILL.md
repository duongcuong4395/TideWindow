---
name: generate-docs
description: Generate a complete professional documentation suite from finished Swift source code — 8-23 Markdown files plus Mermaid diagrams and career materials (CV, interview prep, LinkedIn, portfolio). Use at Phase 11, for the /docs command's LITE/STANDARD/ENTERPRISE tiers, or when preparing a finished app for a portfolio, job application, or team handoff. Requires working code; never run against an unfinished build.
---

<!-- v25.2: this file had NO frontmatter at all — no `---`, no `name:`, no
     `description:`. Claude Code discovers skills by reading the description
     frontmatter, so this skill (and its sibling generate-project-docs) was
     undiscoverable: it could not be matched to a task, could not be listed,
     and could not be preloaded via a subagent's `skills:` field. It was
     reachable only because docs-generator.md says "Read
     skills/docs/generate-docs/SKILL.md completely" — a ~15k-token single-shot
     read of the largest file in the repo, with no progressive disclosure.
     Both were nonetheless counted in the "83 skills" claim and registered in
     settings.json. Neither the v24.4, v24.6, v24.9, v25.0 nor v25.1 audit
     caught it, because every check counted SKILL.md FILES, never validated
     their frontmatter. scripts/gate-selfaudit.sh section 7 now does. -->

# SKILL: Generate Documentation Suite from Source Code
# Version: 5.0 — Claude Code ULTIMATE Edition
# Integrated with: iOS Framework v26.7
# Purpose: Generate 8–23 professional Markdown files from finished Swift source code
# Output: Technical docs + Mermaid diagrams + Career materials (CV, Interview, LinkedIn, Portfolio)
#
# ════════════════════════════════════════════════════════════════════════
# READING INSTRUCTIONS: Read this ENTIRE file before generating ANY file.
# The prompts are numbered — follow them in ORDER.
# ════════════════════════════════════════════════════════════════════════

---

## TIER GUIDE

| Tier       | Files | Time   | When to Use                                  |
|------------|-------|--------|----------------------------------------------|
| LITE       | 8     | 3–4h   | Small projects, MVPs, side projects (<2K LOC)|
| STANDARD   | 17    | 8–10h  | Production apps, job portfolio (2–10K LOC)   |
| ENTERPRISE | 23    | 10–12h | Complex apps, client handoffs (>10K LOC)     |

**LITE files**: 01, 02, 04, 08, 12 + 1 diagram + INTERVIEW + CV
**STANDARD files**: 01–13 + 3 diagrams + 4 career files
**ENTERPRISE files**: All STANDARD + 14–19 + CHANGELOG

---

## GLOBAL QUALITY RULES (Apply to EVERY file)

### 🚨 RULE 1 — Evidence-Only (Anti-Hallucination)
Every technical claim must be traceable to an actual file or class.
- ✅ "Uses MVVM: 12 ViewModels in `/Presentation/ViewModels/` including `LoginViewModel.swift`"
- ❌ "This app follows Clean Architecture principles" (without folder evidence)
- **If you cannot cite a file → write "NOT IMPLEMENTED" or omit the claim**

### 🚨 RULE 2 — Workspace Scan (Not Single File)
Before EACH file: scan the ENTIRE workspace.
```bash
find . -name "*.swift" -not -path "*/build/*" -not -path "*/.build/*" -not -path "*/Pods/*" | head -50
```

### 🚨 RULE 3 — Output Format
- Output ONLY the Markdown content (no preamble, no postamble)
- Start directly with `# Title`
- Use ```swift for all code blocks
- No marketing buzzwords

### 🚨 RULE 4 — Quality Gate (Run After Each File)
Before committing, verify:
- [ ] Every claim cites an actual file name or class?
- [ ] Zero invented metrics?
- [ ] Zero marketing language?
- [ ] Privacy check: no real company names, API keys, user data?

### 🚨 RULE 5 — Honest Architecture Assessment
If the code has problems, SAY SO. Being honest IS professional.
- "No clear layer separation found — ViewModels directly import networking code"
- "Test coverage is minimal — only 3 test files found"

---

## GLOBAL SYSTEM PROMPT (Set Once — Applies to All Files)

Copy this into your AI chat context at the start of each session:

```
You are a Senior iOS Software Architect with 12+ years of experience in Swift, SwiftUI, UIKit, and production iOS systems.

YOUR MISSION: Generate PROFESSIONAL, PRODUCTION-READY documentation for this iOS project.
Suitable for Senior/Lead Engineer hiring portfolios, client deliverables, and team knowledge bases.

EXPERTISE: Clean Architecture, MVVM, VIPER, TCA, SwiftUI, Combine, async/await, SPM, CoreData, SwiftData, Security, Testing, Performance, Accessibility.

CRITICAL RULES:
1. BASE ONLY on ACTUAL source code — scan entire workspace
2. NEVER invent: metrics, features, architecture patterns not present
3. OUTPUT ONLY final Markdown — no preamble/postamble
4. USE precise technical language — no buzzwords
5. CITE actual file/class names for every claim
6. If something doesn't exist → write "NOT IMPLEMENTED"
7. Be CRITICALLY HONEST — identify real problems

AUDIENCE: Senior iOS Developer, CTO, Architect — they WILL verify your claims against code.

Confirm understanding: "Ready to generate documentation for [PROJECT_NAME]. Analysis will be 100% evidence-based."
```

---

## ════════════════════════════════════════════════
## SECTION A: TECHNICAL FILES (01–13)
## ════════════════════════════════════════════════

---

### FILE 01 — PROJECT OVERVIEW
**Output**: `docs/01_PROJECT_OVERVIEW.md`
**Time**: 5–8 min

```
Scan the entire workspace. Generate: 01_PROJECT_OVERVIEW.md

STRUCTURE:

## Project Overview

### 1. Project Purpose
[What problem does this app solve? Infer from app logic, feature names, screen names.]

### 2. Application Type
[Consumer App / Enterprise App / SDK / Demo — based on code structure and screens]

### 3. Platform & Requirements
- **Platform**: iOS [version from .xcodeproj/project.pbxproj]
- **Devices**: [iPhone / iPad / Universal — from project settings or screen layouts]
- **Minimum Deployment**: iOS [X.Y from project settings]
- **Language**: Swift [version from Package.swift or project settings]

### 4. High-Level Architecture
**Pattern**: [MVVM / Clean Architecture / VIPER / MVC / TCA / No Clear Pattern]
**Evidence**:
- Presentation Layer: [list actual folders: Views/, ViewModels/, etc.]
- Business Logic: [list actual folders: UseCases/, Services/, Interactors/, etc.]
- Data Layer: [list actual folders: Repositories/, Network/, DataSources/, etc.]

### 5. Core Technologies

| Category | Technology | Evidence |
|----------|-----------|---------|
| UI Framework | [SwiftUI / UIKit / Hybrid] | [Example file] |
| Async | [async/await / Combine / callbacks / mix] | [Example file] |
| Networking | [URLSession / Alamofire / Custom] | [Actual file name] |
| Persistence | [CoreData / SwiftData / Realm / UserDefaults / None] | [Actual file name] |
| DI | [Manual init / Swinject / Needle / None] | [Actual class] |
| Testing | [XCTest / Quick+Nimble / None] | [Test folder] |
| Modularization | [SPM / CocoaPods / Monolithic] | [Package.swift or Podfile] |

### 6. Project Structure
```
[PROJECT_NAME]/
├── [list actual top-level folders exactly as they are]
│   ├── [subfolder]
│   └── ...
Tests/
└── [test folders if exist]
```

### 7. Observable Scale Metrics
- **Swift Files**: [exact count from: find . -name "*.swift" | wc -l]
- **Lines of Code**: [from: find . -name "*.swift" | xargs wc -l | tail -1]
- **Test Files**: [exact count]
- **Modules/Packages**: [count from Package.swift targets or "1 (monolithic)"]
- **Third-party Dependencies**: [list from Podfile.lock or Package.resolved]

### 8. Key Features (Code-Observable Only)
List 3–6 features you can directly observe in the codebase:
Format: `FeatureName` — [ScreenName.swift, ServiceName.swift]

❌ DO NOT list features that are not implemented in code.

VALIDATION BEFORE OUTPUT:
- Did I scan the entire workspace? [YES — list count of files scanned]
- Can I cite a file for every technology? [YES]
- Did I avoid inventing features? [YES]

RULES: Output ONLY Markdown. Length: 400–600 words. No preamble.
```

---

### FILE 02 — ARCHITECTURE OVERVIEW
**Output**: `docs/02_ARCHITECTURE_OVERVIEW.md`
**Time**: 8–12 min

```
Scan the entire workspace. Generate: 02_ARCHITECTURE_OVERVIEW.md

STRUCTURE:

## Architecture Overview

### 1. Architecture Pattern Identification

**Detected Pattern**: [Clean Architecture / MVVM / VIPER / MVC / TCA / Hybrid / No Clear Pattern]

**Evidence**:
```
[PROJECT_ROOT]/
├── [actual layer folders — list them all]
```

**Confidence**: [High / Medium / Low]
- High: consistent pattern across all modules
- Medium: pattern present but inconsistencies exist
- Low: mixed patterns or no clear separation

**If No Clear Pattern Found**: State honestly — "No formal architecture pattern detected. Business logic mixed with presentation in [list files]."

### 2. Layer Breakdown

#### Presentation Layer
- **Location**: [actual folder path]
- **Components**: [N] Views in [folder], [N] ViewModels in [folder]
- **Key files**: [list 3–5 real files]
- **Responsibilities observed**: [what this layer actually does]
- **State management**: [@Observable / @ObservableObject / @State / Combine / None detected]

#### Domain / Business Logic Layer
- **Location**: [actual folder path OR "Not separated — logic in ViewModels/Services"]
- **Use Cases / Interactors**: [count and examples OR "Not found"]
- **Domain Entities**: [list actual model files]
- **Business Rules**: [where implemented — ViewModels? Dedicated service files?]

#### Data Layer
- **Location**: [actual folder path]
- **Repositories**: [count and examples OR "Not found — direct API calls from ViewModels"]
- **Network layer**: [actual file names: APIClient.swift, NetworkManager.swift, etc.]
- **Local persistence**: [CoreDataStack.swift, RealmManager.swift, etc. OR "None found"]
- **DTOs/Response Models**: [list if found]

#### Infrastructure / Supporting Layer
- **DI Container**: [actual file name OR "Manual init injection / No DI found"]
- **Utilities**: [helpers, extensions — list actual folders]
- **Config**: [AppConfig.swift, Environment.swift, etc.]

### 3. Dependency Direction

```
[Layer 1] ──depends on──> [Layer 2] ──depends on──> [Layer 3]
```

**Clean Architecture Compliance**: [Yes / Partial / No]
**Issues observed** (if any):
- [e.g., "Presentation directly imports Networking — violates dependency rule"]
- [e.g., "No protocol abstraction on repositories — tight coupling"]

### 4. Module Communication Patterns

| Pattern | Usage | Evidence |
|---------|-------|---------|
| Protocol abstraction | [Yes/No] | [Example protocol file] |
| Delegation | [Frequency] | [Example] |
| Combine/Publishers | [Yes/No] | [Example] |
| async/await | [Yes/No] | [Example] |
| NotificationCenter | [Yes/No] | [Example] |
| Closures | [Frequency] | [Example] |

**Representative code snippet** (from actual codebase):
```swift
// [Paste REAL protocol or ViewModel init from the workspace]
```

### 5. Strengths & Weaknesses (Honest Assessment)

**What works well:**
- [Based on actual code patterns — e.g., "Protocol abstraction consistently applied to all services"]

**What needs work:**
- [Real issues — e.g., "ViewModels directly instantiate concrete networking classes"]
- [Real issues — e.g., "No UseCase layer — business logic scattered across ViewModels"]

### 6. Architecture Diagram
See: `docs/diagrams/diagram_clean_architecture.md`

RULES: Output ONLY Markdown. Length: 600–900 words. Cite ACTUAL folder/file names throughout. If architecture is messy, say so.
```

---

### FILE 03 — MODULE & SPM DOCUMENTATION
**Output**: `docs/03_MODULE_SPM_DOCUMENTATION.md`
**Time**: 8–12 min

```
Scan Package.swift, Podfile, all .xcworkspace and module folder structures.
Generate: 03_MODULE_SPM_DOCUMENTATION.md

STRUCTURE:

## Module & Dependency Documentation

### 1. Modularization Strategy

**Approach**: [SPM Multi-package / CocoaPods / Monolithic / Hybrid]
**Evidence**: [Package.swift targets / Podfile / folder structure]

If no modularization found:
"Project is monolithic — all code in single [AppName] target. SPM modularization not implemented."

### 2. Module / Package Inventory (if modular)

| Module | Responsibility | Public API | Dependencies | Reusability |
|--------|---------------|------------|--------------|-------------|
| [Actual module name] | [What it does] | [Key protocols/classes exposed] | [What it imports] | [Project-specific / Reusable] |
[Repeat for each actual SPM target or logical module]

If not modular: skip this section and state "No formal modules — see Section 4 for logical groupings."

### 3. Third-Party Dependencies

| Dependency | Version | Purpose | Integration | Justification |
|-----------|---------|---------|-------------|---------------|
| [Actual dep from Podfile.lock or Package.resolved] | [version] | [what it does] | [SPM/Pods] | [why it's used] |

If no dependencies: "No third-party dependencies — fully native implementation."

### 4. Logical Code Organization (for monolithic projects)

Even without SPM modules, analyze folder-level separation:

| Folder | Responsibility | Key Files |
|--------|---------------|-----------|
| [Actual folder] | [What it contains] | [2–3 key files] |

### 5. Build Configuration

From project.pbxproj or Package.swift:
- **Targets**: [list actual targets: App, Tests, Widget, Extension, etc.]
- **Schemes**: [list schemes if observable]
- **Build flags**: [any custom flags in build settings]
- **Swift version**: [from Package.swift or project settings]

### 6. Dependency Graph (Text Representation)

```
[AppTarget]
├── depends on: [Module1], [Module2]
│   ├── [Module1] → [Third-party]
│   └── [Module2] → [Third-party]
└── depends on: [Third-party]
```

RULES: Output ONLY Markdown. Base entirely on Package.swift, Podfile.lock, Package.resolved.
```

---

### FILE 04 — DOMAIN MODEL & DDD
**Output**: `docs/04_DOMAIN_MODEL_DDD.md`
**Time**: 10–15 min

```
Scan all model files, entity files, value objects, enums in the workspace.
Look in: Models/, Domain/, Entities/, Core/ folders.
Generate: 04_DOMAIN_MODEL_DDD.md

STRUCTURE:

## Domain Model & Business Logic

### 1. Core Entities

For each major entity found in source code:

#### [EntityName] (from [actual file path])
```swift
// Actual struct/class definition (simplified)
struct [EntityName] {
    let id: [Type]
    var [field]: [Type]
    // ... key fields only
}
```
- **Identity**: [id field or "Value object — no identity"]
- **Relationships**: [describes connections to other entities]
- **Invariants**: [rules that must always be true based on validation code]
- **DDD Classification**: [Entity / Value Object / Aggregate Root / Domain Event]

### 2. Value Objects

List value types (structs, enums) that represent domain concepts:
| Value Object | File | Purpose | Key Properties |
|-------------|------|---------|----------------|
| [Actual type] | [file] | [what it represents] | [key fields] |

### 3. Domain Services / Use Cases

| Service/UseCase | File | Responsibility | Dependencies |
|-----------------|------|---------------|--------------|
| [Actual class name] | [file] | [what it does] | [protocols/repos it uses] |

If no use cases found:
"No dedicated UseCase layer found. Business logic implemented in ViewModels:
- [ViewModel1.swift] handles [what business logic]
- [ViewModel2.swift] handles [what business logic]"

### 4. Repository Interfaces (Protocols)

```swift
// [Actual protocol from codebase — paste real code]
protocol [RepositoryName] {
    func fetch[Something]() async throws -> [Type]
    // actual methods
}
```

If no repository protocols: "No Repository pattern — direct data access from ViewModels via [NetworkManager/APIClient]"

### 5. Domain Events / Notifications

List any notification names, publisher events, or domain events:
| Event | Type | Published By | Consumed By |
|-------|------|-------------|-------------|
| [Actual NotificationCenter name or Combine subject] | [Notification/Publisher] | [file] | [file] |

### 6. Business Rules Observable in Code

List actual validation or business rules found in code:
- "[Rule description]" — implemented in [FileName.swift:lineApprox]

### 7. Data Flow Summary

```
[User Action] → [ViewModel] → [UseCase/Service] → [Repository] → [Network/DB]
                              ↑                    ↑
                      [Protocol boundary]   [Protocol boundary]
```
Adapt diagram to actual architecture found.

RULES: Output ONLY Markdown. Base entirely on actual Swift types found in workspace.
```

---

### FILE 05 — DATA FLOW & STATE MANAGEMENT
**Output**: `docs/05_DATA_FLOW_STATE_MANAGEMENT.md`
**Time**: 10–12 min

```
Scan ViewModel files, @State/@Observable usage, Combine subscriptions, async/await patterns.
Generate: 05_DATA_FLOW_STATE_MANAGEMENT.md

STRUCTURE:

## Data Flow & State Management

### 1. State Management Approach

**Primary mechanism**: [@Observable (Swift 5.9+) / @ObservableObject+Combine / @State/@Binding / Redux/TCA / Custom / Mix]
**Evidence**: [list files using each mechanism]

### 2. ViewState Pattern (if detected)

Check for ViewState<T> or similar pattern:
```swift
// Paste actual ViewState enum if found, otherwise state "Not found"
enum ViewState<T> {
    case idle
    case loading
    case loaded(T)
    case empty
    case error(AppError)
}
```
**Used in**: [list ViewModels that use this pattern OR "Not found"]

### 3. Data Flow per Key Screen

For each major screen/feature, trace the complete data flow:

#### [ScreenName] (from [ScreenView.swift] + [ScreenViewModel.swift])

```
User taps [action]
    → [ViewModel method]()
    → [UseCase/Service].execute()
    → [Repository/APIClient].fetch()
    → Decode [ResponseModel] → map to [DomainModel]
    → Update @Observable state / ViewState
    → View re-renders [specific components]
```

Paste actual code showing the flow:
```swift
// From [ViewModel file] — actual implementation
func load[Something]() async {
    // actual code
}
```

### 4. Unidirectional vs Bidirectional Binding

| Pattern | Usage Count | Example |
|---------|-------------|---------|
| @State (local) | [N] | [file] |
| @Binding (parent→child) | [N] | [file] |
| @Environment | [N] | [file] |
| ViewModel.published → View | [N] | [file] |
| Two-way TextField binding | [N] | [file] |

### 5. Side Effects Management

How are side effects (network, persistence) isolated?
- [e.g., "All network calls isolated to Service layer, triggered by ViewModel methods"]
- [e.g., "Side effects mixed in View .onAppear — not ideal"]

### 6. Loading State Coverage

| Screen | Loading State | Empty State | Error State |
|--------|-------------|-------------|-------------|
| [Screen] | [SkeletonView / ProgressView / None] | [EmptyView / None] | [ErrorView / None] |

### 7. Known State Management Issues (Honest Assessment)

List any state management problems observable in code:
- [e.g., "HomeViewModel has no error state — errors silently dropped"]
- [e.g., "Pull-to-refresh not guarded — can trigger multiple concurrent loads"]

RULES: Output ONLY Markdown. Show ACTUAL code from workspace. No invented patterns.
```

---

### FILE 06 — CONCURRENCY & ASYNC MODEL
**Output**: `docs/06_CONCURRENCY_ASYNC_MODEL.md`
**Time**: 8–10 min

```
Search for: async/await, Task {}, actor, @MainActor, Combine, DispatchQueue, OperationQueue
Generate: 06_CONCURRENCY_ASYNC_MODEL.md

STRUCTURE:

## Concurrency & Async Architecture

### 1. Primary Async Paradigm

| Paradigm | Usage | Files |
|---------|-------|-------|
| Swift Concurrency (async/await) | [Heavy / Moderate / Minimal / None] | [examples] |
| Combine | [Heavy / Moderate / Minimal / None] | [examples] |
| Completion handlers | [Heavy / Moderate / Minimal / None] | [examples] |
| GCD (DispatchQueue) | [Heavy / Moderate / Minimal / None] | [examples] |

**Assessment**: [e.g., "Primarily async/await with legacy Combine in networking layer"]

### 2. Actor Usage

List any actor types found:
```swift
// Actual actor definition from workspace
actor [ActorName] {
    // actual fields
}
```
If no actors: "No Swift actors found. Thread safety managed via [MainActor annotations / Serial queues / None observed]"

### 3. MainActor Strategy

How is the main thread enforced?
- `@MainActor` on ViewModels: [Yes / No — cite files]
- `await MainActor.run {}`: [Usage found in — files]
- `DispatchQueue.main.async {}`: [Found in — files — NOTE: legacy pattern]

### 4. Task Lifecycle Management

```swift
// Paste actual Task management pattern from a ViewModel
// Look for: loadTask?.cancel(), .task {} modifier, Task { [weak self] in
```

**Task cancellation**: [Properly implemented / Missing in N places / Not applicable]
**Memory safety**: [Task uses [weak self]? — Yes/No/Partial]

### 5. Concurrency Issues Observable

List any threading issues or anti-patterns found:
- [e.g., "DispatchQueue.main.async found in 3 files — should migrate to MainActor"]
- [e.g., "Shared mutable state in [ClassName] accessed from multiple Tasks without actor isolation"]
- "No issues observable" (if code is clean)

### 6. Async Pattern Examples (Real Code)

```swift
// Example 1: Typical network call (from actual ViewModel)
[paste real async function]

// Example 2: Error handling in async context
[paste real do-catch async]
```

### 7. Background Processing

Any background tasks, background fetch, background URLSession?
- [List actual implementations OR "No background processing implemented"]

RULES: Output ONLY Markdown. Base on actual async patterns found. Note Swift 6 compliance if observable.
```

---

### FILE 07 — ERROR HANDLING & RESILIENCE
**Output**: `docs/07_ERROR_HANDLING_RESILIENCE.md`
**Time**: 8–10 min

```
Search for: enum *Error, catch, Result<, throw, try, retry logic, offline handling
Generate: 07_ERROR_HANDLING_RESILIENCE.md

STRUCTURE:

## Error Handling & Resilience

### 1. Error Type Taxonomy

List all custom error types found:
```swift
// Paste actual error enum(s) from workspace
enum AppError: Error {
    case networkUnavailable
    // actual cases
}
```

| Error Type | File | Domain | Cases Count |
|-----------|------|--------|-------------|
| [Actual enum name] | [file] | [Network/Data/Auth/UI] | [N cases] |

### 2. Error Propagation Strategy

**Pattern used**: [throws/async throws / Result<T,E> / Combine .sink(receiveCompletion:) / Mixed]

Trace error from source to UI:
```
[Network layer] throws NetworkError
    → caught in [Repository/Service]
    → mapped to AppError
    → propagated to [ViewModel]
    → displayed in [ErrorView/Alert]
```

Cite actual files at each step.

### 3. User-Facing Error Handling

| Error Scenario | User Experience | Implementation |
|---------------|----------------|----------------|
| No internet | [Alert / ErrorView / Silent fail] | [file] |
| Server error (5xx) | [Retry option / Generic message] | [file] |
| Auth expired | [Re-login flow / Refresh token] | [file] |
| Data parse error | [fallback / crash / silent] | [file] |

### 4. Retry Logic

Any retry/back-off logic found?
```swift
// Paste actual retry implementation if exists
```
If none: "No retry logic found. Failed requests return error immediately."

### 5. Offline / Network Resilience

- **Offline detection**: [NWPathMonitor / Reachability / None found]
- **Offline caching**: [CoreData cache / UserDefaults fallback / None]
- **Queue for offline actions**: [Yes — cite file / None found]

### 6. Error Handling Gaps (Critical Assessment)

Be brutally honest about missing error handling:
- [e.g., "HomeViewModel.loadFeed() has no catch block — app crashes on network error"]
- [e.g., "Error states never reach UI — ViewState.error case never set"]
- [e.g., "Auth token expiry not handled — 401 response silently ignored"]
- "Error handling is comprehensive" (only if actually true)

RULES: Output ONLY Markdown. Cite actual error types found in code. Be honest about gaps.
```

---

### FILE 08 — PERFORMANCE OPTIMIZATION
**Output**: `docs/08_PERFORMANCE_OPTIMIZATION.md`
**Time**: 8–10 min

```
Search for: LazyVStack, LazyHStack, @Cache, image loading, pagination, background processing,
Instruments usage, .animation guards, cancel on disappear.
Generate: 08_PERFORMANCE_OPTIMIZATION.md

STRUCTURE:

## Performance Optimization

### 1. Rendering Performance

| Optimization | Implemented | Evidence |
|-------------|------------|---------|
| LazyVStack/LazyHGrid for lists | [Yes/No] | [file] |
| Image caching | [Yes/No] | [file or "None — no caching"] |
| View body < 150 lines | [Yes/Partial/No] | [largest view: N lines] |
| Skeleton loading (not ProgressView) | [Yes/No] | [file] |
| Reduce motion compliance | [Yes/No] | [search result] |
| Animation cancellation on disappear | [Yes/No] | [file] |

### 2. Memory Management

```swift
// Most complex memory usage pattern found in workspace
// Example: large collection handling, image loading
[paste real code showing memory-conscious pattern, or problematic one]
```

**Memory risks observed**:
- Strong reference cycles: [Found in N places / None observed]
- Large object retention: [describe if found]
- Image decompression: [Main thread / Background / Not addressed]

### 3. Network Performance

| Optimization | Status | Evidence |
|-------------|--------|---------|
| Request deduplication | [Yes/No] | [file] |
| Response caching (URLCache) | [Yes/No] | [file] |
| Pagination | [Yes/No] | [file — cursor/offset/page] |
| Background URLSession | [Yes/No] | [file] |
| Request cancellation | [Yes/No] | [Task.cancel or URLSessionTask.cancel] |

### 4. Startup Performance

Observable startup optimizations:
- Deferred initialization: [Yes — cite / No]
- Lightweight @main entry: [describe actual App struct]
- Heavy work on background thread at launch: [Yes — describe / No]

### 5. Battery Efficiency

- Background task usage: [describe or "None"]
- Location updates: [continuous / significant-change / none]
- Push notification payload size: [minimal / full / N/A]
- Timer usage: [any Timer or DispatchSourceTimer found?]

### 6. Performance Metrics (Code-Observable Only)

Only include metrics that can be derived from code (not from running the app):
- "Pagination loads [N] items per page" (from constant in code)
- "Image cache capacity: [N MB]" (from cache configuration in code)
- "Request timeout: [N] seconds" (from URLRequest configuration)

❌ Do NOT invent: "App launches in X seconds", "Memory usage: X MB" — these require Instruments.

### 7. Performance Improvement Opportunities

Based on code analysis, list concrete improvements:
- [e.g., "HomeView uses VStack for 50+ items — should use LazyVStack"]
- [e.g., "Profile images loaded without caching — network hit on every cell"]

RULES: Output ONLY Markdown. Observable-only claims. No Instruments results.
```

---

### FILE 09 — iOS SECURITY IMPLEMENTATION
**Output**: `docs/09_IOS_SECURITY_IMPLEMENTATION.md`
**Time**: 10–12 min
**Skip if**: No Keychain, no auth, no sensitive data in app

```
Read: skills/advanced/swift-security-expert/SKILL.md first.
Search for: Keychain, SecItem, LAContext, CryptoKit, URLSession ephemeral, certificate pinning, input validation.
Generate: 09_IOS_SECURITY_IMPLEMENTATION.md

STRUCTURE:

## iOS Security Implementation

### 1. Security Surface Assessment

| Security Domain | Status | Implementation Quality |
|----------------|--------|----------------------|
| Credential Storage | [Keychain / UserDefaults(⚠️) / None] | [Good/Needs Work/Critical Issue] |
| Biometric Auth | [Face ID / Touch ID / None] | [score] |
| Network Security | [HTTPS + pinning / HTTPS only / Issues] | [score] |
| Data-at-Rest | [Encrypted / Unencrypted / None] | [score] |
| Input Validation | [Comprehensive / Partial / None] | [score] |
| Log Privacy | [Private labels / Exposed PII / N/A] | [score] |

### 2. Credential & Secret Management

```swift
// Paste actual Keychain implementation from workspace
// OR describe what IS stored where if no Keychain
```

**Critical issues (if any)**:
- ⛔ [e.g., "API token stored in UserDefaults — not Keychain"]
- ⛔ [e.g., "Hardcoded API key in [FileName.swift]"]

### 3. Biometric Authentication

```swift
// Paste actual LAContext implementation if exists
```
If not implemented: "Biometric authentication not implemented."

### 4. Network Security

- **Transport**: [All HTTPS / HTTP exceptions in Info.plist — list exceptions]
- **Certificate Pinning**: [Implemented in [file] / Not implemented]
- **Auth sessions**: [URLSession ephemeral for auth / Shared session — ⚠️]
- **Token refresh**: [Implemented — describe / Not found]

### 5. Logging & Privacy

```bash
# Search results:
grep -rn "print\|NSLog\|Logger\|os_log" --include="*.swift" [results]
```

**Privacy labels on sensitive data**: [Yes / No / Partial]

### 6. Input Validation

- User input validated before use: [Yes / Partial / No]
- URL scheme validation: [Yes / N/A]
- File path sanitization: [Yes / N/A]

### 7. OWASP Mobile Top 10 Assessment

| OWASP | Risk | Status |
|-------|------|--------|
| M1: Improper Credential Usage | [High/Med/Low] | [Compliant / Issue found] |
| M2: Inadequate Supply Chain Security | [H/M/L] | [status] |
| M3: Insecure Authentication | [H/M/L] | [status] |
| M4: Insufficient Input/Output Validation | [H/M/L] | [status] |
| M5: Insecure Communication | [H/M/L] | [status] |
| M6: Inadequate Privacy Controls | [H/M/L] | [status] |
| M7: Insufficient Binary Protections | [H/M/L] | [Not verifiable from source] |
| M8: Security Misconfiguration | [H/M/L] | [status] |
| M9: Insecure Data Storage | [H/M/L] | [status] |
| M10: Insufficient Cryptography | [H/M/L] | [status] |

RULES: Output ONLY Markdown. Flag real issues clearly. If no security implementation, say so plainly.
```

---

### FILE 10 — TESTING STRATEGY
**Output**: `docs/10_TESTING_STRATEGY.md`
**Time**: 8–10 min

```
Read: skills/core/swift-testing/SKILL.md first.
Search in Tests/ folder and any *Tests.swift files.
Generate: 10_TESTING_STRATEGY.md

STRUCTURE:

## Testing Strategy

### 1. Testing Overview

| Metric | Value | Source |
|--------|-------|--------|
| Total test files | [exact count] | find . -name "*Tests.swift" |
| Unit test files | [count] | manual check |
| UI test files | [count] | manual check |
| Snapshot tests | [count or "None"] | manual check |
| Test framework | [XCTest / Swift Testing / Quick+Nimble / None] | imports |

**Actual test coverage**: [Cannot be determined without running xcodebuild — see Section 6 for how to measure]

### 2. What IS Tested (Evidence-Based)

List ACTUAL test classes found:
| Test Class | File | Tests [N] | What it tests |
|-----------|------|-----------|--------------|
| [Actual test class] | [file] | [method count] | [ViewModel / Service / Parsing] |

### 3. Testing Patterns Used

```swift
// Paste most complete test case found in workspace — shows testing style
[actual test code]
```

**Patterns observed**:
- [ ] Given/When/Then structure
- [ ] Mock/Stub dependencies (how are they injected?)
- [ ] async test patterns (async throws, #expect, XCTestExpectation)
- [ ] Protocol mocks: [Yes — cite MockRepository / No]

### 4. Mock / Test Double Strategy

How are dependencies mocked?
```swift
// Paste actual mock class from workspace
// OR state "No mock strategy found — tests use real dependencies"
```

### 5. Testing Gaps (Critical Assessment)

Be honest about what's NOT tested:
- [e.g., "No tests for ViewModels — core business logic untested"]
- [e.g., "Network layer has no contract tests — API changes break silently"]
- [e.g., "Zero UI tests — regression risk on UI changes"]
- [e.g., "Only [N] of [total] ViewModels have tests"]

### 6. How to Run Tests

```bash
# Unit tests
xcodebuild test -scheme [SCHEME_NAME] \
  -destination 'platform=iOS Simulator,name=iPhone 16' \
  -resultBundlePath TestResults.xcresult

# Coverage report
xcodebuild test -scheme [SCHEME_NAME] \
  -enableCodeCoverage YES \
  -destination 'platform=iOS Simulator,name=iPhone 16'
```

### 7. Recommended Testing Improvements

Based on gap analysis:
1. [Most critical gap + how to fix]
2. [Second gap + approach]
3. [Third gap + approach]

RULES: Output ONLY Markdown. Be honest about testing gaps. Never invent coverage percentages.
```

---

### FILE 11 — ARCHITECTURE DECISION RECORDS
**Output**: `docs/11_ARCHITECTURE_DECISION_RECORDS.md`
**Time**: 10–15 min

```
Analyze the codebase to infer architectural decisions. Look for:
- Framework choices (SwiftUI vs UIKit)
- Architecture pattern (MVVM vs Clean vs VIPER)
- Persistence choice (CoreData vs SwiftData vs Realm)
- DI approach
- SPM vs CocoaPods
- async/await vs Combine
Generate: 11_ARCHITECTURE_DECISION_RECORDS.md

STRUCTURE:

## Architecture Decision Records

Each ADR follows this format:
- **Status**: [Implemented / Partially implemented / Under revision]
- **Context**: [Why this decision was needed]
- **Decision**: [What was chosen]
- **Evidence in code**: [Actual files demonstrating this]
- **Trade-offs**: [What was gained vs. what was sacrificed]

---

### ADR-001: UI Framework Selection

**Status**: Implemented
**Context**: [Infer from project — iOS target version, team preference indicators]
**Decision**: [SwiftUI / UIKit / Hybrid]
**Evidence**: [List the first 3–5 view files found]
**Consequences**:
- Positive: [declarative syntax, Preview support, etc. — based on what's actually used]
- Negative: [UIKit interop complexity if hybrid, etc.]

---

### ADR-002: Architecture Pattern

**Status**: [Implemented / Partial]
**Context**: [Project scale, team size indicators]
**Decision**: [MVVM / Clean Architecture / VIPER / MVC / TCA]
**Evidence**: [folder structure, key class names]
**Consequences**:
- Positive: [what benefits are visible]
- Negative: [what gaps or violations are visible]

---

### ADR-003: State Management Approach

[Follow same format — infer from @Observable / ObservableObject / Combine usage]

---

### ADR-004: Asynchronous Programming Model

[async/await vs Combine vs callbacks — what was chosen and evidence]

---

### ADR-005: Persistence Strategy

[CoreData / SwiftData / Realm / UserDefaults / None — what was chosen]

---

### ADR-006: Dependency Injection Approach

[Manual init injection / DI Container / No DI — what was chosen]

---

### ADR-007: Third-Party Dependency Policy

[Minimal dependencies / Heavy use / SPM only / CocoaPods — what pattern is evident]

---

### ADR-008: Testing Philosophy

[TDD / Test-after / No explicit strategy — infer from test file count and structure]

---

### ADR-009: Modularization Strategy (if applicable)

[Only include if SPM modules or feature modules detected]

---

### ADR-010: Security Model

[Only include if security implementation found]

---

### Decisions Worth Revisiting

Based on current codebase state, these decisions show signs of needing review:
- [ADR-XXX: reason why it seems problematic]

RULES: Output ONLY Markdown. Infer decisions from CODE EVIDENCE only. Mark confidence level if unsure.
```

---

### FILE 12 — MASTER IMPROVEMENT PLAN
**Output**: `docs/12_MASTER_IMPROVEMENT_PLAN.md`
**Time**: 15–20 min (most important career file)

```
This is the MOST IMPORTANT file for job interviews and portfolio presentation.
Base ENTIRELY on code analysis from all previous files.
Generate: 12_MASTER_IMPROVEMENT_PLAN.md

STRUCTURE:

## Master Improvement Plan — Technical Debt & ROI Roadmap

### Executive Summary

**Technical Debt Assessment**: [Critical / High / Medium / Low]
**Total estimated effort**: [X–Y days]
**Highest ROI items**: [list top 3]
**Recommended Q1 focus**: [top priority]

---

### Debt Inventory (Evidence-Based)

| # | Category | Issue | Observed In | Impact | Effort | ROI |
|---|----------|-------|-------------|--------|--------|-----|
| 1 | [Architecture/Testing/Security/Performance/UX] | [Specific issue] | [file or pattern] | [H/M/L] | [hours] | [High/Med/Low] |
[Populate from actual code issues found in files 01–11]

**ROI = (Hours saved per year) / (Hours to fix)**

---

### Priority 1 (P0) — Critical / Blocking

Issues that block production quality:

#### Issue: [Name]
- **Found in**: [file:line or pattern]
- **Root cause**: [technical explanation]
- **Impact if unfixed**: [concrete consequence]
- **Fix**: [specific code approach]
- **Effort**: [N hours / days]
- **Code example**:
```swift
// CURRENT (problematic):
[actual problematic code from workspace]

// IMPROVED:
[concrete fix]
```

---

### Priority 2 (P1) — High Value Improvements

#### [Pattern for each P1 issue — same format as P0]

---

### Priority 3 (P2) — Enhancements

[Lower priority improvements]

---

### Prioritized Execution Roadmap

#### Sprint 1 (Week 1–2): Foundation
- [ ] [Specific task] — [N hours]
- [ ] [Specific task] — [N hours]

#### Sprint 2 (Week 3–4): Architecture
- [ ] [Specific task] — [N hours]

#### Sprint 3 (Month 2): Quality
- [ ] [Specific task] — [N hours]

---

### Interview Talking Points (from this plan)

When asked "What would you improve in this project?":

**Opening**: "I conducted a systematic technical debt audit across 5 categories..."

**Key points**:
1. "[Issue] — I identified this in [file] by observing [pattern]. The fix is [approach] which would save [N hours/month]."
2. "[Issue 2]..."
3. "[Issue 3]..."

**Closing**: "I prioritized by ROI — [top item] gives the highest return because [specific reason]."

RULES: Output ONLY Markdown. Every issue MUST cite actual code. ROI must be reasoned, not invented.
This file makes or breaks your interview performance — make it count.
```

---

### FILE 13 — FINAL UNIFIED DOCUMENTATION
**Output**: `docs/13_FINAL_UNIFIED_DOCUMENTATION.md`
**Time**: 10–15 min

```
Synthesize all 12 previous files into one cohesive document.
Generate: 13_FINAL_UNIFIED_DOCUMENTATION.md

This is the "executive summary" document — what you hand to a CTO or senior interviewer.

STRUCTURE:

## [PROJECT_NAME] — Complete Technical Documentation
**Version**: 1.0 | **Date**: [today] | **Author**: [from git config or "Author"]
**Architecture Level**: [Senior / Lead / Architect] documentation

---

### 1. Project At-a-Glance

| Property | Value |
|----------|-------|
| Platform | iOS [version]+ |
| Architecture | [pattern] |
| UI Framework | [SwiftUI/UIKit] |
| LOC | ~[N] |
| Test Files | [N] |
| Dependencies | [N] external |
| Security Level | [score/10] |
| Performance Risk | [Low/Med/High] |

**One-sentence summary**: [What this app does, who uses it, what architectural approach]

---

### 2. Architecture Summary

[2–3 paragraphs synthesizing 02_ARCHITECTURE_OVERVIEW.md]
[Include the key architectural decision and trade-offs]
[Reference the Mermaid diagram in docs/diagrams/]

---

### 3. Technology Stack

[Synthesize technology table from 01_ and relevant files]

---

### 4. Key Technical Decisions

Top 3 decisions from 11_ADR.md with one-line rationale each.

---

### 5. Quality Assessment

| Dimension | Score | Key Finding |
|-----------|-------|-------------|
| Architecture | [1–10] | [Finding from 02_] |
| Test Coverage | [1–10] | [Finding from 10_] |
| Security | [1–10] | [Finding from 09_] |
| Performance | [1–10] | [Finding from 08_] |
| Error Handling | [1–10] | [Finding from 07_] |
| Code Organization | [1–10] | [Finding from 03_/04_] |
| **Overall** | **[avg]** | |

---

### 6. Top 3 Improvements (from Master Plan)

Synthesize top 3 from 12_MASTER_IMPROVEMENT_PLAN.md with ROI justification.

---

### 7. Documentation Index

| File | Content | Time to Read |
|------|---------|-------------|
| [01–12 files with one-line descriptions] | ... | [X min] |
| [Career files] | ... | [X min] |

---

### 8. Quick Reference — Key Files

For reviewers who want to jump straight to implementation:
| Feature | Primary File(s) |
|---------|----------------|
| [Key feature 1] | [file path] |
| [Key feature 2] | [file path] |
...

RULES: Output ONLY Markdown. This should be completeable in 10 minutes of reading. Synthesize, don't repeat.
```

---

## ════════════════════════════════════════════════
## SECTION B: MERMAID DIAGRAMS (3 Files)
## ════════════════════════════════════════════════

---

### DIAGRAM 1 — Clean Architecture Layers
**Output**: `docs/diagrams/diagram_clean_architecture.md`

```
Based on 02_ARCHITECTURE_OVERVIEW.md findings, generate diagram_clean_architecture.md

Generate a Mermaid diagram showing the layered architecture.
Adapt to ACTUAL architecture found — do not show layers that don't exist.

If Clean Architecture:
```mermaid
graph TB
    subgraph Presentation["🖥 Presentation Layer"]
        V[Views\nSwiftUI]
        VM[ViewModels\n@Observable]
    end
    subgraph Domain["🧠 Domain Layer"]
        UC[Use Cases]
        E[Entities]
        RP[Repository\nProtocols]
    end
    subgraph Data["💾 Data Layer"]
        RI[Repository\nImplementations]
        DS[Data Sources\nNetwork/DB]
    end
    V --> VM --> UC --> RP
    RI -.->|implements| RP
    RI --> DS
```

If MVVM only:
```mermaid
graph TB
    subgraph UI["🖥 UI Layer"]
        V[Views]
        VM[ViewModels]
    end
    subgraph Service["⚙️ Service Layer"]
        S[Services/Managers]
    end
    subgraph Data["💾 Data"]
        N[Network]
        P[Persistence]
    end
    V --> VM --> S --> N & P
```

Use ACTUAL class names from the project where possible.
Embed the Mermaid in the Markdown file with explanation.
```

---

### DIAGRAM 2 — Module Dependencies
**Output**: `docs/diagrams/diagram_module_dependencies.md`

```
Based on 03_MODULE_SPM_DOCUMENTATION.md, generate diagram_module_dependencies.md

```mermaid
graph LR
    subgraph App["📱 App Target"]
        APP[AppName]
    end
    subgraph Modules["📦 Modules"]
        [list actual modules]
    end
    subgraph External["🌐 External"]
        [list actual dependencies]
    end
    APP --> [module connections based on imports]
```

If no modules: Create a logical grouping diagram based on folder structure instead.
```

---

### DIAGRAM 3 — Data Flow Sequence
**Output**: `docs/diagrams/diagram_data_flow_sequence.md`

```
Based on 05_DATA_FLOW_STATE_MANAGEMENT.md, generate the main data flow sequence.

Pick the most complex/representative user flow in the app and trace it:

```mermaid
sequenceDiagram
    actor User
    participant V as [ScreenView]
    participant VM as [ScreenViewModel]
    participant UC as [UseCase] (if exists)
    participant R as [Repository]
    participant API as [APIClient/Network]

    User->>V: [action]
    V->>VM: [method call]
    VM->>UC: execute()
    UC->>R: fetch()
    R->>API: request
    API-->>R: Response
    R-->>UC: [DomainModel]
    UC-->>VM: [Result]
    VM->>V: state update
    V->>User: rendered UI
```

Use ACTUAL class/method names from the workspace.
```

---

## ════════════════════════════════════════════════
## SECTION C: CAREER MATERIALS (4 Files)
## ════════════════════════════════════════════════

---

### CAREER FILE 1 — INTERVIEW CONTROLLER SCRIPT
**Output**: `docs/career/INTERVIEW_CONTROLLER_ARCHITECT.md`
**This file is your interview cheat-sheet**

```
Based on ALL generated documentation, create the Interview Controller script.
Generate: INTERVIEW_CONTROLLER_ARCHITECT.md

STRUCTURE:

## Interview Controller — iOS Architect Mindset

This is your verbal script for job interviews. Practice until it's natural.

---

### 🎯 The 90-Second Project Pitch

> "I built [PROJECT_NAME] — a [one-line description]. 
> The technical challenge was [key technical challenge from the codebase].
> I solved it by [architecture decision from ADR].
> As a result, [concrete outcome — maintainability/performance/testability]."

Practice this until it takes exactly 90 seconds.

---

### Common Questions & Model Answers

#### Q: "Walk me through your architecture choices."

**Model Answer**:
> "I chose [architecture] for [PROJECT_NAME] because [reason from ADR-002].
> The key layers are: [describe from 02_ using actual folder names].
> The trade-off was [actual trade-off identified] — but I decided [rationale].
> One thing I'd do differently: [from 12_MASTER_IMPROVEMENT_PLAN]."

---

#### Q: "What's the most complex technical problem you solved?"

**Model Answer** (fill from code analysis):
> "The hardest problem was [technical challenge visible in code — e.g., complex concurrency, state management].
> I implemented [specific solution — cite class/file].
> The key insight was [technical insight].
> I validated it by [testing approach if any]."

---

#### Q: "What would you improve in this codebase?"

**Model Answer** (from 12_MASTER_IMPROVEMENT_PLAN):
> "I ran a systematic technical debt audit and found [N] issues across [M] categories.
> The highest ROI item is [Issue #1] — currently [problem statement], which costs [impact].
> The fix is [specific approach], estimated [hours], with [ROI description].
> My Sprint 1 plan would be: [Sprint 1 items from improvement plan]."

---

#### Q: "How do you handle errors in iOS?"

**Model Answer** (from 07_ERROR_HANDLING):
> "In this project, I use [error strategy] with [actual error enum names].
> Errors flow from [network layer] → [service] → [ViewModel] → [UI].
> For example, [real error scenario from code].
> One gap I identified is [honest gap] — I'd fix it by [approach]."

---

#### Q: "Tell me about your testing approach."

**Model Answer** (from 10_TESTING):
> "I currently have [N] test files covering [what's tested].
> I use [testing framework] with [specific pattern].
> Honest assessment: testing is [strong/adequate/a gap].
> My improvement plan includes [testing priorities from 12_]."

---

#### Q: "How do you ensure security in your iOS apps?"

**Model Answer** (from 09_SECURITY):
> "In [PROJECT_NAME], I [implemented/did not implement] [security features].
> Specifically: [cite actual Keychain/auth/network security].
> Against OWASP Mobile Top 10, my biggest attention area is [honest assessment]."

---

### Red Flags to Avoid

❌ Don't say: "I used best practices"  
✅ Do say: "I used [specific pattern] in [file] because [reason]"

❌ Don't say: "The app is highly performant"  
✅ Do say: "I implemented [specific optimization] which reduces [specific issue]"

❌ Don't say: "I'd add tests"  
✅ Do say: "I'd add [ViewModelTests] first, starting with [specific ViewModel], using [mock strategy]"

---

### Salary Negotiation Talking Points

Based on your documented work:
1. "I produced [N] technical documentation files showing architect-level thinking"
2. "I identified [N] technical debt items with ROI calculations"
3. "I have [specific security/performance/architecture] expertise demonstrated in [file]"
4. "My improvement plan shows [N] weeks of execution roadmap"

RULES: Output ONLY Markdown. Fill ALL brackets with actual project data.
```

---

### CAREER FILE 2 — PORTFOLIO PUBLIC POST
**Output**: `docs/career/PORTFOLIO_PUBLIC.md`

```
Write a technical blog post for Medium/Dev.to/GitHub README.
Generate: PORTFOLIO_PUBLIC.md

TARGET AUDIENCE: Senior iOS developers, hiring managers, tech leads
GOAL: Showcase architecture thinking and depth

STRUCTURE:

# [PROJECT_NAME]: An iOS Architecture Deep-Dive

*A case study in [architecture pattern], [key technology], and [key challenge]*

---

## The Problem

[What problem the app solves — inferred from code/features]

---

## Architecture: [Pattern]

[2–3 paragraphs about architecture decisions from ADR — with real code examples]

```swift
// Real code example showing architecture pattern
[paste actual key protocol or pattern from workspace]
```

---

## [Key Technical Challenge] 

[The most interesting technical challenge from code analysis]

```swift
// Real implementation
[paste relevant code]
```

**The trade-off**: [honest trade-off discussion]

---

## What I'd Do Differently

[Top 3 items from 12_MASTER_IMPROVEMENT_PLAN — honest, shows growth mindset]

1. [Issue]: [why it matters, how I'd fix it]
2. [Issue]: [why it matters, how I'd fix it]  
3. [Issue]: [why it matters, how I'd fix it]

---

## Key Takeaways

1. [Technical insight #1]
2. [Technical insight #2]
3. [Technical insight #3]

---

*View full technical documentation: [GitHub link placeholder]*

RULES: Conversational but technically precise. No marketing speak. Show genuine engineering thinking.
```

---

### CAREER FILE 3 — CV BULLET POINTS
**Output**: `docs/career/CV_ARCHITECT_MINDSET.md`

```
Generate CV-ready bullet points from this project.
Generate: CV_ARCHITECT_MINDSET.md

STRUCTURE:

## CV & Resume Content — [PROJECT_NAME]

### Position Title Options (choose based on application)
- iOS Developer (mid-level)
- Senior iOS Engineer
- iOS Architect / Lead

---

### Power Bullets (Evidence-Based)

#### Architecture & Design
- Architected [architecture pattern] iOS application with [N] [modules/layers/services], achieving clear separation of concerns via [specific mechanism]
- Designed protocol-first service layer enabling [benefit — e.g., 100% testability, easy mock injection]
- [Add bullet based on actual architectural strength in code]

#### Swift & Technology
- Implemented full async/await concurrency model with [MainActor / actor isolation], eliminating [N] legacy GCD patterns
- Built [specific feature] using [technology], handling [specific technical challenge]
- [Add bullet based on actual tech stack strengths]

#### Performance & Quality
- [Only include if performance optimizations actually exist in code]
- Achieved [observable metric] through [specific optimization technique]

#### Security
- [Only include if security implementation exists]
- Implemented Keychain-based credential storage following OWASP M9 guidelines

#### Testing
- [Only include if meaningful tests exist]
- Wrote [N] unit tests for [what] using [framework] with [mock strategy]

---

### AVOID These Bullets (Dishonest Without Code Evidence)
❌ "80% test coverage" (if not calculated)
❌ "60% performance improvement" (if not measured)
❌ "Followed all SOLID principles" (if violations exist)
❌ "Production-grade security" (if Keychain not used)

---

### LinkedIn Profile Updates

**Headline options**:
- iOS Developer | Swift · SwiftUI · [Architecture] · Clean Code
- Senior iOS Engineer | [Architecture] · Async/Await · [Key Tech]

**Summary paragraph**:
"iOS developer with experience in [architecture], building [type of apps].
Recent project: [PROJECT_NAME] — [one-line technical description].
Focused on [technical strength 1] and [technical strength 2]."

RULES: Output ONLY Markdown. Every bullet MUST be backed by actual code. Mark speculative/weak bullets clearly.
```

---

### CAREER FILE 4 — LINKEDIN CONTENT
**Output**: `docs/career/LINKEDIN_EXPERIENCE_POST.md`

```
Generate LinkedIn-ready content.
Generate: LINKEDIN_EXPERIENCE_POST.md

STRUCTURE:

## LinkedIn Content Package

### Experience Entry (for LinkedIn profile)

**Role**: iOS Developer / Senior iOS Engineer
**Company**: Personal Project / [Client Name] / Freelance
**Duration**: [if determinable from git log, otherwise "[Start] – Present"]

**Description**:
Built [PROJECT_NAME], a [brief description].

Key technical achievements:
• [Architecture decision from ADR] — [why it matters]
• [Key feature] using [technology] — [benefit]
• [Quality improvement] — [measurable outcome if available]

Tech stack: Swift · SwiftUI · [technologies from 01_]

---

### Post Template 1: Architecture Share

🏗️ Just shipped [PROJECT_NAME] — here's what I learned about [architecture pattern]:

The biggest insight: [key architectural lesson]

Specifically, [technical pattern] helped me [solve specific problem].

Before: [problematic approach OR "I had [problem]"]
After: [better approach from your code]

What would you do differently? 👇

#iOSDev #Swift #SwiftUI #iOSDevelopment #[ArchitectureTag]

---

### Post Template 2: Technical Lesson

💡 One iOS lesson that changed how I write code:

[Technical insight from your codebase — a specific pattern or approach you used]

```swift
// The pattern I now use:
[real code snippet from your project]
```

Why it matters: [technical benefit]

#Swift #iOSdev #SwiftUI #MobileDevelopment

---

### Post Template 3: Improvement Mindset

🔍 Ran a technical debt audit on my iOS app. Here's what I found:

[N] areas for improvement, prioritized by ROI:

1. [Top issue] → [fix approach] → saves [time/complexity]
2. [Second issue] → [fix approach]
3. [Third issue] → [fix approach]

Most devs skip the audit. I think it's the most valuable thing you can do after shipping.

Which part resonates most? 

#iOSDev #TechnicalDebt #SoftwareEngineering #Swift

RULES: Output ONLY Markdown. Posts should feel authentic — based on real technical decisions.
```

---

## ════════════════════════════════════════════════
## SECTION D: ENTERPRISE TIER (Files 14–19)
## (Generate only for ENTERPRISE tier)
## ════════════════════════════════════════════════

---

### FILE 14 — API CONTRACTS
**Output**: `docs/14_API_CONTRACTS_DOCUMENTATION.md`
**Generate if**: Networking code found with actual endpoints

```
Scan all APIClient, NetworkManager, Endpoint enum/struct files.
Generate: 14_API_CONTRACTS_DOCUMENTATION.md

Document each API endpoint:
| Endpoint | Method | URL Pattern | Request Body | Response Type | Auth Required | Error Codes |
|---------|--------|-------------|-------------|---------------|--------------|-------------|
[populate from actual Endpoint enum or API client code]

For each endpoint, show actual Swift model:
```swift
// Request model (from actual code)
struct [RequestModel]: Encodable { ... }

// Response model (from actual code)  
struct [ResponseModel]: Decodable { ... }
```

Include: base URL configuration, auth header strategy, timeout values, error response structure.
```

---

### FILE 15 — ACCESSIBILITY COMPLIANCE
**Output**: `docs/15_ACCESSIBILITY_COMPLIANCE.md`
**Generate if**: VoiceOver or accessibility labels found

```
Read: skills/quality/ios-accessibility/SKILL.md first.
Search for: accessibilityLabel, accessibilityHint, accessibilityValue, .accessibilityElement,
Dynamic Type, reduceMotion, VoiceOver.
Generate: 15_ACCESSIBILITY_COMPLIANCE.md

WCAG 2.1 AA compliance assessment:
- Perceivable: [text alternatives, contrast, adaptable]
- Operable: [keyboard, enough time, seizures]
- Understandable: [readable, predictable]
- Robust: [compatible with assistive tech]

List specific VoiceOver implementations found.
List Dynamic Type usage.
List reduce motion compliance.
Honest gap assessment.
```

---

### FILE 16 — LOCALIZATION / i18n
**Output**: `docs/16_LOCALIZATION_i18n.md`
**Generate if**: .lproj folders or String(localized:) found

```
Search for: .lproj, String(localized:), NSLocalizedString, Localizable.strings
Generate: 16_LOCALIZATION_i18n.md

Document: supported locales, localization approach, string key strategy, RTL support,
date/number formatting, assets localization.
List which strings are localized vs hardcoded.
```

---

### FILE 17 — CI/CD DEPLOYMENT
**Output**: `docs/17_CI_CD_DEPLOYMENT.md`
**Generate if**: .github/workflows, Fastlane, or CI config found

```
Search for: .github/workflows/*.yml, Fastfile, .gitlab-ci.yml, Bitrise, CircleCI configs.
Generate: 17_CI_CD_DEPLOYMENT.md

Document: CI platform, pipeline stages, test gates, build schemes, deployment targets,
signing configuration, App Store Connect integration.
Include actual pipeline YAML snippets.
```

---

### FILE 18 — ANALYTICS & MONITORING
**Output**: `docs/18_ANALYTICS_MONITORING.md`
**Generate if**: Analytics SDK (Firebase, Mixpanel, etc.) or crash reporting found

```
Search for: Analytics, Crashlytics, Firebase, Sentry, DataDog, os_signpost.
Generate: 18_ANALYTICS_MONITORING.md

Document: analytics platform, tracked events, crash reporting, performance monitoring,
custom metrics, privacy-compliant data collection.
```

---

### FILE 19 — COMPLIANCE & PRIVACY
**Output**: `docs/19_COMPLIANCE_PRIVACY.md`
**Generate if**: Privacy Manifest, ATT, data collection found

```
Search for: PrivacyInfo.xcprivacy, AppTrackingTransparency, NSUserTrackingUsageDescription,
data collection declarations.
Generate: 19_COMPLIANCE_PRIVACY.md

Document: GDPR/CCPA compliance status, data collected, ATT implementation,
Privacy Manifest completeness, data retention policy, user data deletion.
```

---

## ════════════════════════════════════════════════
## SECTION E: DISCOVERY SCRIPT
## ════════════════════════════════════════════════

The discovery script below should be run as `scripts/doc-discovery.sh`:

```bash
#!/bin/bash
# doc-discovery.sh — Auto-detect project properties for documentation tier recommendation

echo "╔══════════════════════════════════════╗"
echo "║  iOS Documentation Discovery         ║"
echo "╚══════════════════════════════════════╝"
echo ""

# LOC
SWIFT_FILES=$(find . -name "*.swift" -not -path "*/build/*" -not -path "*/.build/*" -not -path "*/Pods/*" 2>/dev/null)
FILE_COUNT=$(echo "$SWIFT_FILES" | wc -l | tr -d ' ')
LOC=$(echo "$SWIFT_FILES" | xargs wc -l 2>/dev/null | tail -1 | awk '{print $1}')
echo "📊 Swift files: $FILE_COUNT"
echo "📊 Total LOC: $LOC"

# Tests
TEST_COUNT=$(find . -name "*Tests.swift" -o -name "*Test.swift" 2>/dev/null | wc -l | tr -d ' ')
echo "🧪 Test files: $TEST_COUNT"

# Architecture
VIEWMODEL_COUNT=$(find . -name "*ViewModel.swift" 2>/dev/null | wc -l | tr -d ' ')
USECASE_COUNT=$(find . -name "*UseCase.swift" -o -name "*Interactor.swift" 2>/dev/null | wc -l | tr -d ' ')
REPO_COUNT=$(find . -name "*Repository.swift" 2>/dev/null | wc -l | tr -d ' ')
echo "🏗  ViewModels: $VIEWMODEL_COUNT | UseCases: $USECASE_COUNT | Repositories: $REPO_COUNT"

# SPM
if [ -f Package.swift ]; then
  MODULE_COUNT=$(grep -c "\.target(" Package.swift 2>/dev/null || echo "0")
  echo "📦 SPM modules: $MODULE_COUNT"
else
  echo "📦 No Package.swift (monolithic or CocoaPods)"
fi

# Dependencies
if [ -f Podfile.lock ]; then
  POD_COUNT=$(grep -E "^  - " Podfile.lock 2>/dev/null | wc -l | tr -d ' ')
  echo "🧩 CocoaPods: $POD_COUNT"
fi
if [ -f Package.resolved ]; then
  SPM_DEP=$(grep -c '"identity"' Package.resolved 2>/dev/null || echo "0")
  echo "🧩 SPM deps: $SPM_DEP"
fi

# Tier recommendation
echo ""
echo "══════════════════════════════════════"
if [ "$LOC" -lt 2000 ]; then
  echo "✅ RECOMMENDED TIER: LITE (8 files, ~3-4h)"
  echo "   Reason: LOC < 2,000"
elif [ "$LOC" -lt 10000 ]; then
  echo "✅ RECOMMENDED TIER: STANDARD (17 files, ~8-10h)"
  echo "   Reason: LOC 2,000–10,000"
else
  echo "✅ RECOMMENDED TIER: ENTERPRISE (23 files, ~10-12h)"
  echo "   Reason: LOC > 10,000"
fi
echo "══════════════════════════════════════"
```

---

## ════════════════════════════════════════════════
## SECTION F: QUICK-START CHEAT SHEET
## ════════════════════════════════════════════════

### For Claude Code Users (Framework Integrated)
```bash
# In your finished iOS project root (with framework installed):
claude           # Open Claude Code
/docs            # Auto-detect and generate
# OR
/docs standard   # Force Standard tier
```

### For VS Code / Claude Chat Users (Standalone)
1. Copy the **GLOBAL SYSTEM PROMPT** (Section above) into AI chat
2. Run **discovery script** (Section E) to determine tier  
3. Run prompts **01 → 13** in sequence
4. Generate **3 diagrams** (Section B)
5. Generate **4 career files** (Section C)
6. For enterprise: run **14–19** (Section D)

### File Naming Convention
```
docs/
├── 01_PROJECT_OVERVIEW.md
├── 02_ARCHITECTURE_OVERVIEW.md
... [follow numbering above]
├── diagrams/diagram_[name].md
└── career/[FILENAME].md
```

### Commit Strategy
```bash
git add docs/[filename].md
git commit -m "docs: add [filename] — evidence-based analysis"
```

---

*iOS Documentation Skill v5.0 — Integrated with iOS Framework v26.6*  
*Generates 8–23 professional files from finished Swift source code*  
*For career: portfolio, interviews, App Store launch, team handoff*
