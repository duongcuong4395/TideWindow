# /test — Write and run tests

## Purpose
Write unit tests for a feature/component, ensuring coverage and domain correctness.

## ⛔ Scope
Only create/edit test files (`*Tests.swift`). Never modify production source to "make the test pass" — if a test reveals a real bug, stop and report it as a bug (suggest `/debug`) instead of silently changing behavior.

## Process

### Step 1: Read skills
Read `.claude/skills/core/swift-testing/SKILL.md`

### Step 2: Determine scope
- File/component to test (from user or from recent changes)
- Test coverage target (from `.claude/context/nfr-security.md` Non-Functional
  Requirements — NOT `PROJECT_CONTEXT.md`, which is index-only since v24.10)

### Step 3: Analyze what to test (context-slice reuse — v24.11/v24.13)
1. If the slice(s) below are already loaded in this session's context (not lost
   to a compaction since last read) → REUSE, don't re-read from disk. Otherwise:
2. Read `.claude/context/domain-model.md` → relevant Domain Rules
3. Read `.claude/context/features/[feature-slug].md` for this feature's full
   Acceptance Criteria — this is the SAME slice `/go` uses (see PROGRESS.md's
   Context column for the exact path). Do NOT open `docs/PRD.md` directly —
   the slice already contains the AC in full; re-reading the raw PRD here
   duplicates what `/init-prd` already extracted and is the exact per-command
   PRD re-read cost this slicing system exists to avoid.
4. Identify: happy paths, edge cases, error cases, domain-specific scenarios

### Step 4: Write tests (Swift Testing framework)
Structure:
```swift
@Suite("FeatureName Tests")
struct FeatureNameTests {
    // Happy path
    @Test("Happy path description")
    func testHappyPath() { ... }

    // Domain rules
    @Test("Rule X from PRD")
    func testDomainRule() { ... }

    // Edge cases
    @Test("Edge case Y")
    func testEdgeCase() { ... }

    // Parameterized tests for multiple inputs
    @Test("Multiple inputs", arguments: [...])
    func testMultipleInputs(input: ...) { ... }
}
```

### Step 5: Run tests
```bash
xcodebuild test -scheme [scheme] -destination 'platform=iOS Simulator,name=iPhone 16'
```
Or use Xcode MCP `BuildProject`.

### Step 6: Report
- Number of tests written
- Coverage estimate
- If any test fails → analyze and fix
