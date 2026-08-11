---
name: build-diagnostics
description: >
  Diagnose Xcode build failures fast: parse xcodebuild output for the actual
  root-cause error (not the cascade of downstream errors it triggers), map
  common Swift/SwiftUI compiler error patterns to fixes, and summarize build
  results in a token-efficient format instead of dumping raw xcodebuild logs.
  Use when a build fails, when asked "why won't this build", or before
  starting any bug-fix session where the app doesn't currently compile.
  Added 2026-07 based on comparative audit vs. CharlesWiltgen/Axiom and
  conorluddy/ios-simulator-skill — this framework had no dedicated build-failure
  triage layer; `ci-checks.sh` only reports pass/fail, not root cause.
---

# Build Diagnostics

## Why this exists
Feeding a full `xcodebuild` failure log back into context wastes tokens and
often buries the real error under dozens of cascading "cannot find X in scope"
errors that are downstream of one missing import or one typo. This skill
gives a fixed triage order and a token-efficient summary format.

## Step 1 — Get a clean, parseable build log

```bash
xcodebuild -scheme "$SCHEME" -destination "platform=iOS Simulator,name=iPhone 16" \
  build 2>&1 | tee /tmp/build.log | xcpretty --color || true
```

Then extract just the actual errors (not warnings, not the cascade):
```bash
grep -E "error:" /tmp/build.log | sort -u
```

## Step 2 — Triage order (fix root cause, not symptoms)
Compiler errors cascade. Always fix in this order, then rebuild — don't try to
fix every reported line in one pass:

1. **Module/import errors** (`No such module 'X'`) — package resolution issue,
   fix `Package.swift`/SPM first, everything else downstream is noise until this clears.
2. **Type-checking timeouts** (`unable to type-check this expression in reasonable time`)
   — split the expression; don't chase the "fix" suggestions literally.
3. **Redeclaration / ambiguous** errors — usually one real duplicate; the rest
   of the "ambiguous use of X" errors elsewhere are downstream noise.
4. **Everything else**, address top-to-bottom.

## Common Swift 6 / SwiftUI error → fix map

| Error pattern | Root cause | Fix |
|---|---|---|
| `Sending 'self' risks causing data races` | Non-Sendable type crossing actor boundary | Add `Sendable` conformance or `@MainActor` isolation — see `swift-concurrency-expert` |
| `Main actor-isolated property cannot be referenced from a nonisolated context` | Closure/Task not inheriting actor context | Wrap in `Task { @MainActor in ... }` or mark call site `@MainActor` |
| `Cannot use mutating member on immutable value` in SwiftUI | Missing `@State`/`@Binding` | Check property wrapper on the struct field |
| `Type 'X' does not conform to protocol 'Y'` after adding `@Observable` | `@Observable` macro changed conformances silently | Re-check `ObservableObject`-era code (Combine `@Published`) mixed with `@Observable` |
| `Ambiguous use of 'init'` after SPM package bump | Two versions of the same transitive dependency resolved | `xcodebuild -resolvePackageDependencies`, check `Package.resolved` diff |
| Build succeeds, but `Preview` crashes only | Preview provider missing environment/dependency injection | Add mock dependencies to `#Preview` block, don't skip Preview errors as "just previews" |

## Step 3 — Token-efficient summary format
Report back in this shape, not the raw log:

```
Build: FAILED (2 errors, 5 warnings)
Root cause: Missing Sendable conformance — StoreKitRepository.swift:42
Cascade: 4 downstream errors in PaywallView.swift (same root cause)
Fix: add `final class StoreKitRepository: Sendable` — see swift-concurrency-expert
```

## When the build is fine but the app crashes at runtime
This skill covers **compile-time** failures only. For runtime crashes, hangs,
or memory issues, use `.claude/skills/quality/memory-concurrency-audit/` and
`.claude/skills/release/asc-crash-triage/` (TestFlight/production crash reports).

For a local Simulator crash or unexplained runtime behavior *right now*,
before reaching for those, pull real signal instead of guessing from a
description:
```bash
# Capture 15s of filtered console output while reproducing the issue
bash scripts/sim-log-capture.sh CoinTrack 15

# Symbolicate a .ips/.crash file dropped from Xcode's Device/Crash Organizer
bash scripts/crash-symbolicate.sh ~/Downloads/CoinTrack-2026-07-05.ips
```
Added 2026-07 (v24.7) closing a gap identified against CharlesWiltgen/Axiom,
whose `xclog`/`xcsym` tools do this with more sophistication (structured JSON
output, automatic dSYM discovery across all recent builds, MetricKit payload
parsing). These two scripts are a deliberately modest bash-only equivalent —
good enough to stop guessing, not a full port of that toolchain.
