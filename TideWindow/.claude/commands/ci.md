# /ci — Full CI Pipeline Command
# ════════════════════════════════════════════════════════════════════════
# Runs the same checks as a CI/CD server would.
# Use before: pushing to main, creating PR, or starting a release.
# ════════════════════════════════════════════════════════════════════════

## ⛔ Stop Conditions
- `/ci --fix` (auto-correct) may modify source files — list changed files after running, do not commit them automatically.
- If Security Scan (Step 4) finds a **critical** finding, stop after the report and ask before continuing to Step 5, instead of proceeding silently.
- Never push or open a PR as part of this command — `/ci` only reports status.

## Execution Order

```bash
# Step 0: Context Slice Integrity (v24.12, new — skipped if no .claude/context/)
echo "Step 0/5: Context slice audit..."
if [ -d ".claude/context" ]; then
  bash scripts/context-slice-audit.sh
  if [ $? -ne 0 ]; then echo "❌ Context slices out of sync — regenerate before continuing"; exit 1; fi
fi

# Step 1: SwiftLint
echo "Step 1/5: SwiftLint..."
swiftlint lint --strict
if [ $? -ne 0 ]; then echo "❌ SwiftLint failed"; exit 1; fi

# Step 2: Unit Tests + Coverage
echo "Step 2/5: Tests..."
bash scripts/test-coverage.sh
if [ $? -ne 0 ]; then echo "❌ Tests failed"; exit 1; fi

# Step 3: Build (Release config)
echo "Step 3/5: Release build..."
xcodebuild build -configuration Release -scheme "$SCHEME" \
  -destination "generic/platform=iOS Simulator" \
  CODE_SIGNING_ALLOWED=NO | xcpretty
if [ ${PIPESTATUS[0]} -ne 0 ]; then echo "❌ Build failed"; exit 1; fi

# Step 4: Security Scan
echo "Step 4/5: Security scan..."
bash scripts/security-scan.sh
if [ $? -ne 0 ]; then echo "⚠️ Security issues found — review before release"; fi

# Step 5: CI Checks (custom)
echo "Step 5/5: CI checks..."
bash scripts/ci-checks.sh
```

## Output Report

After each step, Claude reports:
```
CI PIPELINE RESULTS
═══════════════════
✅ Context Slices — in sync with PRD + PROGRESS.md
✅ SwiftLint     — 0 errors, N warnings
✅ Tests         — N/N passed, XX% coverage
✅ Release Build — SUCCESS in Xs
⚠️ Security      — N findings (M critical, K medium)
✅ CI Checks     — all passed

STATUS: READY TO RELEASE  (or NEEDS ATTENTION)
```

## On Failure

If any step fails, Claude:
1. Reports the exact error with file:line
2. Attempts auto-fix if the error is deterministic (SwiftLint auto-correct)
3. Otherwise pauses and provides a fix plan

## Flags

- `/ci --lint-only` — runs only SwiftLint
- `/ci --tests-only` — runs only unit tests  
- `/ci --build-only` — runs only build step
- `/ci --fix` — runs SwiftLint with auto-correct first

