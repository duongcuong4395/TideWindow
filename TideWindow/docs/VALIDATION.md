# VALIDATION.md — what has actually been run, and what has not

> **v26.7.** This file exists because six consecutive releases shipped claims
> that nobody had executed, and the seventh built a harness to stop that. Being
> honest about the boundary is part of the architecture, not an apology.
>
> This header carries a version because the file did not, and it sat frozen at
> v26.0 text through two releases — long enough for two independent upgrade
> proposals to build their top-priority finding on a row that was already stale.
> A ledger nobody dates is a ledger nobody updates.

## Executed and passing (in CI, every push)

| Check | What it proves |
|---|---|
| `scripts/conformance.sh` §1 | Every registered hook, fed a realistic payload, produces an observable response. 16/16. |
| `scripts/conformance.sh` §1b | `bash-guard.sh` rejects `rm -rf /`; `pre-commit.sh` rejects a fixture containing `sk-…`. **Guards proven able to fail.** |
| `scripts/conformance.sh` §2 | Every script, agent, preset, command, slice and context file named in prose resolves. |
| `scripts/conformance.sh` §3 | Registry ↔ workflow in both directions; no gate defined-but-uncited, none cited-but-undefined. |
| `scripts/conformance.sh` §4-7 | Agent frontmatter uses real fields; all **59** resident skills discoverable; JSON valid; all shell parses. |
| `scripts/gate-run.sh --list` | All **23** registry entries resolve. |
| `lib-hook-input.sh --selftest-fields` | The stdin resolver, including the subshell trap that broke the first draft. |

> The two counts above read **84 skills** and **26 gates** until v26.3, while
> `conformance.sh` itself printed 59 and 23 on every run. The document that
> records what has been verified was asserting numbers its own harness
> contradicted.

## Executed on a real macOS host (v26.3)

Host: macOS 26.5.2, Intel x86_64 · Xcode 26.3 · Swift 6.2.4 · iPhone 17 Pro /
iOS 26.2 · Claude Code 2.1.220. Fixture: `.claude/gates/fixtures/HarnessApp/`.

| Check | What it proves |
|---|---|
| `ui-visual-capture.sh HarnessApp CleanScreen` | Build → install → launch `-screen` → assert frontmost → 4 distinct renders. The PNGs show the requested screen, **not** the Settings app: v26.1's F-02 repair works. |
| `ui-visual-capture.sh --verify` | Fails on an unticked verdict, on `FIX REQUIRED`, and on duplicated renders (F-23). Returns 78 on a MANIFEST that predates the distinctness check. |
| `ui-visual-capture.sh --baseline` / `--diff` | Clean at rc=0 against an identical baseline and after a later recapture; rc=1 with a red-painted `diff.png` when drift is injected. |
| `xcodebuild test` on the fixture | 7/7. `performAccessibilityAudit` detects every planted defect; the clean control passes `.all`. |
| `ci-checks.sh --section a11y` on the fixture | Fails with exactly 1 / 1 / 2 — the grep half is proven able to fail, not only to pass. |

## NOT executed — the honest boundary

| Unvalidated | Consequence | How to close it |
|---|---|---|
| **A real app, built by this framework** | The fixture proves the *gates* work. It does not prove the framework can generate an app that passes them — the fixture was written by hand to fail on purpose. | Build one PRD end to end (see the row below). |
| **FW-18 / FW-19 dispatch** | The capture path now works, so FW-16 can resolve. FW-18 and FW-19 are `type: agent` gates and `gate-run.sh` exits 78 for them by design — a shell runner cannot decide them. Whether the loop actually dispatches `@ui-reviewer` and reports honestly is still unobserved. | Run Phase 6.8 on the fixture and check the verdict is dispatched, not asserted. |
| **A full build, end to end** | Nothing here has driven a real app from PRD to archive. Every efficiency figure is structural reasoning, not measurement. | Build one app, no intervention, log every point you wanted to step in. |
| **The `type: "prompt"` hook firing** | The authoring-time judgment layer is registered and its rubrics are written; it has not been observed returning `ok:false` on a real violation. | Write a View that reintroduces a rejected vocabulary rule; confirm a finding appears. |
| **Native `memory:` adoption** | Agents declare it; no session has written `.claude/agent-memory/<agent>/` yet. `migrate-agent-memory.sh` is idempotent but unexercised against a real collision. | Run one subagent, inspect the directory. |
| **MCP package names/versions** | Pinned to plausible values. | `npm view <pkg> version` before enabling. |
| **`.claude/rules/` load bugs** | anthropics/claude-code#23478 (path rules inject on Read, not Write) and #16299 (path-scoped rules may load globally). v26's Phase 4 fix is correct either way, but if #16299 reproduces, ~50KB of rules enters context every session and v23.0's path-scoping saving is notional. | Check on your installed version; if it reproduces, rule consolidation becomes the top backlog item. |
| **Phase 3.5's cost/benefit** | The claim that front-loaded exploration beats back-loaded auditing is reasoned, not measured. | Build the same PRD twice, with and without Phase 3.5. |

## The rule

A gate that cannot run returns **INCONCLUSIVE (exit 78)**, never PASS. That
distinction is load-bearing: five gates in v25.0 silently passed on missing
inputs, and `scripts/lib/gate-preflight.sh` exists because of it. If you find
yourself wanting to convert an INCONCLUSIVE to a PASS to get a green build, the
build is telling you the truth and the green would be the lie.
