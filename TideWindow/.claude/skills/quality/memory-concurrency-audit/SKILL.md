---
name: memory-concurrency-audit
description: >
  Audit Swift/SwiftUI code for retain cycles, memory leaks, and data races
  through static code review (closure capture lists, delegate/callback
  strength, actor isolation) and guide Instruments-based verification. Use
  when asked to find memory leaks, fix a retain cycle, check for data races,
  or "why is memory growing" / "why does this screen never deallocate". Added
  2026-07 based on comparative audit vs. CharlesWiltgen/Axiom (`/axiom:audit
  memory`, `/axiom:audit concurrency`) — this framework had `swift-concurrency*`
  skills for writing correct concurrency code, but no dedicated audit pass for
  finding leaks/races in existing code.
---

# Memory & Concurrency Audit

## Scope
This is a **static review checklist** Claude can run over existing code
without a running app. For confirmed/suspected leaks, pair with Instruments
(Leaks + Allocations templates) — this skill tells you *where to look*, not a
replacement for profiling.

## Retain cycle checklist — grep-then-verify

```bash
# Find closures that capture self without [weak self]/[unowned self]
grep -rn "self\." --include="*.swift" Features/ | grep -v "weak self\|unowned self" | grep -B2 "{ \[" 
```

Then manually verify each hit against this table:

| Pattern | Cycle risk | Fix |
|---|---|---|
| `Timer.scheduledTimer { self.reload() }` | High — Timer retains closure, closure retains self | `[weak self]`, guard-let, invalidate in deinit |
| `NotificationCenter.addObserver` (block-based) with `self` capture | High — NotificationCenter retains until removed | `[weak self]` OR remove observer in deinit |
| `@Observable class` holding a `Task { self.doWork() }` stored as a property | Medium — Task retains self until it completes/cancels | `[weak self]` inside the Task closure, or cancel in deinit |
| Delegate property declared `var delegate: SomeDelegate?` (not `weak`) | High — classic UIKit/parent-child cycle | Mark `weak var delegate:` (delegate protocol must be `AnyObject`-constrained) |
| SwiftUI `@State private var viewModel = ViewModel()` holding a closure back to the View | Low usually (structs are value types) — but check if ViewModel is a class holding a stored closure to another class | Prefer passing data, not closures, into classes where avoidable |
| Combine `.sink { self.x = $0 }` without storing/cancelling in `AnyCancellable` set tied to lifetime | Medium | Store in `Set<AnyCancellable>` owned by the same object; check `deinit` clears it |

## Data race / concurrency checklist (Swift 6 strict mode)

```
□ Every type crossing an `await` boundary is Sendable or @MainActor-isolated —
  don't silence with @unchecked Sendable without a comment justifying why
□ Shared mutable state (caches, singletons) is behind an actor, not a class
  with a lock comment saying "thread safe" without enforcement
□ @MainActor UI state is never mutated from a Task.detached
□ No force-unwrap of weak self results assuming "it'll always exist" — this is
  a race, not just a nil-crash risk, if two closures fire concurrently
```
Cross-reference `.claude/skills/core/swift-concurrency-expert/` for how to fix
what this audit finds — that skill teaches correct patterns; this skill finds
where they're violated in existing code.

## Instruments verification (when static review isn't conclusive)

For a quicker first pass before opening Instruments, `bash
scripts/sim-log-capture.sh <process-name> <seconds>` captures live Simulator
console output (crashes, `os_log`/`Logger`, network errors) for a bounded
window — often enough to confirm *whether* something is actually leaking/
racing before spending time in the full Instruments workflow below.
```
1. Product → Profile → Leaks template
2. Reproduce the suspected flow (navigate in, back out, repeat 5x)
3. Watch the memory graph — if the baseline never returns to its start level
   after 3-4 repeats, something in that flow isn't deallocating
4. Use the memory graph debugger (Debug → Debug Memory Graph) — purple
   exclamation marks flag actual leaked objects with their retain chain
```

## Report format (token-efficient, don't paste full Instruments output)
```
Leak found: PaywallView never deallocates after dismiss
Root cause: StoreKitRepository.updateListenerTask holds strong self in
  Task.detached { for await ... self.updatePurchasedProducts() }
Fix: capture [weak self], guard-let inside the loop body
```
