<!-- ARCHIVED 2026-08-07 (v26.1, F-09). This is the LAST full-body version of
     .claude/rules/quality-gates.md, preserved verbatim for its reasoning and
     worked examples. It is NOT loaded, NOT authoritative, and NOT maintained.

     Gate definitions live in .claude/gates/registry.json. Run them with
     scripts/gate-run.sh. If anything here disagrees with the registry, the
     registry is right and this file is stale by construction.

     Why it was cut: 17,878 bytes with no `paths:` frontmatter, so it loaded
     into every session (~4,470 tokens) while being, since v26.0, commentary
     rather than a definition — and it had already drifted, carrying GATE 1-18
     bodies with zero mention of FW-19, a gate that had shipped one release
     earlier. A parallel catalog that nobody updates is the exact shape v26
     built the registry to end. -->

<!-- v26.0 — THIS FILE IS NO LONGER A DEFINITION. -->

> ## ⚠️ v26: the registry is authoritative — `.claude/gates/registry.json`
>
> Until v26 this file defined 18 numbered gates, `ux-hig-enforcement.md` defined
> 7 more, and the workflow slices enforced gates as **inline unnumbered prose**
> (`GATE: Zero concrete types in Domain/`). Three places, no reconciliation.
>
> `scripts/conformance.sh` proved the consequence: **GATE 2, 3, 4, 5, 6, 7 and 14
> were defined here and invoked by number from nowhere.** They were being
> enforced — as restated prose in a different file — so nobody noticed this
> catalog had drifted into a parallel document. CI reasoned about the numbers;
> the pipeline read the prose. Same dual-source shape as the v25.1 preset rename
> and the v25.2 `CLAUDE.md` preset reference: two places to change, one gets
> changed.
>
> **From v26:** `.claude/gates/registry.json` defines every gate. This file is
> commentary — the reasoning, the history, the worked examples. If the two
> disagree, the registry wins and `conformance.sh` section 3 fails the build.
>
>     bash scripts/gate-run.sh --list          all 26 gates
>     bash scripts/gate-run.sh FW-11           run one
>     bash scripts/gate-run.sh --phase 4       run a phase's set
>     bash scripts/gate-run.sh --unreachable   gates the workflow never cites

# Quality Gates — iOS Claude Code Framework v26.0
# ═══════════════════════════════════════════════
# v23.0 NOTE: intentionally has NO `paths:` frontmatter. This is a phase-completion
# / CI gate checklist invoked by /ci and at phase-end — it's a process document,
# not a per-file editing rule, so there's no file glob that correctly represents
# "when this should load." Same reasoning applies to feature-algorithm.md's
# pre-step instructions, but that one IS path-scoped to Features/ since it's
# read right before writing feature code in a specific location.
# These gates are CHECKED by CI and the /ci command.
# Claude must satisfy all gates before marking a phase DONE.

## ⚠️ GATE NAMESPACE — read before citing any gate number (v25.0)
Two independent gate systems are in play. They are NOT the same list and their
numbers COLLIDE. Always qualify which one you mean.

| Namespace | Lives in | Range | Meaning |
|---|---|---|---|
| `FW-GATE-n` | this file | 1–12 automated · 13–14 manual · 15–16 new in v25.0 · UX-1…UX-7 in `ux-hig-enforcement.md` | build-time checks Claude runs |
| `PRD-G-nn` | the PRD document's own Quality Gates Overview table | G-01…G-14 | product gates a human signs off |

Known collision: **FW-GATE-14** is Interaction Choreography; **PRD-G-14** is
"Premium Aesthetic Direction Locked". Different things. PRD-G-14 is satisfied
by FW-GATE-15 below, not by this file's GATE 14.

## APP_DIR — where the Swift sources actually are (v25.0 fix)
Every grep-based gate below scans `$APP_DIR`. Before v25.0 they hardcoded
`Sources/`, which `docs/workflow/PHASE_3.md` TASK_3.2 never creates — that folder
spec builds `[AppName]/App/`, `[AppName]/UI/`, `[AppName]/Features/`. GATE 4,
11 and 12 therefore grepped a non-existent path, matched nothing, and reported
PASS on every project this framework has ever built.

Run this precondition FIRST, in the same session, before reporting any
grep-based gate:

```bash
APP_DIR="${APP_DIR:-$(find . -name '*.xcodeproj' -maxdepth 3 | head -1 | xargs -r dirname)}"
APP_DIR="${APP_DIR:-.}"
SWIFT_COUNT=$(find "$APP_DIR" -name '*.swift' -not -path '*/.build/*' | wc -l | tr -d ' ')
if [ "$SWIFT_COUNT" -eq 0 ]; then
  echo "❌ GATE PRECONDITION FAILED: no .swift files under APP_DIR='$APP_DIR'"
  echo "   A gate that scans zero files is not a passing gate. Set APP_DIR and re-run."
  exit 1
fi
echo "✅ Gate scope: $SWIFT_COUNT Swift files under $APP_DIR"
```
**Never report a grep-based gate as PASS without this precondition having run.**
Zero matches from an unscanned tree is not compliance.

## GATE 1 — Compilation (All phases)
```bash
xcodebuild build -scheme "$SCHEME" -destination "generic/platform=iOS Simulator" \
  CODE_SIGNING_ALLOWED=NO 2>&1 | grep -E "error:|BUILD FAILED" | head -20
```
**Pass criteria**: Zero `error:` lines, no `BUILD FAILED`

## GATE 2 — SwiftLint (Phase 7+)
```bash
swiftlint lint --strict 2>&1 | grep -E "error:|warning:" | wc -l
```
**Pass criteria**: Zero errors. Warnings allowed only with documented exceptions in `.swiftlint.yml`.

## GATE 3 — Test Coverage (Phase 4+)
```bash
bash scripts/test-coverage.sh
```
**Pass criteria**: 
- Unit tests: ≥ 80% coverage on all feature ViewModels
- Integration tests: at least 1 per repository protocol
- No skipped tests without `// SKIP REASON:` comment

## GATE 4 — Force-Unwrap Ban (Phase 3+)
```bash
grep -rn "!\." --include="*.swift" --exclude-dir=".build" --exclude-dir="Tests" \
  "$APP_DIR" | grep -v "// UNSAFE:" | wc -l
```
**Pass criteria**: Zero. All force-unwraps require `// UNSAFE: [reason]` comment.

## GATE 5 — Security (Phase 7.3)
```bash
bash scripts/security-scan.sh
```
**Pass criteria**: No CRITICAL or HIGH findings unaddressed.
Acceptable: MEDIUM with mitigation note in SECURITY.md.

## GATE 6 — Accessibility (Phase 6.3)
All interactive elements must have:
- `accessibilityLabel` (non-empty, descriptive)
- `accessibilityHint` for non-obvious actions
- `accessibilityTraits` set correctly
- Minimum tap target: 44×44pt

## GATE 7 — No Placeholder Text (Phase 11)
```bash
grep -r "\[placeholder\]\|TODO: fill\|FIXME: generate\|lorem ipsum" \
  ProjectDocs/ 2>/dev/null | wc -l
```
**Pass criteria**: Zero.

## GATE 8 — Architecture Compliance (Phase 3+)
- No direct import of network layer in View files
- No SwiftData/CoreData in ViewModel — use Repository protocol
- No business logic in View body (extract to ViewModel method)

## GATE 9 — Swift 6 Concurrency  ⚠️ RETIRED in v25.1 — now enforced by GATE 1
> The old implementation ran `swift build -Xswiftc -strict-concurrency=complete`.
> `swift build` requires a `Package.swift`; this framework builds an
> `.xcodeproj` and `grep -rn "Package.swift"` across docs/, scripts/ and
> .claude/ returns nothing. The gate could not run. It was additionally
> conditioned on a `--swift6` flag that appears nowhere else in the repo — so
> for a framework whose own template sets `SWIFT_VERSION=6.2`, data-race
> safety was entirely unenforced.
>
> **v25.1**: strict concurrency is a BUILD SETTING, not an optional gate.
> `.claude/templates/project.yml.template` sets:
> ```yaml
> SWIFT_VERSION: 6.0
> SWIFT_STRICT_CONCURRENCY: complete
> ```
> which means every `xcodebuild` in GATE 1 enforces it on every single task,
> and CI passes `SWIFT_STRICT_CONCURRENCY=complete` explicitly as a belt-and-
> braces override.

**Verify the setting is actually on** (not a substitute for GATE 1):
```bash
xcodebuild -showBuildSettings -scheme "$SCHEME" 2>/dev/null \
  | grep SWIFT_STRICT_CONCURRENCY
```
**Pass criteria**: reports `complete`. If it reports `minimal` or is absent,
the project.yml was hand-edited or the .xcodeproj is stale — re-run
`xcodegen generate`.

**When errors appear**: they are real data races. Fix with `@MainActor`
isolation and genuine `Sendable` conformance. Do **not** silence them with
`@unchecked Sendable` or `@preconcurrency import` — those convert a compiler
guarantee into an unproven claim, which is the same trade this framework has
already made five times by accident.

## PRE-COMMIT CHECKLIST (automated via .claude/hooks/pre-commit.sh)
- [ ] Gate 1: compiles
- [ ] Gate 4: no unguarded force-unwraps
- [ ] No API keys or secrets in tracked files
- [ ] No `print()` in non-debug builds (use AppLogger)
- [ ] PROGRESS.md and CHECKPOINT.md are updated


## GATE 10 — UX Copy Compliance (Phase 4+)
```bash
# Check for anti-patterns in localizable strings / view strings
grep -rn "Error occurred\|Something went wrong\|No items found\|Please try again\|Untitled\|Loading\.\.\." \
  --include="*.xcstrings" --include="*.strings" 2>/dev/null | wc -l
```
**Pass criteria**: Zero. Replace with actionable, emotion-aware copy per `writing-for-interfaces/SKILL.md`.

## GATE 11 — Hardcoded UI Values Ban (Phase 4+)
```bash
# Detect hardcoded font sizes and colors in Swift View files
# v25.0: scans $APP_DIR (see preamble); 2>/dev/null removed so a failing
# scan is visible instead of silently reporting "zero".
grep -rn "\.system(size:\|Color(red:\|Color(white:\|Color(#" \
  --include="*.swift" "$APP_DIR" | grep -v "// DESIGN:" | wc -l
```
**Pass criteria**: Zero untagged hardcoded sizes/colors.
Exception: tag with `// DESIGN: <reason>` if intentional.

## GATE 12 — Minimum Tap Target (Phase 4+)
> v25.0: the old one-liner grepped `Sources/` (a path TASK_3.2 never creates)
> AND required the word "button" to appear on the same physical line as the
> `.frame(...)` call — which SwiftUI's modifier-chain formatting makes almost
> never true. It could not fail. Delegated to a real implementation.
```bash
bash scripts/ci-checks.sh --section tap-targets
```
**Pass criteria**: Zero interactive elements with a fixed dimension < 44pt and
no `.contentShape(...)` / `.frame(minWidth: 44, minHeight: 44)` compensation.
Exception: tag the line `// TAPTARGET: <reason>` (e.g. the element sits in a
`List` row whose full width is already the hit region).

## GATE 13 — UX Psychology Gate (Phase 4+)
**Manual gate** — Claude reads `.claude/context/ux-behavior.md` and confirms in CHECKPOINT.md:
```
[ ] JTBD identified for this feature
[ ] Primary emotion target documented  
[ ] Cognitive load: ≤ 3 decisions per screen (or progressive disclosure plan)
[ ] Edge-case UX: EMPTY_FIRST_RUN + OFFLINE_READ + UNSAVED_CHANGES handled
```

## GATE 14 — Interaction Choreography (Phase 4+)
**Manual gate, 2 of 4 items pre-checked automatically (v24.12)** — Claude
reads `.claude/context/interaction.md` and confirms:
```
[ ] Gestures match spec (pull-to-refresh, swipe actions, long-press)   — manual, not mechanically checkable
[ ] Sheets use .sheet() with drag-to-dismiss (not manually presented VCs)  — auto pre-checked, scripts/ci-checks.sh §5
[ ] Keyboard: .scrollDismissesKeyboard(.interactively) on forms        — auto pre-checked, scripts/ci-checks.sh §5
[ ] Navigation: correct NavigationStack push (not opacity transitions) — auto pre-checked, scripts/ci-checks.sh §3 (NavigationView check)
```
`ci-checks.sh` catches the objectively greppable cases (manual `.present(`
calls, forms without keyboard-dismiss, deprecated `NavigationView`) —
running it before this gate means Claude confirms against a report instead
of re-deriving it from scratch each time. It does not replace the human/
Claude judgment call this gate still requires (e.g. whether a gesture
genuinely "matches spec"). GATE 13 has no automated pre-check — JTBD,
target emotion, and cognitive-load budget aren't mechanically checkable, so
none was added rather than faking coverage with a check that wouldn't mean
anything.

## PRE-COMMIT CHECKLIST (updated v24.8-OPTIMAL)
- [ ] Gate 1: compiles
- [ ] Gate 4: no unguarded force-unwraps
- [ ] Gate 11: no untagged hardcoded UI values
- [ ] No API keys or secrets in tracked files
- [ ] No `print()` in non-debug builds (use AppLogger)
- [ ] PROGRESS.md and CHECKPOINT.md are updated
- [ ] UX copy follows verb-first / motivational / actionable patterns

---

## GATE 15 — Design Direction Locked (Phase 2.5 → 3) — NEW v25.0
> Build-time counterpart to **PRD-G-14 "Premium Aesthetic Direction Locked"**,
> which the PRD declares in its gate table but never defines in any section.
> Without this gate the framework has no artifact between a token dump
> (`design-system.md`) and Swift code, so every visual decision defaults to the
> checklist floor.

**Blocking.** Phase 3 may not start until it passes.

```bash
bash scripts/design-direction-check.sh
```

**Pass criteria** — `.claude/context/design-direction.md` exists and every one
of these 6 headings is present, non-empty, and free of `[placeholder]` text:
```
[ ] ## Visual Thesis            one sentence, names a metaphor, not an adjective
[ ] ## Reference Set            >=3 shipping apps, each with the SPECIFIC borrowed device
[ ] ## Type & Density Decision  chosen scale + density, each with a JTBD reason
[ ] ## Signature Moment         the one screen that must be memorable, and why
[ ] ## Anti-Patterns            >=5 things this app will explicitly NOT do
[ ] ## HIG Anchors              >=3 fetched HIG sections, URL + the rule taken from each
```
Banned in the Visual Thesis line (auto-checked): modern, beautiful, clean,
sleek, intuitive, seamless, elegant, premium. They describe nothing, and are
exactly what PRD-G-14 was written to forbid.

---

## GATE 16 — Visual Verification (Phase 4 per feature · Phase 6 all screens) — NEW v25.0
> Full procedure: `.claude/rules/ux-hig-enforcement.md` GATE UX-7. Short
> version: this framework has shipped screenshot capture and `visual_diff.py`
> in the `ios-simulator` skill all along and never once invoked them from a UI
> gate. Claude has been reviewing its own UI by reading source code.

```bash
bash scripts/ui-visual-capture.sh <Scheme> <ScreenName>
```
**Pass criteria**: 4 renders captured (Light/Dark x Default/AX5) and **actually
opened with the Read tool**, then compared against
`.claude/context/design-direction.md`. A capture that is never looked at does
not satisfy this gate.

---

## GATE 17 — Project Manifest In Sync (Phase 2+) — NEW v25.1
> Up to v24.14 nothing in this framework created or maintained an Xcode
> project. `grep -rn "xcodeproj|pbxproj|XcodeGen|Tuist"` across docs/,
> .claude/commands/ and scripts/bootstrap.sh returned **zero hits**; the only
> matches anywhere merely *located* an existing project. For an autonomous
> loop writing dozens of Swift files, "file on disk, not in target" was an
> unhandled and very common failure.

```bash
test -f project.yml || { echo "⊘ INCONCLUSIVE: no project.yml (see docs/XCODE_PROJECT.md)"; exit 78; }
xcodegen generate --spec project.yml
git diff --exit-code --stat -- '*.xcodeproj' 2>/dev/null || true
xcodebuild -list -project *.xcodeproj >/dev/null
```

**Pass criteria**: `xcodegen generate` succeeds and `xcodebuild -list` reports
the expected scheme.

Because `project.yml` declares `sources:` by **directory**, a newly written
Swift file joins the target automatically — there is no per-file registration
step to forget. That is the entire reason for choosing XcodeGen here.

**The `.xcodeproj` is generated.** Never hand-edit it; `.gitignore` should
carry `*.xcodeproj/`. If you need to change build settings, change
`project.yml`.

---

## GATE 18 — Aesthetic Verdict (Phase 6.8) — NEW v25.2

> **The first gate in this framework that a screen can fail for being ugly.**
>
> Inventory of what came before, all of which a correct-but-generic screen
> passes cleanly: GATE 10 greps 7 banned string literals. GATE 11 greps for
> hardcoded sizes/colours — token compliance. GATE 12 measures tap targets.
> GATE 13/14 are manual self-attestation. GATE 15 checks the direction
> *document*, never the code. GATE 16 reads renders, but is scored by the same
> context that wrote them. `/review`'s "Layer 4 — Emotion & Animation" is
> eight presence checks: is `scaleEffect` there, is the haptic there, is the
> 50ms stagger there, is `AppMotion` used.
>
> Presence of a token is not quality, and an author is not a reviewer. This
> gate adds the two things that were missing: a **separate context** doing the
> judging, and a **fail path** that stops the pipeline.

```bash
# Executed as a subagent dispatch, not a shell script — see
# docs/workflow/PHASE_6.md TASK_6.8 for the full procedure and return shape.
#
#   @ui-reviewer  (model: opus · effort: high · tools: Read, Grep, Glob, Bash,
#                  WebFetch — NO Write, NO Edit, by construction)
#
# Preconditions, checked in this order:
test -f .claude/context/design-direction.md || { echo "⊘ INCONCLUSIVE: no design direction to judge against (FW-GATE-15)"; exit 78; }
xcrun simctl list devices >/dev/null 2>&1        || { echo "⊘ INCONCLUSIVE: no simulator host — cannot render"; exit 78; }
```

**Pass criteria** — per screen, `@ui-reviewer` returns `VERDICT: PASS` with:
- Visual thesis expressed (not merely "no violations found")
- Zero listed anti-patterns present
- Measured density matches the decided density
- The single signature moment present and **not** genericised by TASK_6.1's
  "extract any repeated UI to a Component" sweep — check the GATE 8 exception
  list in `design-direction.md` before accepting any Phase 6 refactor

**Fail path** — the main loop (never the subagent; single-writer rule) appends
each finding to `PROGRESS.md` as a real `⏳ PENDING` task, citing the violated
direction bullet, with the Context column pointing at
`context/design-direction.md`. **Phase 7 does not start with an open FAIL.**
Bound by `MAX_GATE_RETRIES = 2` per screen (`go.md` 0.1d): a third failure is a
direction problem, not a code problem — re-read the thesis before touching the
View again.

**Three outcomes, deliberately** — PASS / FAIL / **INCONCLUSIVE (exit 78)** via
`scripts/lib/gate-preflight.sh`. A gate with no simulator host, or no direction
document, must not collapse into a pass. That collapse is the exact bug class
v25.1 built the preflight library to retire, and it had occurred in five
places. `scripts/gate-selfaudit.sh` covers this gate too.

**Known limitation** — `scripts/ui-visual-capture.sh`'s `xcrun` path has never
been executed on a real macOS host (`docs/WORKING-EFFICIENTLY.md` §6). Until it
has, this gate will honestly report INCONCLUSIVE rather than pass. Verify it
once manually before relying on the verdict.
