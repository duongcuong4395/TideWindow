# CHANGELOG v26.1 — Audit Remediation

**Released 2026-08-07.** Remediation of the v26.0 two-pass audit (`review7.md`,
with `review6.md` as secondary). Twenty findings F-01 … F-20, plus two found
during remediation (F-21, F-22) and fourteen found while verifying the rest.

Every row below carries an **executed** before/after. Nothing here is claimed on
the strength of a code read. Where re-verification contradicted the audit, the
measurement wins and the difference is stated.

---

## Status summary

| # | P | Finding | Status |
|---|---|---|---|
| F-01 | P0 | Three competing PROGRESS.md schedules | **Fixed** |
| F-02 | P0 | `ui-visual-capture.sh` never installed or launched the app | **Fixed** |
| F-03 | P0 | `ci-checks.sh` ignored seven `--section` flags | **Fixed** |
| F-04 | P0 | PostToolUse prompt hook fired on every write | **Fixed** |
| F-05 | P1 | `AppAnimation`: 8 hardcoded springs, PRD tokens unused | **Fixed** |
| F-06 | P1 | `gate-run.sh --phase` did not propagate the worst rc | **Fixed** |
| F-07 | P1 | `ui-visual-capture.sh` returned 3, not 78 | **Fixed** |
| F-08 | P1 | Unset `$SCHEME`/`$SCREEN` killed `gate-run.sh` silently | **Fixed** |
| F-09 | P1 | `rules/quality-gates.md` — 17.9 KB unscoped stale catalog | **Fixed** |
| F-10 | P1 | Six blocking `inline` gates returned PASS having evaluated nothing | **Fixed** |
| F-11 | P2 | `design-direction-check.sh` counted bullets only | **Fixed** |
| F-12 | P2 | FW-11 token ban had no signature-moment exception | **Fixed** |
| F-13 | P2 | `init-prd.md` "v4.3 ADDITIONS" block | **Fixed** |
| F-14 | P2 | Embedded `iOS-Framework-v26/v5-EN/` archive | **Not reproducible** |
| F-15 | P2 | `commands/README.md` undercounted and omitted two commands | **Fixed** |
| F-16 | P2 | "27–28 sections, 13 gates" contradiction | **Fixed** |
| F-17 | P3 | `conformance.sh` §3 tests citation, not reachability | **Fixed** |
| F-18 | P3 | `ci-checks.sh` scanned `.` instead of `$SCAN_ROOT` | **Fixed** |
| F-19 | P3 | CLAUDE.md footer counts wrong | **Fixed** |
| F-20 | P3 | Reduce Transparency absent from the material path | **Partial** |
| F-21 | P0 | `Bash(git commit*)` matcher never fired; `pre-commit.sh` dead | **Fixed** |
| F-22 | P0 | Hook layer inert on macOS — no `timeout` binary | **Fixed** |

**18 Fixed · 1 Partial · 1 Not reproducible.**

---

## P0

### F-01 — One PROGRESS.md generator

Three schedules disagreed: `ensure-session.sh`, `init-prd.md`, and
`docs/BUILD_WORKFLOW.md`'s slice index. Phase 3.5, TASK_6.7 and TASK_6.8 existed
in the design and appeared in no generated plan, so the entire v25.2+v26
investment stayed documentation.

`scripts/gen-progress.sh` is now the single generator, emitted from the slice
index. Both `init-prd.md` and `ensure-session.sh` call it; `go.md` reads it.

### F-02 — `ui-visual-capture.sh` verified a screen it never launched

The script called `shoot()` against whatever the simulator happened to be
showing. It now runs `simctl install` and `simctl launch` with a `-screen`
launch argument, so FW-16/18/19 photograph the screen they name.

### F-03 — `ci-checks.sh` ignored seven of eight `--section` flags

`--force-unwrap --a11y --placeholders --architecture --copy --tokens
--tap-targets` all fell through to a full-tree sweep. Seven gated tasks each ran
the whole suite and reported on all of it.

Flag parsing added, registry repointed. Verified: an unknown section is now
rejected rather than silently running everything —

```
$ bash scripts/ci-checks.sh --section nope
Unknown --section 'nope'
  valid: force-unwrap a11y placeholders architecture copy tokens tap-targets motion-tokens
```

**Found while fixing:** the window-scanning awks analysed only the *first* file
per run regardless of how many matched.

### F-04 — PostToolUse prompt hook fired on every write

The View glob lived in the hook's instruction text, not its matcher, so every
`CHECKPOINT.md` and `PROGRESS.md` write paid for a model call that returned
`ok:true`. The audit's estimate — ~240 wasted calls per 20-feature build — was
the single largest avoidable token line in the pipeline.

The filter now lives in the hook's `if` clause:

```json
{"type":"prompt","async":true,"timeout":30,"if":"Write(**/*View.swift)", ...}
```

**F-21, found here.** `matcher: "Bash(git commit*)"` never matched anything —
PreToolUse matchers take a tool name, not a tool-plus-argument pattern.
`.claude/hooks/pre-commit.sh` had never executed. Matcher corrected to `Bash`
with the command test inside the hook.

### F-22 — The hook layer was inert on macOS *(new, P0)*

`lib-hook-input.sh` read stdin through `timeout 2 cat`. **macOS ships no
`timeout` binary** and no `gtimeout` without coreutils. Every hook that read
structured input got the empty string and exited as a no-op. Reproduced:

```
timeout 2 cat <<< '{"a":1}'   ->  ''          (len 0, command not found)
```

Replaced with a portable read. This is why F-04's fix could not have worked
alone — the hooks it corrected were not running at all on this platform.

---

## P1

### F-05 — `AppMotion` generated from the PRD

`emotion-design/SKILL.md` hardcoded eight springs. Four **contradicted** the PRD
(`cardTap 0.4/0.7` vs PRD `card 0.35/0.80`; `appear 0.5/0.8` vs `navigation
0.4/0.86`; `modalSlide 0.45/0.85` vs `modal 0.5/0.88`; `success 0.6/0.5` vs
`0.4/0.5`), the PRD's `list` spring had no equivalent, `AppDuration` did not
exist, and SkeletonView ran 1.2s against the PRD's 1.60s. Section 0.5.5 derived
motion personality per app; eight constants overwrote it in every build.

`scripts/gen-motion-tokens.sh` now derives `AppMotion.swift` from PRD §14.1.
Verified end to end: generate → `--check` **0** → hand-edit → `--check` **1**.

Re-verification differences: the reference count was **53**, not 32. `AppMotion`
was already the v26 name in four protected surfaces. A **third** motion table
was found in `PHASE_3.md` and a **fourth** in `swift-patterns.md`. Twelve
checklists demanded `UIAccessibility.isReduceMotionEnabled` — a UIKit global
SwiftUI does not observe, so the View never re-renders when the setting changes
(PRD rule H-04 says `@Environment(\.accessibilityReduceMotion)`).

### F-06 — `--phase N` accumulates exit codes

A phase sweep returned the *last* gate's code. Precedence is now FAIL(1) >
INCONCLUSIVE(78) > PASS(0), so a phase can report failure for the first time.

### F-07 / F-08 — 78, and a runner that no longer dies silently

`ui-visual-capture.sh` returned 3 for "no simulator", which the retry budget
consumed as a real FAIL. Now 78 via `gate-preflight.sh`.

`gate-run.sh` runs under `set -u`, and check strings are **templates**. FW-16's
is `bash scripts/ui-visual-capture.sh $SCHEME $SCREEN`. With `SCHEME` unset,
eval was a fatal shell error: the runner died printing **one dim header and
exit 1**, indistinguishable from a failing UI. Unset template variables are now
detected before eval and reported as 78 naming the missing variable.

**Found while fixing:** `gate-run.sh` discarded all check output with
`>/dev/null 2>&1`, so every FAIL was a bare exit code with no diagnosis.

### F-09 — `rules/quality-gates.md` → pointer

17,878 B · 369 lines · **no `paths:` frontmatter**, therefore loaded into every
session at roughly 4,469 tokens. It carried full GATE 1–18 bodies and mentioned
**FW-19 zero times** — a gate that shipped in the same release. Two catalogs,
one maintained.

Now 2,180 B · 47 lines · ~545 tokens, pointing at
`.claude/gates/registry.json`. Former text preserved unmaintained at
`docs/archive/quality-gates-catalog-v26.0.md`.

**Saving: ~3,925 tok/session.** The audit said ~4,470; a pointer still costs
~545.

### F-10 — Six blocking gates that evaluated nothing

UX-1 … UX-6 are all `"blocking": true`. Every one printed a dim "enforced inline
by the phase task text" line and **exited 0**. That is the registry's own
outcomes contract inverted: "the check ran and the condition held", returned for
a check that did not run.

`type:inline` means a human or model enforces it from the task text — which a
shell runner cannot observe, and which is the definition of INCONCLUSIVE.

| gate | v26.0 | v26.1 |
|---|---|---|
| UX-1 … UX-6 (blocking) | **0 (PASS)** | 78 |
| UX-7 | 0 | 78 |
| FW-9 (retired) | 0 | 0 — correct, non-blocking bookkeeping |

---

## P2

### F-11 — Anti-patterns counted by format, not by content

`grep -cE '^\s*[-*]'` counted bullets only. The real trigger is sharper than the
audit stated: **PRD §0.5.7 ships anti-patterns as a table**, and
`/design-direction` STEP 1b merges §0.5 in — so the PRD-merge path scored **0
while displaying six prohibitions** and blocked Phase 3.

Replaced with an awk counter handling bullets, ordered items and table rows.
Header rows are discounted by rewinding when a separator row is seen (no keyword
list; handles multiple tables). `[ ]` cells are rejected so a wholesale template
copy still fails.

| fixture | before | after |
|---|---|---|
| bullets (6) | 6 · rc=0 | 6 · rc=0 |
| **same 6 as a table** | **0 · rc=1 BLOCKED** | 6 · rc=0 |
| ordered `1.` list | 0 · rc=1 | 6 · rc=0 |
| two tables in one section | 0 · rc=1 | 6 · rc=0 |
| unfilled PRD 0.5.7 template | 0 · rc=1 | **0 · rc=1** (guard holds) |
| 3 real rows | 0 · rc=1 | **3 · rc=1** |
| shipped `example-design-direction.md` | 7 · rc=0 | 7 · rc=0 |

### F-12 — The FW-11 exception, keyed to the signature moment

The audit asked for an exception "keyed to the signature moment". The hatch
**could not be keyed**: `grep -v '//'` exempted any commented line, so
`// just a note` after a hardcoded size was as good as a design rationale.
v26.0 counted **1 of 4** real violations.

| line | v26.0 | v26.1, no SM | SM declared | SM empty |
|---|---|---|---|---|
| bare `.font(.system(size: 34))` | counted | counted | counted | counted |
| `… // just a note` | **exempt (hole)** | counted | counted | counted |
| `… // DESIGN: signature — <reason>` | exempt | counted + reason | **exempt** | counted + reason |
| `… // DESIGN: x` (bare tag) | exempt | counted + reason | counted + reason | counted + reason |
| whole line commented out | exempt | exempt | exempt | exempt |
| **total** | **1** | **4** | **3** | **4** |

New skill `.claude/skills/ui/signature-effects/` (+ `references/metal-shaders.md`),
reachable from `feature-algorithm.md` and `PHASE_6.md` — deliberately avoiding
the liquid-glass failure mode of being indexed but untriggerable.

> **Self-inflicted regression, caught by executing the clean case.** I replaced
> `wc -l | tr -d ' ' || true` with `grep -c .`. `grep -c` exits 1 on zero
> matches, and this file runs `set -euo pipefail`, so a **clean** tree aborted
> `ci-checks.sh` mid-section. The `|| true` is load-bearing. Reading the diff
> would not have found this.

### F-13 — `init-prd.md` "v4.3 ADDITIONS" deleted

All three claims verified wrong, and **every section integer is off by one**:

| the block says | actually is |
|---|---|
| Section 12 = components | Section 12 = SCREENS & NAVIGATION |
| Section 13 = animation | Section 13 = REUSABLE COMPONENT CATALOG |
| Section 14 = security | Section 14 = MOTION LANGUAGE & EMOTION CONTRACT |

Its Phase 6 list is 6.0–6.5; the real slice is 6.0–6.8. Following it omits
TASK_6.6/6.7/6.8 — and **6.8 is the FW-18 aesthetic verdict gate**. Stronger
than the audit's "wasted tokens" framing.

523 → 472 lines. **~367 tok/run** (audit estimated ~1,200).

### F-14 — Not reproducible

The audit reports an embedded `iOS-Framework-v26/v5-EN/` copy with a 41-line
`Instructions.txt` diff. **It is not in this working root.** No such directory,
one `Instructions.txt` total (Archive 1's), no archives. The only `v5-EN`
strings are prose in `CHANGELOG.md:454` and `README.md:226` naming the PRD
generator edition. No fix invented.

### F-15 — `commands/README.md` regenerated

Claimed "19 variants, 12 base commands" against 14 files on disk. The two
missing were `/design-direction` — the **blocking** Phase 2.5 gate — and
`/rollback`, the loop's only undo: the two a reader is most likely to need. It
also advertised three variants that exist in no command file: `/go --swift6`,
`/review --security`, `/release --testflight`.

Regenerated from the directory: **14 base commands, 35 flag variants**, all
extracted from the command files themselves.

### F-16 — 27 sections, 14 gates

Both archives disagreed with themselves. Ground truth, measured on both sides:

- **27 sections.** The MASTER-PROMPT's own enumerated OUTPUT CONTRACT lists
  Section 0 → Section 26 (27 entries); the template has 27 `## Section N`
  headings. Every "28 sections + Section 0" claim was off by two.
- **14 gates.** The template's gate table has 14 rows, G-01 → G-14, and says
  "14" in three places — while three other lines said 13.

The audit's "pick 27 and propagate" is right on sections. On gates it framed
13-vs-14 as the ambiguity; it is not ambiguous, and **14** is correct.

Corrected in 18 live claims across five files (Archive 2: `init-prd.md`,
`FRAMEWORK-BRIDGE.md`; Archive 1: `Instructions.txt`, MASTER-PROMPT, template).
Version-history lines describing earlier editions were left alone — those are
correct history, the same convention `version-check.sh` already applies.

Verified no structural change: section headings, gate-table rows and all nine
Section 0.x subsections **byte-identical** to baseline.

---

## P3

### F-17 — Reachability is now checked, not citation

`conformance.sh` §3 asks *"is this gate id **cited** in workflow prose?"* —

```bash
grep -rqE "\b${id}\b|FW-GATE-${num}\b|GATE ${num}\b" docs/workflow/*.md …
```

A citation is not a schedule. `/go` SECTION 2.1 takes its next task from
PROGRESS.md, so a gate whose phase has no row there cannot run regardless of how
many files mention it. That is how FW-18 and FW-19 shipped unreachable while
conformance reported 60/60 green.

The remediation spec assigned this finding to no step because the fix landed in
`conformance.sh`, which is frozen. F-01 made it addressable elsewhere: with
`gen-progress.sh` as the single generator, reachability became mechanically
answerable, and the natural home is `gate-selfaudit.sh` §11 — the silent-pass
audit, which is exactly what an unreachable-but-green gate is.

Every live gate's declared phase must now appear either in the generated
`PHASE_ORDER` or as a task row (the granularity `/go` schedules at). `"all"` is
exempt by design.

**The invariant test — reproducing the original defect.** Drop `TASK_6.8` from
`PHASE_6.md`, the exact v26.0 condition:

```
scripts/conformance.sh      rc=0     ← green, on a tree where FW-18 cannot run
scripts/gate-selfaudit.sh   rc=1
  ❌ FW-18 declares phase 6.8 — gen-progress.sh emits no row for it,
     so /go can never schedule it (cited in prose is not the same as reachable)
```

Control: a gate declaring a nonexistent phase 99 is caught the same way. Both
restored; clean tree returns 0.

### F-18 — Twenty bare-`.` scans, not two

The audit cited "L283, L291". There were **20**. `SCAN_ROOT` was resolved,
announced to the user, and then ignored by every scan. Reproduced with cwd dirty
and `APP_DIR` clean:

```
✅ Scanning 1 Swift file(s) under '/…/f12clean'      <- announced
❌ print() in production code: 1 occurrences         <- read a different tree
❌ DispatchQueue.main found: 1
❌ NavigationView found: 1
⚠️  AnyView() found: 1
❌ NSLocalizedString() found: 1                       rc=1
```

After: same command → `rc=0`. Inverted control (cwd clean, `APP_DIR` dirty) →
`rc=1` with violations correctly attributed. `SCAN_ROOT` references 18 → 38.

### F-19 — Counts that are now checked, not asserted

Every count was worse than audited:

| claim | audit said | actually | now |
|---|---|---|---|
| scripts | 25 | **30** | 30 |
| workflow slices | 12 | **13** | 13 |
| path-scoped rules | 7 | **9** | 9 |
| commands | 12 | **14** | 14 |
| CLAUDE.md status box | — | **v25.2** | v26.1 |

The deeper problem was that `metadata.scripts`, `metadata.workflow_slices` and
`metadata.gates` sat in a self-audit block that **nothing compared against
reality**, and every count written in English drifted freely.

`scripts/version-check.sh` now validates all three against disk, plus six prose
claims and a per-command README row check. Mechanism-tested by breaking each:

```
✗ CLAUDE.md scripts claims 25, reality is 30
✗ commands/README base count claims 12, reality is 14
✗ commands/README.md does not document: /rollback
```

> The row check's first draft used `grep -F` and **passed after I deleted the
> `/rollback` row** — the prose paragraph above the table still named the
> command. A check satisfied by prose is not checking the table. Re-anchored to
> `^| \`/name\` |`.

### F-20 — Partial

**The audit's premise is wrong.** It reports `grep -ri "reduce transparency"` =
0 hits in both archives. Archive 2 has **63**, including a complete
`swift-accessibility/references/display-settings.md` section with the correct
`@Environment(\.accessibilityReduceTransparency)` API.

The substance holds: the *enforcement* path had none. `ux-hig-enforcement.md`
0 mentions, `swiftui-liquid-glass/SKILL.md` 0 — the rule that governs Views and
the skill that actually applies materials. Both now covered, with the H-04 trap
named explicitly: `UIAccessibility.isReduceTransparencyEnabled` is a UIKit
global SwiftUI does not observe.

**Deferred half:** the audit also specifies one row in **Template Section
0.5.6**, which the remediation spec places on the do-not-modify list (all nine
subsections). Not applied. The patch is one table row stating that every
material/blur surface named in 0.5.6's premium-signal checklist declares its
opaque Reduce Transparency fallback.

---

## Cut List (STEP 9f)

| Cut | Result | Measured | Audit estimate |
|---|---|---|---|
| `Instructions.txt` L44–83 | Trimmed | ~369 tok/gen | ~500 |
| MASTER-PROMPT L1177–1264 | Cut | ~1,550 tok/PRD | ~2,000 |
| MASTER-PROMPT L1055–1140 | **Not applied** | — | ~800 |
| Template 0.1 + 0.2 | Cut + trimmed | ~606 tok/PRD | ~650 |

**Total removed from Archive 1: 10,037 bytes / ~2,509 tokens.**

`prd-contract-check.sh` resolves the same **14 blocks** before and after —
identical set, rc=0 both. Section 0.5 byte-identical; Template 14.1's Derivation
note intact; 27 headings; subsections still 0.1 → 0.5. Nothing renumbered.

**Why L1055–1140 was not cut.** The audit made it conditional on "verify
`swift-patterns.md` covers each mapping before cutting." It does not: 7 of the
12 named artefacts are absent from `swift-patterns.md`, and `AnalyticsService`,
`MilestoneService` and `NotificationScheduler` appear **nowhere in Archive 2**.
Cutting would delete the only specification of those three service contracts to
save ~800 tokens.

Also corrected in passing: the MASTER-PROMPT's retained footer identified the
file as "iOS PRD Ultimate **v6.2**" in a file named v6.3.

---

## Found during remediation, not in the audit

1. **`ci-checks.sh` window-scanning awks analysed one file per run** regardless
   of how many matched. *(fixed, F-03)*
2. **`gate-run.sh` discarded all check output**, so every FAIL was a bare exit
   code. *(fixed, F-07/F-08)*
3. **`gate-run.sh` swallowed every script-gate INCONCLUSIVE.** `eval "$CHECK"`
   ran the check in the runner's own shell, so a check ending in `exit 78`
   killed gate-run.sh before the verdict line — 56 bytes of header, rc=78, no
   reason, and a leaked temp log per run. Since `exit 78` is the documented way
   for a script gate to report INCONCLUSIVE, the runner ate exactly the outcome
   this release exists to surface. *(fixed — subshell)*
4. **FW-17 reported FAIL for "cannot evaluate".** `xcodegen generate --spec
   project.yml` with no `project.yml` and no `xcodegen` installed → exit 127 →
   FAIL. Now preflights both, each with its own reason → 78. Phase 3
   consequently moved 1 → 78: FW-17 was its only FAIL, and "no Swift app here"
   is not a failing phase. Registry schema shape unchanged.
5. **`gen-motion-tokens.sh` hung forever.** `--check`, `--out` or `--prd` as the
   last argument → `shift 2` with one argument left fails and shifts nothing;
   no `set -e`, so the parser spins. `rc=137` after SIGKILL, **zero output**. A
   hang is worse than any verdict — not PASS, FAIL or INCONCLUSIVE — and there
   is no `timeout` binary on macOS to bound it (F-22). *(mine, from F-05)*
6. **FW-7 was permanently red on this repo.** It scanned a bare `docs/`: 64
   hits, 30 in `docs/archive/` and 29 in `PHASE_3.md`, where `[AppName]` **is**
   the instruction template. Phase 11 writes only to `ProjectDocs/`. Retargeted:
   78 here, 0 on a clean generated suite, 1 on a real placeholder.
7. **A third motion table in `PHASE_3.md`, a fourth in `swift-patterns.md`**;
   SkeletonView 1.2s vs PRD 1.60s. *(F-05 extension)*
8. **Twelve checklists demanded `UIAccessibility.isReduceMotionEnabled`** — the
   UIKit global SwiftUI does not observe. *(H-04 violation)*
9. **Registry self-duplication:** UX-1 ≡ FW-13, UX-2 ≡ FW-14, UX-7 ≡ FW-16.
   Recorded in `note` fields; **not resolved** — deduplicating changes how many
   gates exist, which is a stop condition.
10. **Protected-file staleness, not applied.**
    `.claude/gates/prompts/view-authoring-check.md:8` still asks "is
    `AppAnimation` used?" — a type v26 renamed to `AppMotion`. The rubric sends
    the reviewing model looking for something that no longer exists. The patch
    is one word. `.claude/gates/prompts/*.md` is on the do-not-modify list, so
    it is recorded rather than applied.
11. **The FW-11 `// DESIGN:` hatch was unkeyed** — any comment exempted a
    violation. *(became F-12's precondition)*
12. **F-18 is 20 sites, not 2.**
13. **F-13's severity is structural, not token count** — the block's Phase 6
    list omits the FW-18 gate task.
14. **CLAUDE.md counts worse than audited** — 25→30, 12→13, 7→9, 12→14.

---

## Token and time savings vs the audit's estimate

| item | audit | measured | basis |
|---|---|---|---|
| `rules/quality-gates.md` → pointer | ~4,470 tok/session | **~3,925** | 17,878 B → 2,180 B; the pointer still costs ~545 |
| `init-prd.md` L497–545 | ~1,200 tok/run | **~367** | 1,470 B removed |
| MASTER-PROMPT bridge + changelogs | ~2,000 tok/PRD | **~1,550** | 6,437 B → 238 B |
| Template 0.1 + 0.2 | ~650 tok/PRD | **~606** | 3,985 B → 1,561 B |
| `Instructions.txt` L44–83 | ~500 tok/gen | **~369** | 2,561 B → 1,085 B |
| MASTER-PROMPT execution hints | ~800 tok/PRD | **0** | not cut — precondition failed |
| PostToolUse hook | ~240 calls/build | *structural* | fixed; call count needs a real 20-feature build |
| Seven redundant `ci-checks.sh` sweeps | ~10× output/gate | *structural* | fixed; each gate now runs one section |

**Recurring: ~3,925 tok/session** (F-09) · **~2,509 tok per PRD generation**
(Cut List) · **~367 tok per `/init-prd` run** (F-13).

The audit's estimates ran **~25% high** on every measured item, consistently in
the same direction: it costed the deleted bytes and not the pointer that
replaces them. The two structural wins — the hook matcher and the section flags
— are the larger effect and remain unquantified, because honestly quantifying
them needs a real 20-feature build, not a fixture.

The two **P0 corrections not in the audit** (F-22's inert hook layer, and
gate-run.sh eating every script INCONCLUSIVE) matter more than any token line:
before them, part of the enforcement layer this framework is built around was
not running, and another part was running but unable to report.

---

## Verification state at release

```
scripts/version-check.sh     rc=0    (was 3 failures)
scripts/conformance.sh       rc=0    58 checks · 0 failed · 6 warnings
scripts/gate-selfaudit.sh    rc=0    11 sections incl. gate reachability (F-17)
scripts/sync-plugins.sh      rc=0    36/36 mirrored skills in sync
scripts/prd-contract-check.sh rc=0   14/14 blocks resolved
```

All 26 gates return a defined outcome; no gate returns PASS without having
evaluated its condition. Phase sweeps: 2.5→1 · 3→78 · 4→1 · 6→78 · 6.8→78 ·
7→1 · 11→78, on a tree with no Swift application — which is the correct reading
of this repository.

> **Method note.** Fixtures for F-05, F-11, F-12, F-18 and FW-7 live in the
> session scratchpad and were rebuilt from scratch when `/tmp` was reaped
> mid-session; every table above was regenerated against the rebuilt fixtures,
> not copied forward from an earlier run.
