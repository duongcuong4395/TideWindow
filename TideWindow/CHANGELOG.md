# CHANGELOG — iOS Claude Code Framework

## v26.7 — 2026-08-10 · One borrowed tool, one borrowed idea, and a helper that resynced a fifth of what it broke

Both come from the external-skills review. Neither is installed wholesale: the
tool is vendored with provenance, and the idea is rewritten for this platform.

### NEW — `skill-creator`, vendored opt-in (`.claude/skills-optional/meta/skill-creator/`)

Anthropic's official skill-authoring and evaluation skill, Apache 2.0, pinned at
upstream commit `f17010c` (2026-08-07). Opt-in count 25 → **26**; resident count
unchanged, so it costs **zero** context until enabled.

This framework hand-writes 60 skills with no authoring standard and no way to
test whether a `description` triggers when it should. `claude plugin eval` has
been in the installed CLI the whole time and has never been used. skill-creator's
description-optimisation loop targets exactly the problem the 1,536-character
skill-listing cap creates.

**Read before importing, as the review said to.** Not a line-by-line audit of all
2,368 lines of Python, but a targeted one, recorded in `VENDORED.md`:

- Apache 2.0, `LICENSE.txt` preserved unmodified as the licence requires.
- No `shell=True`, `os.system`, `eval()`, `exec()`, `__import__`, `rmtree`, or
  network calls beyond `webbrowser.open`.
- Three `subprocess` sites, all list-form. Two spawn `claude -p`. The third,
  `eval-viewer/generate_review.py::_kill_port()`, runs `lsof -ti :<port>` and
  sends **SIGTERM to whatever is listening on that port** — it is cleaning up its
  own viewer, but it is not scoped to processes it started. Worth knowing before
  running the eval viewer on a machine with a long-lived server on that port.

`VENDORED.md` also records that this is a copy, that upstream will move, that
nothing here will notice, and the exact `diff` command to re-sync. Inventing a
drift detector for one opt-in skill would cost more than the drift.

### NEW — `.claude/rules/minimalism-ladder.md`, path-scoped to `**/*.swift`

Seven rungs before writing a new type: *does this need to exist → already here →
standard library → native platform feature → existing dependency → one line at
the call site → only then write the minimum.* Rules 10 → **11**, path-scoped
9 → **10**.

Adapted from `DietrichGebert/ponytail` (MIT). Only the ladder transfers — its
measured 54%/22% figures were taken on a FastAPI + React codebase, so they are
not repeated as a claim. Rung 4 is rewritten for this platform (`.searchable`,
`.refreshable`, `.swipeActions`, `ShareLink`, `PhotosPicker`, Observation,
SwiftData), which makes it the earlier half of UX-3's existing ban on
re-implementing system controls.

The rule states its own limits: it does **not** override the mandatory patterns
in `swift-patterns.md`, and it does not licence skipping the four-state async
pattern. It also names the genuine tension with `performance.md`'s "extract
subviews aggressively" and resolves it — extract when a thing is used twice or
the body stops reading as one idea, not to satisfy a line count.

---

### F-33 — `skills-optional.sh` resynced one of five copies of the same number

**Found by round-tripping the new skill rather than assuming it worked.**

`--enable` calls `resync_registered()`, which updates `settings.json`'s
`skills.registered` and stops. The same two counts are also asserted in
`settings.json:metadata.skills`, CLAUDE.md's SKILLS heading, CLAUDE.md's footer
and README.md's "Numbers at a Glance" — all five policed by `version-check.sh`
since v26.4.

So the documented way to enable a skill left the tree failing its own release
gate, for doing exactly what the script exists to do:

```
$ bash scripts/skills-optional.sh --enable skill-creator
$ bash scripts/version-check.sh
✗ skills.registered (61) matches, but…
✗ Skills, resident claims 60, reality is 61   (README.md)
✗ Skills, opt-in claims 26, reality is 25     (README.md)
✗ metadata.skills says 60, reality is 61
```

A move operation that updates a fifth of the state it invalidates is the same
defect shape as everything else in this changelog, wearing a helper's clothes.
`resync_counts()` added; `metadata.skills` folded into `resync_registered()`.
Verified green in both directions:

```
--enable  skill-creator  → All checks passed
--disable skill-creator  → All checks passed
```

Worth noting *why* this was invisible: nothing had been moved between the two
sets since v26.2 created them, so the script's incompleteness had never met
v26.4's table check. The two features were correct in isolation and wrong
together — which is the seam class v26.2 built `conformance.sh` §8 for, one
layer out.

---

## v26.6 — 2026-08-10 · FW-18 gets a cheap half, and the drift checker learns the other spelling

### F-31 — aesthetic tells, ported from impeccable

FW-18 is the only gate a screen can fail for being generic, and it has always
been `type: agent` — a subagent looking at rendered pixels. That is the right
authority for composition, and it is an expensive way to discover that a screen
uses system blue.

`bash scripts/ci-checks.sh --section tells` is the cheap half. Eight detectors,
grep-speed, registered as FW-18's `static_check` (the same shape as FW-19's
`artifact_check`). The registry entry stays `type: agent`; this runs first.

**The distinction that makes it worth having.** FW-11 already catches values the
author *invented* — a hex, a point size, a spring constant. Nothing caught the
opposite failure:

```
FW-11  you made a number up          -> hardcoding
FW-18  you accepted every default    -> defaulting
```

Detectors, each failing per instance and sanctionable with the existing
`// DESIGN: <reason>` tag:

| Detector | The tell |
|---|---|
| Default accent as the app's colour | `.tint(.blue)` / `.accentColor` — the colour nobody picked |
| Unstyled prominent button | `.buttonStyle(.borderedProminent)` without `PrimaryButtonStyle`'s motion + haptic contract |
| Default drop shadow | `.shadow(radius:)` with no colour or offset |
| Cliche hero symbol | `sparkles`, `wand.and.stars`, `star.fill`, `checkmark.circle.fill`, `bolt.fill` |
| AI-palette gradient | a gradient combined with purple/pink/indigo/mint/teal/cyan |

Plus three **warnings** where a decision looks unmade rather than made wrongly —
bare `.padding()` outnumbering valued padding, stacks without `spacing:`, and
material used on more surfaces than there are screens. Those are ratios, and the
threshold is a judgement only `@ui-reviewer` can make with the direction
document in hand, so they warn.

**Ported from the idea in `pbakaus/impeccable` (Apache 2.0)**, which ships 59
deterministic detectors for AI design tells in CSS. None of its rules transfer —
they read stylesheets — so these are rebuilt against SwiftUI source. Eight, not
fifty-nine: this is a first tranche.

**Proven both directions.** A new fixture screen,
`.claude/gates/fixtures/HarnessApp/.../DefaultsScreen.swift`, is labelled,
44pt-targeted, Dynamic-Type-clean and fully tokenised — it passes FW-4, FW-6,
FW-11 and FW-12 without a finding — and trips five tells. Framework-idiomatic
code (`AppColors`, `PrimaryButtonStyle`, explicit spacing) trips none.

The gradient detector is deliberately narrowed to the cliche palette: Pattern 8's
`SkeletonView` is a **mandated** `LinearGradient` over `systemGray`, and a
detector that fires on the framework's own required shimmer would cry wolf on
every app it builds. Verified silent against Pattern 8 verbatim.

### Found while building it — the default accent is not just generic

`DefaultsScreen`'s first draft was written to demonstrate "accessible but
generic". It failed the accessibility audit, and the reason is worth more than
the demonstration was: **white-on-system-blue on a `.borderedProminent` button is
reported by Apple's own audit as `Contrast failed`** — not the "Contrast nearly
passed" band v26.3 found at 4.54:1, an outright failure.

So the first detector is not a matter of taste. The value nobody chose is also
not shippable. Pinned as `testDefaultBlueTintFailsAppleContrastAudit`; the
fixture suite is now **8 of 8**.

---

### F-32 — the drift checker was keyed to a brand name, not a concept

`version-check.sh`'s banner sweep required the literal string
`iOS Claude Code Framework`. Four files in the tree say **`iOS Framework`**
instead, and were therefore invisible to it — one of them since v25.1:

| File | Declared | Stale by |
|---|---|---|
| `.claude/rules/ux-hig-enforcement.md` | v26.0 | hand-fixed twice, drifted twice |
| `scripts/check-prerequisites.sh` | v25.1 | 5 releases — and it prints that string to the user on every run |
| `scripts/doc-discovery.sh` | v26.0 | 6 releases |
| `.claude/skills/docs/generate-docs/SKILL.md` | **v4.4-ULTIMATE** | the oldest version string in the tree; it claimed integration with a framework twenty-two majors ago |

The sweep exists precisely because "a drift detector that skips the drifted
files is not a checker" (v25.2). It was skipping four of them on a spelling.
Pattern widened; all four now bumped and policed.

This is the third time this specific blind spot has produced a finding — v26.3
recorded it, v26.6 recorded it again, and only the second time did anyone widen
the pattern instead of editing the file by hand. Hand-fixing a checker's blind
spot leaves the blind spot.

---

## v26.5 — 2026-08-10 · The PRD generator moves inside, and the language lock becomes real

The PRD standard has lived outside this framework since it existed, and drifted
against it every release — four different version claims at v26.2, six stale
`PRD_iOS_Ultimate_v6.3` references still in the tree at v26.4. Nothing could
catch any of it, because `version-check.sh` only reads files it ships.

v26.5 moves the standard in, and turns its most expensive failure mode — a PRD
written in the wrong language — from a prompt rule into a check that fails.

### NEW — `/generate-prd` (`.claude/skills/docs/generate-prd/`)

The step before `/init-prd`: writes a complete 27-section PRD to `docs/PRD.md`
against the PRD Ultimate v6.4 standard, then proves it. Skill count 59 → **60**.

The pipeline and the template are **vendored into the skill** as
`references/master-prompt.md` and `references/prd-template.md`, and are now the
canonical copies — the standalone claude.ai Project package is generated from
them rather than maintained separately.

Three things the CLI can do that the Project cannot:

- **No continuation prompt.** The source prompt carries a rule about stopping at
  a section boundary and asking "Continue from Section X?" — it exists only
  because a chat reply has a length limit. Writing to a file removes both the
  rule and the failure mode.
- **Progressive disclosure.** The skill body is a ~150-line orchestrator that
  reads the 62 KB pipeline at the step that needs it. The source prompt's own
  patch notes describe fighting attention decay across 1,200 lines by restating
  rules twice; this is the structural answer to that.
- **The output gets checked.** STEP 4 runs `prd-contract-check.sh` and
  `ci-checks.sh --strict --section contrast` before the PRD is handed on.

Deliberate non-choices, recorded in the skill: it is **not** `context: fork`
(modes B/C/D wait for a human, and a backgrounded skill cannot ask), it carries
`disable-model-invocation: true` (it commits a project to a product direction —
it should start because someone typed it), and it can never run inside a dynamic
workflow (workflows accept no mid-run input).

**Known constraint, stated in the skill:** `settings.json` allows `WebFetch` for
`developer.apple.com`, `swift.org` and `apps.apple.com` only, so Creative Mode
works best from a local OpenAPI/Postman file rather than a docs URL. Widening
the allow-list is a decision, not an oversight.

---

### F-29 — the language lock becomes a mechanism

PRD generator v6.3.1 exists because a PRD came out in Vietnamese and broke this
pipeline: every section resolver in `prd-contract-check.sh` matches **English**
heading text, so a translated PRD parses as "section missing" all the way down.
The fix at the time was to restate the rule more emphatically, in two places
instead of one. By this framework's own invariant, a rule that can only be
obeyed is not a mechanism.

`prd-contract-check.sh` now has a **Document Language** section that fails on
non-ASCII *letters* in section headings.

Detection is by Unicode **category**, not byte range. The first draft used awk
with `[^\x00-\x7F]`, which BSD awk does not honour — it flagged every heading in
the golden PRD, including pure-ASCII ones. Categories are exact: `Lo`/`Ll`/`Lu`
are letters; an em dash (`Pd`), an arrow (`Sm`) and an emoji (`So`) are not, so
this framework's own typography never trips it.

**Proven both ways** against the golden fixture:

```
golden PRD (English, em dashes throughout)   ✅ section headings are English
two headings translated to Vietnamese        ❌ 2 heading(s) contain non-ASCII letters
                                             …alongside the "NO heading matching
                                             'DOMAIN MODEL'" errors it explains
```

That pairing is the point: the resolver already failed on a translated PRD, but
it reported a missing section. Now the cause is named.

---

### F-30 — `/x` resolves to a command file **or** a skill

Claude Code merged custom commands into skills: `.claude/commands/deploy.md` and
`.claude/skills/**/deploy/SKILL.md` both produce `/deploy`. `conformance.sh` §2d
only knew about the first, so the framework's first skill-as-command —
`/generate-prd` — was reported as a dangling reference while being perfectly
resolvable.

Left alone, that warning would have pushed the next author into writing a thin
command file pointing at the skill: two files for one command, which is the
shape this framework spends every release removing. §2d now accepts either, and
still warns when neither exists (verified with a deliberately bogus `/x`).

---

### Also

- Six stale `PRD_iOS_Ultimate_v6.3` references in `init-prd.md` and
  `prompt-master/FRAMEWORK-BRIDGE.md` corrected to v6.4. They were pointing at a
  version of the PRD standard that no longer exists, and nothing could see them
  while the generator lived outside the tree — **the banner sweep flagged the
  vendored template within seconds of it entering the tree**, which is the
  clearest possible argument for having moved it in.
- `FRESH_START` now points at `/generate-prd` when there is no PRD, instead of
  sending everyone to `/init-prd` with nothing to feed it.

---

## v26.4 — 2026-08-10 · The contrast gate learns what the runtime audit already knew

v26.3 measured that Apple's `performAccessibilityAudit(for: .contrast)` rejects
a pair at **4.54:1** with "Contrast nearly passed" — a warning band *above* the
WCAG threshold. It recorded the finding and changed nothing, which left the
framework holding two contrast gates that disagreed by design: the paper check
passed a palette at the WCAG floor, and the rendered check then rejected it at
Phase 6, after every screen had been built on those colours.

PRD Ultimate **v6.4** answered on the specification side by requiring 5.0:1.
This release answers on the enforcement side.

---

### F-28 — the 4.5–5.0 warn band

**`scripts/contrast-check.sh`** now reports the three states the runtime does:

| Ratio | Result |
|---|---|
| `< 4.5:1` | **FAIL** — below WCAG AA, a real accessibility defect |
| `4.5 – 5.0:1` | **WARN** — conformant, but the runtime audit is expected to reject it |
| `>= 5.0:1` | **PASS** |

WARN does not fail by default, deliberately: this is a WCAG conformance check,
and failing a WCAG-conformant palette would be wrong. `--strict` promotes the
band to a failure for CI, matching `ci-checks.sh`'s flag of the same name.

**The 3.0:1 non-text threshold gets no band.** The near-miss behaviour was
measured for `.contrast` on text only. Inventing a margin for UI components
would be exactly the unmeasured guess this framework keeps removing.

**Proven able to fail**, all five states, against fixtures derived from the
golden PRD:

```
golden PRD (all >= 5.0)                    rc=0   PASS
#707070 on #FFFFFF (4.95) / #F5F7FA (4.61) rc=0   WARN, advisory
    …the same palette with --strict        rc=1   band treated as failure
#AAAAAA (2.32:1)                           rc=1   FAIL, below AA
--nope                                     rc=2   bad argument
```

---

### Found while fixing F-28 — two flags that could not be reached

Neither was in the plan; both were exposed by trying to use the new one.

**`ci-checks.sh` honoured exactly one argument.** Its parser was a
single-argument `case`, so `--strict --section a11y` set the strictness and
silently discarded the section, and reversing the order silently discarded the
strictness. That went unnoticed until now because nothing needed to combine
them — but FW-6's contrast half is reachable *only* through `--section a11y` or
`--section contrast` (the full sweep does not call `run_a11y`), so the new
`--strict` would have existed on the script the gate calls and been unreachable
through the gate. Now a loop; F-03's rule is intact, and an argument no branch
parses still exits 2 rather than falling through to a full sweep.

**The contrast result handler had never run for a non-zero result.** The file
sets `set -euo pipefail`, and the call was a bare pipeline:

```bash
bash "$CONTRAST_SH" … 2>&1 | sed 's/^/  /'
CONTRAST_RC=${PIPESTATUS[0]}
case "$CONTRAST_RC" in …
```

A non-zero pipeline status kills the script on the spot, so when
`contrast-check.sh` returned 78 (no palette) or 1 (a pair below AA),
`ci-checks.sh` died at that line and the `case` written in v26.2 specifically to
distinguish those two never executed. Only the rc=0 path ever worked — which is
why it went unnoticed for two releases: **the check looked fine every time it
had nothing to report.**

Reproduced: `--section a11y` with no PRD exited 78 having printed neither its own
INCONCLUSIVE line nor its summary. Now wrapped in `set +e` / `set -e`, and all
three branches are reachable:

```
no PRD              ℹ️  Contrast INCONCLUSIVE — no filled Section 0.3 palette…
palette below AA    ❌ Contrast: one or more Section 0.3 pairs are below WCAG AA
band, --strict      ❌ Contrast: a Section 0.3 pair is below WCAG AA, or inside
                       the 4.5-5.0 band (--strict)
```

That last message is new too: under `--strict` the old wording claimed "below
WCAG AA" for a pair that is not below WCAG AA.

---

### Known drift, not fixed here

- `screenshot_utils.py` still uses Pillow for optional resize presets. Unchanged
  from v26.3: genuinely optional, degrades gracefully, says so.
- The full sweep still does not call `run_a11y`. That is defensible — FW-6 is a
  Phase 6 gate the registry invokes by name — but it means `bash ci-checks.sh`
  alone never checks contrast, and that is worth a deliberate decision rather
  than the current silence.

---

## v26.3 — 2026-08-10 · The aesthetic layer runs: something to fail against, and three checks that could not

v26.0 built `conformance.sh` to catch mechanisms that are present, syntactically
valid, wired in, and inert. This release is what happened when the aesthetic
layer was finally **executed on a macOS host** instead of reasoned about.

For three releases `docs/VALIDATION.md` has named *"run `ui-visual-capture.sh`
once on a macOS host with a simulator"* as the single highest-value action
available. Nobody did it, and the reason was not neglect: **the framework
shipped four `.swift` files, no `.xcodeproj` and no build target.** There was
nothing to run it against. FW-16, FW-18 and FW-19 could not resolve, and every
acceptance test written against them assumed a fixture app that did not exist.

Verified on: macOS 26.5.2 (Intel x86_64) · Xcode 26.3 · Swift 6.2.4 ·
iPhone 17 Pro / iOS 26.2 · Claude Code 2.1.220.

---

### NEW — `.claude/gates/fixtures/HarnessApp/`, a provable failure surface

An XcodeGen project of five screens whose only job is to be *wrong on purpose*:
one planted defect per screen aimed at one gate, plus a clean control that must
pass everything. It honours the `-screen <route>` launch argument that
`PHASE_3.md` TASK_3.3 already specifies, so `ui-visual-capture.sh` can address
it, and it carries seven UI tests wrapping `performAccessibilityAudit`.

Deployment target is iOS 17.0 rather than the framework's usual 26.0:
`performAccessibilityAudit` is available from 17.0, and a fixture whose purpose
is exercising gates should run on every runtime a host happens to have.

**Executed, not asserted:**

```
xcodebuild build   BUILD SUCCEEDED, 0 warnings, SWIFT_STRICT_CONCURRENCY complete
xcodebuild test    7 of 7 passed
ui-visual-capture.sh HarnessApp CleanScreen
                   booted → installed → launched at the requested route →
                   asserted frontmost → 4 distinct renders
ci-checks.sh --section a11y   fails with exactly 1 / 1 / 2 — the static half
                   is now proven able to fail too
```

The four PNGs show `CleanScreen`, not Apple's Settings app: **v26.1's F-02
repair is confirmed working on a real host for the first time.**

**Four facts the fixture measured, which change how FW-6 should be rebuilt:**

| Measured | Consequence |
|---|---|
| `performAccessibilityAudit` is declared on `XCUIApplication` **only** — not `XCUIElement` | Per-screen scoping comes from *navigating first*, reusing FW-16's `-screen` contract. One app contract, two gates |
| `.hitRegion` does **not** enforce the 44pt HIG minimum — a 30×30pt control is not flagged; 12×12pt is | The static 44pt scan catches what the audit misses. The audit is **additive to** FW-12, not a replacement for it |
| The `.contrast` audit has a **warning band above** the WCAG threshold — `#767676` at 4.54:1 returns "Contrast nearly passed" | A palette that clears AA on paper, which is all `contrast-check.sh` can tell you, can still fail at runtime |
| UIKit's own `.secondaryLabel` trips that band on `.systemBackground` | `ux-hig-enforcement.md` UX-3 tells authors to use semantic system colours, and one of the two most common ones does not survive the audit |

---

### F-23 — FW-16 captured four renders and never checked they were four

**Symptom.** The first capture run produced `light-default.png` and
`dark-default.png` with identical MD5s, and `ui-visual-capture.sh` printed
`✅ 4 captures`. The four-render matrix had collapsed to three. The cause was a
screen that ignored dark mode — a real, common defect, arriving as a silent pass.

**Fix.** Capture compares all six pairs, records `RENDER-DISTINCTNESS:` and
`DUPLICATE-PAIRS:` in `MANIFEST.md`, and `--verify` **fails** while any pair is
duplicated. The escape hatch is an unindented `DISTINCTNESS-ACCEPTED: <reason>`
of at least 12 characters, matching the `// DESIGN:` convention. A MANIFEST
captured before this check returns **78**, never PASS.

Ordering matters and is deliberate: the check sits *after* the `FIX REQUIRED`
branch, so a recorded failure can never be masked by the new INCONCLUSIVE.

**Also: the status bar is now frozen** (`simctl status_bar override`, the
canonical 9:41). The clock ticked between captures, which defeated this check
and made `--baseline`/`--diff` report drift on any run crossing a minute
boundary.

**Honest bound.** Byte-identity is a *sufficient* signal that the matrix
collapsed, not a necessary one: system chrome can differ between appearances
when the app's own pixels do not. Measured on a screen with entirely
appearance-independent content, `light-ax5 == dark-ax5` was caught while
`light-default` vs `dark-default` differed by ~900 bytes of chrome alone. A
reported duplicate is always real; a clean report is not proof the screen adapts.
That judgment stays with verdict questions 5 and 6.

*Found while fixing:* the MANIFEST template's own worked example sat at column 0,
so `--verify` matched the instructions instead of an answer. The example is now
indented and the anchoring is documented. A gate that passes on the strength of
its own instructions is the same defect in a new place.

---

### F-24 — three window scans could not tell code from prose

**Symptom.** `ci-checks.sh`'s unlabelled-icon scan counted two **doc-comment
lines** that merely named the SF Symbol initialiser in prose: 3 violations
reported where 1 was real.

The false negative was the worse half. A comment containing `accessibilityLabel`
or `Text(` inside the eight-line window **suppressed** a real violation. A gate
that can be switched off by writing the right word in a comment is not a gate.

**Fix.** All three window-scanning checks — unlabelled-icon, tap-target, and
`accessibilityHidden` — now exclude comment-only lines as candidates *and* as
window evidence, via a shared `drop_comment_lines` filter alongside the existing
`fw11_filter`. `// TAPTARGET: <reason>` is still honoured from a comment,
because that tag is a comment by design.

Same shape as v26.1's F-12 and v26.2's P1-8, third and fourth copies: a fix
applied to the greps and not to the scans that do the same job differently.

---

### F-25 — `visual_diff.py` required a package that was not installed

**Symptom.** The script opened with
`except ImportError: print("Error: Pillow not installed")`. Pillow was absent.
Its only caller ran it as `python3 … 2>/dev/null || echo "(failed)"` and then
`exit 0`. So the pixel-diff path had never executed once, the reason was
discarded, and `--diff` reported success either way — three defects in two lines.

**Fix — the dependency is removed rather than documented.** A new stdlib-only
`pngio.py` (`zlib` + `struct`) decodes and writes the 8-bit non-interlaced PNGs
`simctl` produces; a 1206×2622 screenshot decodes in ~1.8s. Palette, 16-bit and
interlaced files raise `UnsupportedPNG`, which becomes **78**, never a pass.
`pip3 install pillow` was never an acceptable thing for a build gate to require —
on a PEP-668 Python it does not even work.

Three further defects fixed in the same pass:

- **`--output` defaulted to `.`** — run the only way the framework runs it, from
  the repository root, it wrote `diff.png`, `side-by-side.png` and
  `diff-report.json` into the project root. It now defaults to a `.diff/`
  directory beside the current image.
- **Two exit states for three outcomes.** Now `0` within threshold, `1` drift or
  dimension mismatch, `78` cannot compare.
- **`getpixel`/`putpixel` per pixel** — ~3.2M round trips per image. Rows that
  are byte-identical are copied whole, so cost tracks the change, not the screen.

`ui-visual-capture.sh --diff` no longer hides stderr, no longer collapses "drift
detected" into "crashed", and exits with the worst result across the four
renders. No `python3` is now **78**, matching `contrast-check.sh`'s precedent —
`cmp` answers a different question and cannot stand in.

**Docs corrected with it.** `PREREQUISITES.md` listed `visual_diff.py` as
requiring idb; it needs neither idb nor Pillow. `sim_health_check.sh` check 8
warned about missing Pillow — correctly, for three releases, with nobody acting
— and now round-trips a PNG through `pngio` instead of checking for a package.
`SKILL.md` documented a `--json` flag the script does not have.

---

---

### F-27 — README's "Numbers at a Glance" drifted for four releases, unchecked

**Symptom.** The table was headed **v25.2** and claimed 25 scripts (35 on disk),
12 workflow slices (13), 84 skills "under `.claude/skills/`" (that directory
holds 59; the other 25 are opt-in and live elsewhere), 250 CLAUDE.md lines (209),
and two fractional gate phases out of three — 3.5 Visual Language, the only
*generative* gate and the headline of v26.0, was missing from the release's own
summary table.

**Why it kept happening.** The table already carried a footnote recording that
it had sat at v24.14 numbers through two releases, saying it had been recounted
by hand and ending *"If you edit it again, recount."* It then drifted again
through v26.0, v26.1 and v26.2. Every one of those releases was green, because
`version-check.sh` validated CLAUDE.md's footer and never read this table.

A note asking the next editor to recount is not a mechanism. It is the same
shape as everything else in this changelog: present, sincere, and inert.

**Fix.** Recounted from disk, and `version-check.sh` now **parses the table**.
It exact-matches each row label, extracts the bolded number(s) from the value
cell, and compares against the files on disk — 16 assertions covering resident
and opt-in skills, rules, commands, agents, numbered and fractional phases,
workflow slices, hooks, scripts and shared libs, gates, coverage threshold,
ENTERPRISE doc count, plugins, and CLAUDE.md's line count.

Phase counts come from CLAUDE.md's own PHASE COMPLETION CRITERIA list, so the
table cannot disagree with the loop's definition of a phase.

**Proven able to fail**, both ways that matter:

```
Scripts 35 -> 25          ✗ Scripts claims 25, reality is 35
row deleted entirely      ✗ no row labelled 'Workflow slices' in the table
```

The second case is the one a naive check misses: a deleted row is drift that
reads as agreement.

---

### Also in this release

- `.claude/rules/ux-hig-enforcement.md` was frozen at **v26.0** and invisible to
  `version-check.sh`, whose banner sweep matches `iOS Claude Code Framework` and
  not `iOS Framework`. Bumped; the sweep's blind spot is recorded here.
- `.gitignore` covers the fixture's build output and `.claude/visual/**/.diff/`.

### Known drift, not fixed here

- `screenshot_utils.py` still uses Pillow for optional resize presets. Left
  alone: it is genuinely optional and degrades gracefully, unlike
  `visual_diff.py`, which was load-bearing and silent.

---

## v26.1 — 2026-08-07 · Audit remediation: the gates that could not fail, and the counts that were not counted

A verified remediation pass over the v26.0 two-pass audit (F-01 … F-22). Every
entry carries an executed before/after reproduction; nothing is claimed on the
strength of a code read alone.

**Full detail, one row per finding with its verification evidence:
[`CHANGELOG-v26.1.md`](CHANGELOG-v26.1.md).**

Headline: seven gates that returned PASS having evaluated nothing now return
INCONCLUSIVE (78); the hook layer, inert on macOS because it shelled out to a
`timeout` binary that does not exist there, now runs; `ci-checks.sh` scans the
tree the preflight announced instead of `.`; and every count the framework
asserts about itself is now checked by `scripts/version-check.sh` against the
files on disk.

---

## v26.0 — 2026-07-31 · Architecture: mechanisms that cannot be dead, and a pipeline that explores before it produces

v26 is not a fix release. It changes two things about the *shape* of the
framework, and everything else follows from them.

---

### I. THE INVARIANT — "if it cannot fail, it is not a mechanism"

Six audits found defects. Every single one was the same shape: **a prose
instruction pointing at a mechanism that never fired.**

    v24.12  hooks read $CLAUDE_CHANGED_FILE        nothing sets it
    v25.0   hooks read $CLAUDE_TOOL_FILE           nothing sets it
    v25.0   3 gates grepped Sources/               TASK_3.2 never creates it
    v25.1   7 preset roles                         0 matched a file in .claude/agents/
    v25.2   9 hooks read $CLAUDE_TOOL_NAME         nothing sets it
    v25.2   FW-GATE-16 "Phase 4 per feature"       no Phase 4 task invoked it
    v25.2   7 specialist agents                    nothing in the pipeline invoked them
    v25.2   ios-orchestrator                       no Agent tool — could not delegate
    v25.2   2 of 83 skills                         no frontmatter — undiscoverable
    v25.2   CLAUDE.md preset names                 renamed in v25.1, not here
    v25.2   notification.sh event strings          never sent by Claude Code

Eleven instances. Every checker the framework had **counted** things — files on
disk, entries in a JSON map, roles inside a preset. Counting cannot detect a
mechanism that is present, syntactically valid, wired into `settings.json`, and
inert. Eleven times, it didn't.

**`scripts/conformance.sh` executes instead.**

- **§1 Hook liveness** — feeds every registered hook the payload Claude Code
  actually sends for its event *and its matcher*, then requires an observable
  response: stdout, a file change, or membership of an explicit
  `is_deliberately_silent()` list with a written justification. **"Exits 0" is
  not a pass** — every dead hook in this framework's history exited 0.
- **§1b Guard provability** — the inverse test, which is the stronger one. Feeds
  each blocking guard something it *must* reject and requires rejection.
  `bash-guard.sh` is required to block `rm -rf /`; `pre-commit.sh` is required to
  block a fixture containing `sk-…`. A guard that cannot fail is a comment.
- **§2 Reference resolution** — every script, agent, preset, command, workflow
  slice and context file named anywhere in prose must exist, in both directions.
- **§3 Registry ↔ workflow**, both ways.
- **§4-7** — agent frontmatter uses fields the runtime reads; all 83 skills
  discoverable; JSON valid; all shell parses.

It runs in CI on every push. Writing it was itself the proof of concept: it
caught a false-pass in its own first draft (a global mtime window crediting one
hook for another's write), it caught me referencing `migrate-agent-memory.sh`
before I had written it, and it caught **`notification.sh` still doing nothing** —
v25.2 had fixed that hook's *channel* and never checked its *vocabulary*, so it
correctly read a field whose value it compared against three strings Claude Code
never sends. The same bug class, one layer deeper, committed while retiring it.

### The gate registry — one source of truth, replacing three

`conformance.sh` §3 immediately proved something no previous audit had caught:
**GATE 2, 3, 4, 5, 6, 7 and 14 were defined in `quality-gates.md` and invoked by
number from nowhere.** They *were* being enforced — as restated unnumbered prose
inside the workflow slices (`GATE: Zero concrete types in Domain/`). Three
places defined gates, none reconciled: CI reasoned about the numbers, the
pipeline read the prose, and the catalog had quietly drifted into a parallel
document. Same dual-source shape as the v25.1 preset rename and the v25.2
`CLAUDE.md` reference — two places to change, one gets changed.

**`.claude/gates/registry.json`** is now authoritative for all 26 gates: id,
phases, type (`script` / `prompt` / `agent` / `inline` / `retired`), check,
blocking, dependencies, known limitations. `quality-gates.md` and
`ux-hig-enforcement.md` are commentary. `scripts/gate-run.sh` executes any gate
uniformly — `--list`, `FW-11`, `--phase 4`, `--unreachable`.

Retired ids stay in the registry deliberately: deleting FW-9 would let the
number be silently reused for something else later.

---

### II. THE PIPELINE INVERSION — explore, then produce

**Every gate this framework has ever shipped is a conformance mechanism. It can
reject wrong. It cannot produce distinctive.**

FW-18 (v25.2) catches a screen that violates the thesis. It **passes** a screen
that is coherent, on-thesis, accessible, instrumented and utterly unremarkable,
because "unremarkable" is not a rule violation. You cannot lint your way to
premium. v25.2's own evaluation named this as its ceiling and did not move it.

What a senior designer does is generative and it happens **early**: try two or
three structurally different answers to the two or three hardest screens, render
them, throw most of it away, and let what survives define the vocabulary for the
other seventeen.

v25.2 did the opposite. One composition per screen through all of Phase 4; then
in Phase 6 — after everything was built — `TASK_6.0` Step B allowed two
alternatives on a maximum of **three** screens. Exploration scheduled after the
cost of change had multiplied by twenty, on a sample too small to set a
vocabulary, in a phase whose own `TASK_6.1` component-extraction sweep then
sanded the distinctive parts back off.

**NEW: `PHASE_3.5` — Visual Language Prototype.** Runs after Phase 3 (tokens
exist), before Phase 4 (mass production). Gated by **FW-19 — Visual Language
Locked**, the framework's only *generative* gate.

1. **Select three screens** by role, not by convenience: the signature screen,
   the densest, the emptiest. Three lists teaches you nothing about empty states.
2. **Build two structurally different compositions each** — different answers to
   "what is this screen for" (hierarchy, grouping, depth strategy, what recedes,
   chrome), not restyled variants. Real compiling SwiftUI, real content, the
   over-long title that must truncate.
3. **Render and decide** — `@ui-reviewer` reads the *pixels*, picks a winner, and
   must justify it from a section of `design-direction.md`. "Cleaner" is not a
   reason. If both are equally good they were variations, not alternatives:
   returns `INSUFFICIENT_DIVERGENCE` rather than flipping a coin, because a
   coin-flip vocabulary is worse than none — it gets cited as evidence later.
4. **Extract `design-vocabulary.md`** — concrete, universal, falsifiable,
   traceable rules, including a **"Rejected — do NOT reintroduce"** section that
   is the single highest-value artifact in the build: it is what a reviewer and
   the new prompt-hooks can *fail a screen against*.

**Phase 4 now reads the vocabulary first, the direction second** — contract
before thesis. And when it must decide something neither covers, it **appends
the rule to the vocabulary**, so screen 12 inherits what screen 5 worked out. In
v25.2 each screen logged its decision and the next re-derived the same question
independently, which is exactly why twenty individually-correct screens still
read as one generic app.

**This shrinks the pipeline.** `TASK_6.0` Step B is deleted; Phase 6 goes back to
being conformance-only. Same spend as v25.2 (three screens, two compositions),
moved from the end where it audited three screens to the front where it governs
twenty. Roughly sevenfold leverage for the same cost.

---

### III. Judgment at authoring time

Registered a **`type: "prompt"` PostToolUse hook** on `Write|Edit|MultiEdit`,
`async: true`, 30s timeout. Rubric: `.claude/gates/prompts/view-authoring-check.md`.

This is the primitive the v25.2 evaluation identified as the highest-value
unused capability and then shipped without. Every other aesthetic check in the
framework is a grep, and all judgment-shaped feedback arrived at Phase 6 —
twenty screens after the cheapest moment to act on it. This one fires when the
View is written, asks one question against the vocabulary's rejected-list, and
files a finding without blocking. Deliberately narrow: a chatty rubric trains the
loop to ignore it, and it returns `ok:true` unconditionally before Phase 3.5 has
produced a vocabulary.

**FW-13 and FW-14 upgraded from `manual` to `prompt`.** Both were "manual
self-attestation into CHECKPOINT.md" — the model asserting it had checked, which
is not a check. Both are now judgments that can return false.

---

### IV. Native primitives replacing hand-rolled equivalents

- **`memory: project`** adopted on all 7 agents. v25.2 identified the namespace
  collision — the framework hand-maintains *flat* files in
  `.claude/agent-memory/` while the runtime owns *per-agent subdirectories*
  there — and left it. Not a style issue: the framework's scripts parse that
  directory flat and would eventually read an agent's private notes as project
  state. `scripts/migrate-agent-memory.sh` namespaces the framework's files under
  `_shared/` with compatibility symlinks. Idempotent.
- **Main-loop thinking budget** — `go.md` had none (`grep think|effort|ultrathink`
  → 0), only per-subagent `effort:`. This now matters twice over: recent Claude
  Code releases have subagents *and context compaction* inherit the session's
  extended-thinking configuration, so the main loop's setting propagates outward
  and under-budgeting is systemic, not local. Budget is now per-phase: think hard
  for 3.5 / 6 / 6.8 / 7, normal for scaffolding and docs.
- **`TASK_7.0` renamed** `audit-fanout` → `review-fanout` to match the preset it
  dispatches. `conformance.sh` §2 flagged the mismatch.

---

### V. Context economy

- **`CLAUDE.md` 249 → 232 lines** while *adding* v26 content. v24.14 trimmed it
  to 224 and it grew every release since — including under my own hand in v25.2,
  which is the exact failure `WORKING-EFFICIENTLY.md` §2 warns about, committed
  by the person reading the warning. Version history → `docs/VERSION-HISTORY.md`;
  the twelve-line `@import` rationale → `.claude/rules/README.md`, keeping only
  the operative one-line warning.
- **`docs/VALIDATION.md`** — new, and the most important document in the release
  for anyone deciding what to trust. States exactly what has been executed and
  what has not, with the consequence of each gap.

---

### Verified before packaging

```
scripts/conformance.sh          60 checks · 0 failed  (16/16 hooks responded,
                                2/2 guards proven able to block)
scripts/gate-run.sh --list      26 gates resolve
scripts/version-check.sh        all count + metadata checks pass
lib-hook-input.sh --selftest-fields   PASS (asserts, incl. the subshell trap)
59 shell scripts                bash -n clean
4 JSON configs                  parse
83 skills                       name: + description: present
```

### NOT verified — read `docs/VALIDATION.md` before trusting anything below

- **`ui-visual-capture.sh`'s `xcrun` path has still never run on a macOS host.**
  FW-16, FW-18 **and now FW-19** all depend on it — Phase 3.5 cannot decide
  between compositions without renders. All three correctly return INCONCLUSIVE
  rather than passing. **This is the single highest-value action available and it
  has been outstanding for three releases.**
- No end-to-end build has ever been run. Every efficiency figure here is
  structural reasoning, not measurement.
- The `type: "prompt"` hook has not been observed returning `ok:false` on a real
  violation.
- Phase 3.5's cost/benefit is reasoned, not measured. Build the same PRD twice.
- The two `.claude/rules/` upstream bugs (#23478, #16299) remain unconfirmed on
  any specific install.

### Backward compatibility

v25.2 projects run unmodified. `PROGRESS.md`, `CHECKPOINT.md`,
`PROJECT_CONTEXT.md` and all `.claude/context/` formats are unchanged. Phase 3.5
is skippable — without `design-vocabulary.md`, Phase 4 falls back to
direction-only, which is exactly v25.2 behaviour. Old `FW-GATE-n` spellings still
resolve. See `MIGRATION-v26.md`.


## v25.2 — 2026-07-30 · Third audit: the aesthetic layer gets a fail path, and the loop stops re-reading eleven phases

Third external audit, run jointly across this framework **and** the upstream
`v4-EN` PRD generator project — because two of the biggest findings only become
visible when you read both. Every claim below was reproduced against the v25.1
tree before being fixed.

### PROBLEM B (aesthetics) — root cause: Phase 4 never read the design direction

`grep -n "design-direction" docs/BUILD_WORKFLOW.md` on the v25.1 tree hit Phase
2.5, Phase 3 (TASK_3.4), Phase 5 and Phase 6 — and skipped **Phase 4**, the one
phase that writes every screen in the app. So every View was authored against a
token table plus a checklist, and Phase 6 then tried to retrofit character onto
finished screens.

The instruction existed. `.claude/rules/feature-algorithm.md` PRE-STEP and
PRE-STEP-B say exactly the right thing and say it well. But that file is
`paths:`-scoped to `**/Features/**/*.swift`, and path-scoped rules are injected
when Claude **reads** a matching file, not when it **writes** one
(anthropics/claude-code#23478). Phase 4 writes those files. The fix lived in the
file least likely to load at the moment it was needed, and the file `/go`
actually reads did not have it.

The framework already knew the consequence: `docs/WORKING-EFFICIENTLY.md` §1
lists "Phase 2.5 design-direction.md exists — otherwise each agent invents its
own visual language, which is precisely the failure v25.0 was built to prevent"
as a precondition on the `feature-fanout` preset. That guard was attached to the
parallel Phase 4 path — unreachable from `/go` — and absent from the sequential
one, which is the only path that ever runs.

**Fixed:** `docs/workflow/PHASE_4.md` reads `design-direction.md` as step 0 and
carries PRE-STEP-B's "list every visual decision the PRD doesn't specify, resolve
it from the direction, log it" as step 5b.

### FW-GATE-18 — the first gate a screen can fail for being ugly

Inventory of what existed: GATE 10 greps 7 banned string literals. GATE 11 greps
hardcoded sizes/colours. GATE 12 measures tap targets. GATE 13/14 are manual
self-attestation. GATE 15 checks the direction *document*, never the code. GATE
16 reads renders but is scored by the same context that wrote them. `/review`
Layer 4 is eight presence checks — is `scaleEffect` there, is the haptic there.

Presence of a token is not quality, and an author is not a reviewer. Every one of
those is passed cleanly by a screen that is correct, accessible, instrumented and
indistinguishable — which is `design-direction.md`'s own diagnosis of the failure
mode.

**Added** `TASK_6.8` + `FW-GATE-18 (Aesthetic Verdict)`: dispatches
`@ui-reviewer` as a **subagent** (separate context — it did not write the code),
**read-only by construction** (`tools: Read, Grep, Glob, Bash, WebFetch`; no
Write, no Edit, so it cannot fix what it judges), returning PASS / FAIL /
INCONCLUSIVE per screen. The **main loop** writes the findings into `PROGRESS.md`
— never the subagent, per `WORKING-EFFICIENTLY.md` §1's single-writer rule for
the loop's program counter. Phase 7 does not start on an open FAIL. Bounded by
the existing `MAX_GATE_RETRIES`; a third failure is treated as a direction
problem, not a code problem. INCONCLUSIVE (no simulator host, no direction
document) uses `gate-preflight.sh` exit 78 and is registered in
`gate-selfaudit.sh`, so it cannot join the silent-pass class v25.1 retired.

### FW-GATE-16's "per feature" half was unreachable

`quality-gates.md` titled it "Phase 4 per feature · Phase 6 all screens". No
Phase 4 task invoked it; only `TASK_6.7` did. Half a gate shipped dead by v25.0,
one release after v25.0 fixed four other dead mechanisms. Now wired into Phase 4
STEP 4 — catching drift on screen 1 costs one fix, catching it at Phase 6 costs
twenty.

### @ui-reviewer was invoked by nothing; nor was any other agent

`grep -rn "@ui-reviewer|@perf-auditor|@security-reviewer|orchestrator|parallel"`
across `go.md` and `BUILD_WORKFLOW.md`: **zero hits**. Seven agents, three
team-config presets, `new-worktree.sh`, `SHARED_TASKS.md` and a written
parallelism guide — the entire multi-agent layer was reachable only by a human
typing `@name`. v25.1 fixed the preset role names (0 of 7 had matched a file in
`.claude/agents/`); nothing ever called them. **Added** `TASK_7.0` dispatching
the `review-fanout` preset — the one parallelism shape this framework's own
guidance endorses without caveat, because those three agents write nothing.

### `ios-orchestrator` could not orchestrate

Its `tools:` list was `Read, Write, Edit, Bash, Glob, Grep`. Omitting `Agent`
means an agent cannot spawn subagents at all — so the agent whose entire purpose
is delegation had no way to delegate. Now `Agent(ui-reviewer, security-reviewer,
perf-auditor, accessibility-auditor, docs-generator)`.

### Agent frontmatter used a field the runtime ignores

`tools:` is the subagent allowlist. `allowed-tools:` is **slash-command**
frontmatter and is silently dropped on an agent. Six agents declared **both**
with different values — `docs-generator` had `tools:` including `Bash` and
`mcp__figma` while `allowed-tools:` omitted `Bash`, and the wider list won. And
`ui-reviewer` declared **only** `allowed-tools:` with no `tools:` at all, which
means it **inherited every tool available to subagents**. So v25.0's "gave
ui-reviewer Bash and WebFetch" worked by accident, and v25.1's "least privilege
on 6 agents" never applied.

All seven rewritten on `tools:` / `disallowedTools:`, plus fields that did not
appear anywhere in the repo before: **`effort:`** (the extended-thinking budget
control — `high` on ui-reviewer and the auditors, `low` on memory-manager),
**`maxTurns:`** (a real bound, versus the prose counters in `go.md` 0.1d that the
model had to self-police), **`skills:`** (preloads full skill content at startup
instead of discovering it mid-run), and **`color:`**. Model pins are now
**aliases** (`opus`/`sonnet`/`haiku`) rather than dated snapshots: every release
from v24.14 onward re-discovered stale pins, and an alias cannot go stale. The
tiering was also inverted — `ui-reviewer`, doing the judgment work, was on the
mid tier while `ios-orchestrator`, a planner, was on the top tier. Swapped.

### PROBLEM A (tokens) — `/go` was loading eleven phases to run one task

`docs/BUILD_WORKFLOW.md` was **1,542 lines / ~53KB (~14k tokens)** and `go.md`
STEP 0.1 said "Read docs/BUILD_WORKFLOW.md → load phase spec". The whole file. On
every invocation.

Four releases (v24.10 → v24.13) went into slicing `PROJECT_CONTEXT.md` down to a
<120-line index. This file is **larger than the thing that got sliced**, and
`WORKING-EFFICIENTLY.md` §2 names three context leaks — `CLAUDE.md` at 245 lines,
skill descriptions, `/compact` — without naming it. A 245-line file read per turn
was correctly called a leak; a 1,542-line file read per `/go` invocation was not.

**Sliced** into `docs/workflow/PHASE_{1,2,2.5,3,…,11}.md` (12 files, 1,523 body
lines) plus an 87-line index. Phase 4 is now **125 lines instead of 1,542**. `/go`
logs each slice read to `session-log.md` in the same `[workflow-slice]` format
`0.1b` uses for context slices, so `context-savings-report.sh` **measures** the
saving — v24.10/v24.11 shipped an architectural claim with no data and v24.12 had
to go back and add the measurement. Phase bodies are unchanged, only relocated;
the monolith is preserved verbatim at
`docs/archive/BUILD_WORKFLOW-monolith-v25.1.md`.

### Nine hooks read environment variables Claude Code does not set — 6th recurrence

`lib-hook-input.sh:5-17` (v25.0) states the diagnosis correctly: hook context
arrives as **JSON on stdin**, and `$CLAUDE_TOOL_FILE` is set by nothing. It was
wired into two hooks. Nine others kept reading dead channels:
`context-slice-guard.sh` and `pre-tool-use.sh` and `skill-usage-tracker.sh`
(`$CLAUDE_TOOL_NAME`/`$CLAUDE_TOOL_INPUT`), `user-prompt-submit.sh`
(`$CLAUDE_USER_PROMPT`), `notification.sh`, `permission-request.sh`,
`subagent-start.sh` and `subagent-stop.sh` (`$CLAUDE_SUBAGENT_NAME`/`_TASK`), and
`file-changed.sh` (`$CLAUDE_CHANGE_TYPE`, left behind when v25.0 fixed that same
file's path resolution).

Two of those undercut earlier releases outright: **the v24.12 context-slice guard
had never fired**, and **the v24.14 skill-usage tracker had never logged a line**
— so `skill-usage-report.sh` and `config-staleness-check.sh`'s skill section had
been reporting on an empty file for two releases. "Measure, don't assert" was
itself never measured.

**Fixed** with a generic `hook_field <dotted.path> [fallback]` resolver in
`lib-hook-input.sh`, jq with a python3 fallback, legacy env fallbacks retained so
a host that *does* export these keeps working. Writing it surfaced a real trap:
`$(hook_field ...)` runs in a subshell, so the first call would consume stdin and
every later call would see nothing — hooks must call `hook_read_input` once at
top level first. `--selftest-fields` asserts all of this and is what caught it.

`user-prompt-submit.sh` had a second, independent bug: even had it fired, it
pointed Claude at "the SKILLS TABLE in CLAUDE.md", which **v23.0 deleted**.
Rewritten to point at `design-direction.md` and `ui-patterns.md`, with a narrower
trigger — anything echoed from a UserPromptSubmit hook is paid on every matching
turn.

### Two of 83 skills had no frontmatter at all

`docs/generate-docs/SKILL.md` (60,573 bytes — the largest file in the repo) and
`docs/generate-project-docs/SKILL.md` began with body text: no `---`, no `name:`,
no `description:`. Claude Code discovers skills by reading the description, so
both were undiscoverable — unmatchable to a task, unlistable, and impossible to
preload via a subagent's `skills:` field. Both were nonetheless counted in the
"83 skills" claim and registered in `settings.json`. Five prior audits missed it
because every check counted SKILL.md **files** and none validated their contents.

### `CLAUDE.md` named two presets that don't exist — 5th instance of the same class

`CLAUDE.md:186` pointed at `team-config.json` presets `full-build-team` and
`quality-team`. v25.1 renamed them to `review-fanout` / `feature-fanout` /
`docs-and-release` and updated `team-config.json` and `WORKING-EFFICIENTLY.md` —
but not `CLAUDE.md`, the one file loaded on **every turn**. `gate-selfaudit.sh`
§6 validated roles *inside* presets; nothing validated preset names referenced
from outside. Blind-spot-one-level-up, which `ANALYSIS.md` already flags as this
repo's recurring pattern.

### `gate-selfaudit.sh` gains three sections that catch the above at authoring time

- **§8** — skills with missing/malformed frontmatter (caught nothing after the fix; would have caught the two above)
- **§9** — agents using `allowed-tools:`, or declaring no `tools:` at all
- **§10** — preset names referenced in prose that don't exist in `team-config.json`, and presets that exist but are referenced nowhere

§10 was written before the `CLAUDE.md` fix and immediately failed on exactly the
two dead preset names. That is the intended way to add a gate: write the failing
case first and watch it fail.

### `settings.json` cleanup

Removed ~7KB of changelog prose living in a config file (`v25_0_summary`,
`enhancements_from`, `metadata.fixes_v24_*`, `_v25_1_summary`, `ultimate_notes`)
— 30KB → 16.5KB. **Kept deliberately:** `skills.registered`, `commands` and
`metadata.*`, because `version-check.sh` validates counts against them and
deleting them would break CI. Added the functional keys that were absent
entirely: `permissions.defaultMode: acceptEdits` (an autonomous loop that already
grants Write/Edit was still prompting per edit; the real Bash boundary remains
`bash-guard.sh`) and an `env` block documenting `CLAUDE_CODE_SUBAGENT_MODEL` as
the clean lever for a hybrid-model split.

### Commit granularity

`TASK_3.2` said "CHECKPOINT after EVERY folder/file" for a ~40-node directory
tree; `TASK_3.4` was `checkpoint_after: each_file` for 11 theme files. Each cycle
rewrites `CHECKPOINT.md` + `PROGRESS.md`, runs `git add/commit` and fires the
pre-commit hook. An empty directory tree is not 40 states worth returning to, and
`AppTheme`'s spacing tokens and `PrimaryButtonStyle`'s press animation are not
independently useful. Both now once per task.

### PRD generator — v4-EN → v5-EN (template v6.1→v6.3, MASTER-PROMPT v6.2→v6.3)

Two findings here explain uniform aesthetic output **with this framework removed
from the picture entirely**:

1. **Phase 2M did the aesthetic thinking and then discarded it.**
   `Instructions.txt` said: "This is internal reasoning (Phase 2.5) — do not
   display it unless the user explicitly asks." Phase 2M produces the emotional
   register with rationale, 2-3 named benchmarks *including one explicit
   do-not-copy*, one chosen visual direction, colour-mood reasoning, a dark-mode
   strategy (true-black vs elevated-dark), heading/body weight and tracking, one
   app-wide SF Symbols weight, motion personality, and a 5-item premium-signal
   checklist. What survived into the PRD was **12 hex values**. Now written out as
   **`Section 0.5 — Premium Aesthetic Direction`** (0.5.1–0.5.9), with two new
   required outputs Phase 2M never produced: **≥5 anti-patterns** and **exactly
   one signature moment** — the two things a reviewer can actually fail a screen
   against.

2. **Two of Phase 2M's three landing zones did not exist.** MASTER-PROMPT:570
   said Section 4 "includes Visual Identity Direction — Phase 2M"; the Section 4
   table had no such row. STANDARD 5B required heading/body weight + tracking and
   a single SF Symbols weight to land in Section 15.3, which had only a
   "Typography Scale | [SF Pro Text / SF Pro Display / Custom Font]" cell. The
   prompt was at v6.2 while the template stayed at v6.1. Both sets of rows added.

Also: **Section 14's motion tokens were template constants, not decisions.** All
six `AppSpring` values, five durations, eight presets, H-01…H-07 and DP-1…DP-7
shipped hardcoded and unbracketed while Section 0.3's colours were bracketed
`[e.g. 1B4F8A]`. Colour was per-app; motion was identical in every PRD this
generator produced — a meditation app and a trading terminal both got
`scaleEffect(0.96)`, `stagger 0.04s` and confetti on milestone. 14.1 is now
bracketed with the old values kept in a separate "reference baseline" column and
a mandatory derivation note; `confettiBurst` carries an explicit delete-this-row
instruction for registers where it is wrong. **G-03** now fails on unfilled
14.1/14.5/14.6/14.7 (14.5-14.7 were the only per-app tables in the section and
shipped as `[Add screen]` stubs). **G-14** was rewritten: it previously audited
content that never entered the document, making it unverifiable by anyone reading
the delivered PRD, and its motion check was a *consistency* check against
constants the template had pre-filled.

### The handoff, closed

`init-prd.md` 3.6b previously declined to derive a direction because "the PRD's
design content is tokens with no stated point of view" — accurate about the
artifact, wrong about the pipeline. It now slices PRD Section 0.5 to
`.claude/context/design-direction-prd.md`, and `/design-direction` gains a
**RATIFY MODE**: re-verify the HIG anchors and benchmark claims (which do go
stale, and which a parser cannot check), add the framework-specific consequences
the PRD cannot know, record disagreement rather than silently overriding. Full
AUTHOR MODE remains the path for pre-v6.3 PRDs. This turns a duplicated cold
research pass into a verification pass, and gives the project **one** thesis
instead of two that nothing reconciles.

### Verified before packaging

- `bash .claude/hooks/lib-hook-input.sh --selftest-fields` → PASS (asserts, doesn't just print)
- All 17 hooks `bash -n` clean; 4 exercised with real stdin payloads
- `bash scripts/gate-selfaudit.sh` → clean (after §10 caught the preset drift)
- `bash scripts/version-check.sh` → all 13 count/metadata checks pass
- `bash scripts/sync-plugins.sh --check` → 36 mirrored skills in sync
- All 83 skills validated for `name:` + `description:`
- `settings.json` and `team-config.json` parse as valid JSON

### Known limitations — unchanged from v25.1, and load-bearing for this release

- **`ui-visual-capture.sh`'s `xcrun` path has still never been run on a real
  macOS host.** FW-GATE-18 and FW-GATE-16 both depend on it. Until it is
  verified, both will honestly report INCONCLUSIVE, which is correct behaviour
  and not a pass. **Verify this first** — a polish pass whose capture step
  doesn't run is worth nothing.
- **MCP package versions are still pinned to plausible values.** Verify against
  npm before enabling.
- **Two rule-loading bugs are assumed, not confirmed on your install:**
  anthropics/claude-code#23478 (path rules inject on Read, not Write) and #16299
  (path-scoped rules may load globally at session start regardless of `paths:`).
  The Phase 4 fix above is correct either way. But if #16299 reproduces, ~50KB of
  rules enters context every session and v23.0's claimed path-scoping saving does
  not exist — which would move rule consolidation to the top of the next backlog.
- **Nothing here has been run end to end on a real build.** Per
  `WORKING-EFFICIENTLY.md` §6: build one app with no intervention and log every
  point you wanted to step in. That list beats any audit, including this one.


## v25.1 — 2026-07-28 · Systemic fixes: gates that can fail, a project that exists, a real boundary

Second external audit. v25.0 fixed four dead mechanisms; this release fixes the
**class** they belonged to, plus five structural gaps found on a wider sweep.
Every claim was reproduced against the v24.14 tree before being fixed.

### 1. The silent-pass class, retired
New `scripts/lib/gate-preflight.sh` gives every gate a third outcome —
**INCONCLUSIVE (exit 78)** — so "could not evaluate" stops collapsing into
"pass". It had collapsed in five places: GATE 4/11/12 (`Sources/`),
`test-coverage.sh`, GATE 9, `security-scan.sh`, and the CI pipeline.
New `scripts/gate-selfaudit.sh` audits the gates themselves for those shapes
and runs in CI, so the sixth is caught at authoring time rather than four
releases later.

### 2. A project with zero tests passed the 80% coverage gate
`test-coverage.sh:31-34` exited 0 when no `.xccovreport` existed. No test
target → no report → GATE 3 green. Now exits 78, and refuses outright if no
test files exist anywhere. Also gains `SKIP_TEST_RUN=1` so CI stops running
the whole suite twice.

### 3. Failing tests did not fail CI
Every `xcodebuild` in `ios-ci.yml` ended in `| xcpretty`. GitHub Actions runs
`run:` under `bash -e`, not `bash -eo pipefail`, so the pipeline's status was
xcpretty's — and xcpretty exits 0 on a failed build. Three steps affected.
Fixed with `set -o pipefail`. Also added: concurrency group, timeouts, cached
SwiftLint, a Linux fail-fast job, and a Release build so `security-scan.sh`
has a binary to scan (it searched `Release-iphonesimulator`, which the job
never produced).

### 4. Three phases did not exist
`/go`'s own algorithm says "find the corresponding PHASE in this file → get
task list". `grep "^## PHASE"` returned 3, 4, 6, 7, 8, 9, 10, 11, **11**.
PHASE_1, PHASE_2 and PHASE_5 had no task list anywhere; `/go` improvised
through project setup and integration wiring. Now written. Duplicate PHASE_11
(53 verbatim lines) removed.

### 5. Nothing managed the Xcode project
`grep -rn "xcodeproj|pbxproj|XcodeGen|Tuist"` across `docs/`,
`.claude/commands/` and `bootstrap.sh`: **zero hits**. For a loop generating
dozens of Swift files, "file on disk but not in target" was an unhandled and
frequent build failure. XcodeGen adopted — `sources:` declares directories, so
new files join the target with no project-file edit. New
`.claude/templates/project.yml.template`, PHASE_2 tasks, FW-GATE-17, and CI
generation. Tuist documented as the alternative.

### 6. The plugin mirror was already drifting
`plugins/` duplicates 36 skills; 3 had diverged one release after introduction
(v24.14 added "Gotchas" to the canonical copies and missed the mirrors).
`sync-plugins.sh` makes `.claude/skills/` canonical; `--check` fails CI.

### 7. The drift checker skipped the drifted files
`version-check.sh` called `check_file` exactly twice — README and CHANGELOG —
while `docs/BUILD_WORKFLOW.md` (read by `/go` on every task) sat six versions
stale at v24.8, three scripts at v24.8, and `.gitignore` at v21.0. Now scans
every version-bannered file.

### 8. Swift 6 data-race safety was unenforced
GATE 9 ran `swift build`, which needs a `Package.swift` this framework never
creates, behind a `--swift6` flag that exists nowhere else. Retired.
`SWIFT_STRICT_CONCURRENCY: complete` is now a build setting in `project.yml`,
enforced by GATE 1's `xcodebuild` on every task and passed explicitly in CI.

### 9. Supply chain and MCP scope
All 7 MCP servers ran `npx -y <pkg>` — unpinned fetch-and-execute at session
start. Now pinned. Three entries referenced `@anthropic-ai/mcp-server-*`
(github, slack, filesystem); Anthropic's reference servers publish under
`@modelcontextprotocol/server-*` — corrected, **and worth verifying yourself**,
because an unpinned `npx` against a non-existent name is a typosquat target.
The filesystem server was `_always_on: true` with `$HOME/Design` in scope, the
only server granting out-of-project access by default; now opt-in and scoped
to `PROJECT_ROOT`.

### 10. The deny list was decorative
Four literal-string denies (`rm -rf /`, `sudo *`, `curl * | bash`,
`wget * | sh`) alongside `Bash(python3 *)`, `Bash(sed *)`, `Bash(awk *)`,
`Bash(open *)`. `python3 -c "import os; os.system(...)"` subsumes all four.
New `PreToolUse(Bash)` hook `bash-guard.sh` inspects the actual command
string: blocks interpreter shell-escapes, fetch-and-execute, credential reads,
privilege escalation, and history destruction; warns on `--no-verify`. Tested
against 7 cases — 5 blocked, 2 legitimate commands allowed. Read-denies added
for `.ssh`, `.aws`, `*.p12`, `*.mobileprovision`.

### Also
- **Loop bounds** (`go.md` 0.1d): `MAX_TASK_ATTEMPTS`, `MAX_GATE_RETRIES`,
  `MAX_CONSECUTIVE_TASKS`, `MAX_BUILD_FAILURES`. There were none.
- **`/rollback`**: the loop had no undo. Restore points are `[gate-pass]` /
  `[phase-done]` commits only — watchdog auto-commits are crash insurance
  written with `--no-verify`, not known-good states.
- **Agent teams rebuilt**: 0 of 7 role names in `team-config.json` matched a
  file in `.claude/agents/`. The whole parallel layer was inert. Presets now
  use real agent slugs; `gate-selfaudit.sh` §6 fails CI if they diverge again.
- **Least privilege**: 6 of 7 agents declared no `allowed-tools` and inherited
  everything. All now scoped.

### Known limitations
- MCP package versions are pinned to plausible values; **verify each against
  npm before enabling** — I had no network access to confirm them.
- XcodeGen migration is untested against a real Xcode install (no macOS host).
  The manifest validates as YAML and follows the documented schema.
- `bash-guard.sh` is a denylist. It raises the cost of a bad command; it is not
  a sandbox. If you need a real boundary, run the loop in a container.

---


## v25.0 — 2026-07-27 · Dead-mechanism fixes + the design-direction layer

External audit release. Two halves: **four mechanisms that were shipped but
never actually ran**, and **the one capability the framework never had**.

Every claim below was reproduced against the v24.14 tree before being fixed.
Where a fix could be tested, the test is described so it can be re-run.

---

### PART A — Mechanisms that were not working

**A1. Three quality gates scanned a directory this framework never creates.**
`quality-gates.md` GATE 4 (force-unwrap), GATE 11 (hardcoded fonts/colours)
and GATE 12 (44pt tap targets) all ran `grep ... Sources/`. But
`docs/BUILD_WORKFLOW.md` TASK_3.2 builds `[AppName]/App/`, `[AppName]/UI/`,
`[AppName]/Features/` — there is no `Sources/` anywhere in the folder spec.
With `2>/dev/null` on two of the three, grep matched nothing, `wc -l` returned
0, and "Pass criteria: Zero" was satisfied over an unscanned tree. These gates
have reported PASS on every project this framework has ever built.
*Fix*: all three scan `$APP_DIR`, behind a precondition that counts Swift files
first and **fails loudly at zero** rather than reporting green.

**A2. GATE 12 had no working implementation anywhere.** Beyond the `Sources/`
problem, its grep required the word `button` on the same physical line as the
`.frame(...)` call — which SwiftUI's modifier-chain formatting makes almost
never true. `ci-checks.sh` had no tap-target check at all, and no
`.font(.system(size:))` check either (only GATE 11's colour half was ever
implemented in a script).
*Fix*: real multi-line-aware implementations in `ci-checks.sh` §6, with a
6-line window scan for interactivity and for `minWidth`/`contentShape`
compensation, plus a `// TAPTARGET:` escape hatch. Verified against a fixture:
correctly flags two violations, correctly skips a `.frame(minWidth: 44...)`
compensated case and a 48pt control.

**A3. `ci-checks.sh` aborted on any *compliant* codebase.** The script runs
`set -euo pipefail` and contains 16 assignments of the form
`X=$(grep ... | grep -v ... | wc -l)`. Under `pipefail`, a leading `grep` that
finds **nothing** exits 1, the pipeline exits 1, the assignment exits 1, and
`set -e` terminates the script — silently, exit code 1, no message. A codebase
with zero force-unwraps (exactly what this framework demands) aborted the sweep
at the very first check. It only ever ran to completion on a dirty codebase.
*Reproduce on v24.14*: run it against a 2-file clean fixture; execution stops
immediately after `FORCE_UNWRAP=0`.
*Fix*: all 16 counting substitutions end in `|| true`; a scan-scope guard runs
first. Verified: all 7 sections now execute end to end.

**A4. Neither PostToolUse hook had ever run.** `settings.json` invoked them as
`bash .claude/hooks/post-edit.sh "$CLAUDE_TOOL_FILE"`. `$CLAUDE_TOOL_FILE` is
set by nothing — `grep -rn` finds it only in those two invocations and in
comments. It expanded to the empty string, and `post-edit.sh` line 7
(`[[ "$FILE" != *.swift ]] && exit 0`) fired on every invocation. The
force-unwrap, PII-in-logs and hardcoded-secret checks have never executed.
Separately, `post-edit.sh` had an unconditional `exit 0` on line 36 with its
architecture-tracking block on lines 38–46 — unreachable dead code regardless.
CHANGELOG v24.12 found this bug class in `file-changed.sh` and fixed how the
value was *read*, without noticing that nothing *produced* it.
*Fix*: new `.claude/hooks/lib-hook-input.sh` resolves the path from the hook's
stdin JSON (`.tool_input.file_path`), falling back to `$1` and both legacy env
vars so nothing regresses. Both hooks now warn loudly when the path can't be
resolved instead of silently no-opping. Dead `exit 0` moved to the end. Ships
with `--selftest`. Verified: a real payload now triggers all three checks.

**A5. Every "PRD Section N" reference is wrong.** Against the shipped
`PRD_iOS_Ultimate` template, 7 of 9 hardcoded section integers point at the
wrong content — `init-prd.md:220` pastes "domain rules from PRD Section 3"
where Section 3 is *Stakeholders & Team*; the Motion Contract is read from
Section 13 (*Component Catalog*) when it lives in Section 14. The PRD ships a
"Section 0.1 Section Number Remapping" table to compensate, but nothing in this
framework ever told Claude to read it — correctness depended on Claude
noticing an unreferenced table while skimming.
*Fix*: new `scripts/prd-contract-check.sh` resolves every required block by
**heading text**, which survives renumbering, and emits
`.claude/context/.prd-section-map.md`. `/init-prd` gains a mandatory STEP 1.5.
Verified against the shipped PRD: 12/12 blocks resolved, including the colour
palette in Section 0.3 that no hardcoded integer could have found. It also
flags the PRD's own inconsistencies (claims 28 sections, has 27; self-identifies
as v6.0, v6.1 and v6.2 simultaneously).

**A6. Gate-number collision.** Framework GATE 14 is Interaction Choreography;
PRD G-14 is "Premium Aesthetic Direction Locked". Different gates, same number,
no cross-reference. (PRD-G-14 is also declared in the PRD's gate table and
defined in no section, despite the table claiming all 14 are "defined in this
document".)
*Fix*: explicit `FW-GATE-n` / `PRD-G-nn` namespace block in `quality-gates.md`
and `CLAUDE.md`. PRD-G-14 is now satisfied by the new FW-GATE-15.

---

### PART B — The capability that was missing

The framework enforced a **floor** with real rigour and had no **ceiling**.
Between `.claude/context/design-system.md` (hex values, spring constants, a
component table) and Swift code there was no artifact stating what the app
should feel like — so every decision the PRD didn't answer resolved to the
nearest checklist item, and output converged on one shape: correct, accessible,
instrumented, indistinguishable.

Contributing evidence, all verified by grep on v24.14: zero `WebSearch` /
`WebFetch` anywhere in the repo or in `settings.json`'s 56 allow-entries; the
only Apple HIG reference is a bare URL in a footer; competitor analysis exists
only in App Store *keyword* tooling; `ui-reviewer` was declared
`allowed-tools: Read, Grep` and rated UI ⭐–⭐⭐⭐⭐⭐ from source text alone; the
`ios-simulator` skill's screenshot capture and `visual_diff.py` were never
invoked by any UI task, gate or rule; and `swiftui-liquid-glass` was indexed as
"premium UI" while being reachable from no phase, rule or gate.

**B1. New skill `.claude/skills/ui/design-direction/`** — authors
`.claude/context/design-direction.md`: visual thesis, reference set with the
*specific* device borrowed from each app plus at least one rejection, type and
density decision, exactly one signature moment, ≥5 anti-patterns, ≥3 fetched
HIG anchors, and a running Decision Log. Ships with a worked example.

**B2. New Phase 2.5 + `/design-direction` command**, between `/init-prd` and
`/go`. `BUILD_WORKFLOW.md` gains TASK_2.5.1 (author) and TASK_2.5.2 (propagate
into TASK_3.4's token generation, so the direction changes generated code
rather than sitting unread).

**B3. FW-GATE-15 — blocking.** `scripts/design-direction-check.sh` verifies the
document is a decision document and not a mood board: six required headings, no
placeholders, a Visual Thesis free of the banned adjectives (*modern,
beautiful, clean, sleek, intuitive, seamless, elegant, premium*), ≥3 references
+ ≥1 rejection, ≥5 anti-patterns that don't merely restate an existing gate,
exactly one signature moment, ≥3 cited HIG anchors. Wired into
`ensure-session.sh` as a new `NEEDS_DIRECTION` state and into `/go` STEP 0.1c.
`/go --no-direction` waives it explicitly and records `DIRECTION: WAIVED`.

**B4. FW-GATE-16 / GATE UX-7 — visual verification.** New
`scripts/ui-visual-capture.sh` renders each screen Light/Dark × Default/AX5 and
writes a MANIFEST whose verdict table must be completed. `--baseline` /
`--diff` catch Phase-6 drift — specifically TASK_6.1's "extract repeated UI"
sweep genericising a deliberately single-use signature component. On a
non-macOS host it records `DEFERRED`, never `PASSED`.

**B5. Research enabled.** `WebSearch` plus domain-scoped `WebFetch` for
`developer.apple.com`, `swift.org` and `apps.apple.com` added to the allow-list
(56 → 62 entries). Scoped deliberately: enough to fetch a HIG rule or check
what a reference app currently does, not enough to become an unbounded browsing
loop mid-build.

**B6. `ui-reviewer` given eyes.** `allowed-tools` extended to
`Read, Grep, Glob, Bash, WebFetch`. Its process now starts by reading
`design-direction.md` and capturing renders; a rating given without having seen
one caps at ⭐⭐⭐ and must be labelled "source-only".

**B7. Divergence step in TASK_6.0.** For the 3 highest-traffic screens only:
build two genuinely different compositions, render both, choose against the
thesis, delete the loser, log the decision. The existing 10-question delight
audit is a floor sweep with fixed remedies — it raises a bad screen to
adequate and cannot raise an adequate screen to good, because nothing in it
ever considers an alternative.

**B8. `swiftui-liquid-glass` made reachable.** `feature-algorithm.md` PRE-STEP
now reads it conditionally when `PROJECT_CONTEXT.md` iOS Minimum ≥ 26, with a
per-surface adopt/skip decision recorded in the Decision Log.

---

### Counts
`56 → 62` allow permissions · `82 → 83` skills · `12 → 13` commands ·
`20 → 23` scripts · `15 hooks + 1 new shared lib` · `14 → 16` FW gates ·
`UX-6 → UX-7` UX gates. `CLAUDE.md` 214 → 241 lines (watch this; v24.14
trimmed it for exactly this reason).

### Known limitations of this release
- `$CLAUDE_TOOL_FILE` was diagnosed from the repo (nothing sets it) rather than
  from a live Claude Code session. The stdin resolver handles both cases, but
  **run `bash .claude/hooks/lib-hook-input.sh --selftest` in a real session** to
  confirm which channel actually delivers.
- FW-GATE-16 is untested on a real simulator — this audit had no macOS host.
  The non-macOS `DEFERRED` path is verified; the capture path is not.
- The tap-target detector is a heuristic with a deliberately conservative
  6-line window. Expect occasional false positives on tightly nested layouts;
  that is what `// TAPTARGET:` is for.
- Nothing here fixes the PRD template itself. It still self-identifies as three
  versions, miscounts its own sections, and declares PRD-G-14 without defining
  it. `prd-contract-check.sh` reports these; it does not repair them.

---

## v24.14-OPTIMAL — 2026-07-24

### Expert-practices audit — reading what Anthropic actually recommends, not guessing

Every prior version in this history was triggered by a bug report or a
direct comparison between two zips. This one started differently: read
Claude Code's official best-practices docs, 2 Anthropic engineering blog
posts (effective context engineering for AI agents; how Claude Code works
in large codebases), the Anthropic multi-agent-research-system writeup, and
a write-up of internal experience building Claude Code's own skills — in
full, not summarized from titles — then went back through this repo's
actual files checking each principle against real content rather than
applying generic advice. 10 changes came out of that; a full list with
sourcing is in `.claude/settings.json`'s `metadata.fixes_v24_14_expert_practices`.

### 1. Agent model pins were stale

```
accessibility-auditor, docs-generator, perf-auditor, security-reviewer → claude-sonnet-4-20250514
ios-orchestrator → claude-opus-4-6
ui-reviewer → no model: field at all
```
5 agents pinned to a snapshot roughly a year old, 1 with no explicit model
at all (silently falling back to whatever the default is). Bumped the 5 to
`claude-sonnet-5`/`claude-opus-4-8`, added `ui-reviewer`'s missing field.
`memory-manager`'s `claude-haiku-4-5-20251001` was left as-is — it's still
the current Haiku, `scripts/config-staleness-check.sh` (added below) will
flag it once it's actually 6+ months stale rather than needing another
manual pass to notice.

### 2. Zero awareness of Anthropic's official Swift LSP plugin

This is a 100%-Swift/iOS framework with no mention anywhere of
`swift-lsp@claude-plugins-official` — Anthropic's own SourceKit-LSP
integration (jump-to-definition, find-references, type info, live
diagnostics). Every code-navigation instruction in this framework
(`/debug`, `feature-algorithm.md`) assumed grep/glob only. Added: a
`session-start.sh` tip (only prints if `sourcekit-lsp` is found on `PATH`
— informational, never a warning), a README section with the install
command, and a preference note in `/debug`'s code-tracing step. Nothing
added depends on the plugin being installed; this is pure awareness.

### 3. CLAUDE.md had grown into exactly the anti-pattern its own ecosystem warns about

Claude Code's official best-practices docs are direct about this: a
bloated CLAUDE.md causes Claude to miss its own instructions. This repo's
CLAUDE.md grew from 224 lines (v24.10) to 288 (v24.13) — almost entirely
from a full prose paragraph added to the footer at every version bump
(v24.11 through v24.13 all did this, this repo's own history included).
Trimmed the footer to one line per version + a pointer to CHANGELOG.md,
which already had the full text — nothing was lost, it just isn't
duplicated in the file every session loads in full. Net: 224 lines after
this release's own additions (back to exactly v24.10's size, despite
adding a new Configuration Review section). Applied the identical fix to
README.md's intro, which had the same pattern.

### 4. 82 skills, zero usage data

Anthropic's own internal experience building Claude Code's skills: they
log skill invocations with a `PreToolUse` hook and periodically check
which skills never actually fire. This repo had already applied that exact
"measure, don't assert" discipline to context savings in v24.12
(`context-savings-report.sh`) but never to skills. Added
`.claude/hooks/skill-usage-tracker.sh` (matcher `Skill`, logs to
`.claude/agent-memory/skill-usage.log`) and `scripts/skill-usage-report.sh`
(cross-references the log against every `SKILL.md` on disk, surfaces
never-triggered skills). No skills removed by this release — the point is
future data, not a guess about which of the 82 are dead weight today.

### 5. "Gotchas" sections — the highest-signal content skills were missing

Same internal write-up: the highest-signal part of a skill isn't its
description, it's a "Gotchas" section recording the mistakes Claude
actually keeps making. Before this release, 1 of 82 skills had one. Added
real (not invented) Gotchas — sourced from `.claude/rules/swift-forbidden.md`
and `.claude/rules/architecture.md`'s existing checked content — to the 3
highest-frequency core skills: `protocol-first`, `swift-architecture`,
`viewstate-pattern`. Documented the convention in `.claude/skills/INDEX.md`
for the rest, prioritized by usage data from item 4 rather than doing all
82 at once on a guess.

### 6. `stop.sh` cleaned up state but never reflected on the session

Anthropic's large-codebases post specifically names a reflective Stop
hook — one that looks back at the session while the reasoning is still
fresh and surfaces candidate updates — as hooks' most valuable use, more
than enforcement. This repo's `stop.sh` only checked for an interrupted
checkpoint and committed `agent-memory/`. Extended it with a session
reflection block: re-runs the existing v24.12 PRD-change ledger check, and
reports how many `known-issues.md` entries were added *this session*
specifically (not the file's whole history) as a signal for whether
something belongs in a rule/skill Gotchas section instead of just a memory
file only a future session might read. Doesn't auto-edit anything — a bash
script can't make that call, it only surfaces the signal.

### 7. Context Slicing had no native-loading companion

Claude Code auto-loads a directory's `CLAUDE.md` the moment it touches a
file inside it — a native mechanism this repo's entire manually-built
Context Slicing system (v24.10-v24.13) never connected to. Added
`feature-algorithm.md` PRE-STEP-0: the first task touching a new feature's
directory now writes a 1-line `Features/[Name]/CLAUDE.md`
(`@.claude/context/features/[slug].md`). The slice file stays the single
source of truth; this just means the native mechanism picks it up too,
including for a stray `/debug` session that never goes through `/go`'s own
slice-loading logic.

### 8. Undocumented overlap with Claude Code's native security review

Found current reporting of a real, unresolved risk: a third-party skill
sharing the name `/security-review` can silently take precedence over
Claude Code's own native `/security-review` command (shipped since August
2025), with no warning when it happens. Separately, Anthropic's own
`security-guidance` plugin ships enabled by default on many installs. This
framework's `security-reviewer` agent covers this repo's own Quality
Gates and PRD Security Contract — neither native tool knows about either.
Documented the relationship directly in `security-reviewer.md` so nobody
mistakes a native `/security-review` pass for satisfying this framework's
own Security Gate, or is confused if `/security-review` behaves
unexpectedly because a plugin silently rebound it.

### 9. The orchestrator only ever documented *how* to parallelize

Anthropic's own multi-agent-research-system writeup is direct that most
coding tasks have fewer genuinely independent subtasks than research does,
and that multi-agent coordination costs meaningfully more tokens than one
agent working alone. `ios-orchestrator.md` had detailed Parallelism
Planning, Worktree Coordination, and Conflict Prevention sections, but no
gate for deciding *not* to parallelize in the first place. Added a
decision step before Parallelism Planning: a sequential-dependency check,
examples of where parallel genuinely fits (independent features, read-only
fan-out audits) vs. doesn't (this repo's own Domain→Data→Presentation
build order is sequential by construction), and sequential as the
tie-breaker default when unsure, with the reasoning stated before the plan.

### 10. No process ever caught drift before a person noticed it

Every version bump in this CHANGELOG from v14 through v24.13 was reactive.
Anthropic's guidance recommends an actual configuration review on a
roughly 3-6 month cadence — partly because skills/hooks/rules built to
compensate for a specific model's limitations become overhead once that
limitation no longer exists. Added `scripts/config-staleness-check.sh`:
model-pin age (parsed from embedded snapshot dates where present),
CLAUDE.md line count, a skill-usage summary (delegates to item 4's
report), and git-based "not touched in 6+ months" flags for rules/hooks.
Non-blocking, informational only — it surfaces candidates, a human decides
what to do with them. `session-start.sh` reminds at 90+ days since last
run, once per session, never repeats mid-session.

### Also fixed while auditing (not part of the 10 above)

- `.claude/rules/feature-algorithm.md`'s own title comment was still
  "v24.8-OPTIMAL" — 6 versions behind the file's own actual content.
- `.claude/hooks/session-start.sh`'s startup banner `echo` was still
  "v24.12-OPTIMAL".

Neither is in `scripts/version-check.sh`'s checked-file list, and neither
matches its repo-wide sweep regex (`v2[0-3]` only — doesn't match `v24.x`
at all). This is the third time in this repo's own history that exact
class of blind spot has surfaced (see v24.13's entry, which found 4 more
instances of it). Noted in `ANALYSIS.md` as a gap in `version-check.sh`
itself worth fixing directly, not just in the individual files it keeps
failing to catch.

### Scope discipline

No skills, agents, commands, or rules added or removed. Hooks: 14 → 15
(`skill-usage-tracker.sh`). Scripts: 18 → 20 (`skill-usage-report.sh`,
`config-staleness-check.sh`). Both counted directly from disk and matched
against `.claude/settings.json`'s `metadata` before packaging — verified
via `scripts/version-check.sh`.

### Verification

`python3 -c "import json; json.load(...)"` on `.claude/settings.json` after
every batch of edits — valid throughout. `bash -n` on every new/modified
`.sh` file. `scripts/config-staleness-check.sh` and
`scripts/skill-usage-report.sh` both actually run against this repo (not
just syntax-checked) to confirm their output is sensible — the staleness
check correctly flagged `memory-manager`'s model pin as 296 days old on
its first real run, which is accurate and expected, not a bug. A repo-wide
grep sweep for both the PRD-reread pattern (3rd time this exact sweep has
been run across this repo's history) and stale version strings, run after
all other changes — both came back clean. `bash scripts/version-check.sh`
run to completion (0 failures) after this entry was added.

---

## v24.13-OPTIMAL — 2026-07-20

### Merging two independent branches that both descended from v24.10

This repo's own history (v24.11/v24.12, below) hardened Context Slicing into
checked, measured behavior. Separately, in a different chat session with no
visibility into that work, another branch was built starting from the same
v24.10-OPTIMAL zip — asked to fix the same underlying complaint ("the
framework re-reads the whole PRD on every task/phase/agent/`/go`") — and
found a completely different, non-overlapping set of call sites. The user
uploaded both for comparison and asked for a merge. Every claim below was
verified by diffing actual files between the two zips, not by trusting
either side's own changelog.

### What the incoming branch found that this repo's v24.11/v24.12 had missed

Both this repo's v24.11 and v24.12 work stayed inside `.claude/commands/`,
`.claude/rules/*.md` (partially — see below), `.claude/hooks/`, and
`scripts/`. Neither ever opened `.claude/commands/test.md`, `debug.md`,
`review.md`, `release.md`, `.claude/skills/meta/prompt-master/framework-task-brief.template.md`,
or `.claude/agents/memory-manager.md` — all 6 still read stale
`PROJECT_CONTEXT.md` fields (moved out in v24.10) or opened `docs/PRD.md`
directly:

| File | Problem |
|---|---|
| `.claude/commands/test.md` | Coverage target + Domain Rules from `PROJECT_CONTEXT.md` (stale since v24.10); AC read from `docs/PRD.md` directly instead of the feature's own `.claude/context/features/*.md` slice |
| `.claude/commands/debug.md` | Same `PROJECT_CONTEXT.md`/`docs/PRD.md` staleness |
| `.claude/commands/review.md` | Step 1: "Read `PROJECT_CONTEXT.md` → domain rules + acceptance criteria" — both fields moved out in v24.10 |
| `.claude/commands/release.md` | Pre-flight coverage check + Step 4.5 brand-voice-brief both fell back to `PROJECT_CONTEXT.md` / PRD ambiguously |
| `framework-task-brief.template.md` | Orchestrator's delegation brief looked up Quality Gate content directly in the raw PRD for every parallel sub-agent spawn |
| `.claude/agents/memory-manager.md` | `brand-voice-brief.md` doc cited "PRD's Product Category / Target Audience / Brand Personality sections" as its source |

**Ported** all 6 fixes onto this repo's v24.12 base: `test.md`/`debug.md` now
read `.claude/context/domain-model.md` + the feature's own
`.claude/context/features/*.md` slice (with a session-cache reuse check,
matching `/go`'s own STEP 0.1b pattern); `review.md` Step 1 does the same,
plus routes to `nfr-security.md`/`ux-behavior.md`/`interaction.md` for
quality-gate-shaped diffs; `release.md` reads `nfr-security.md` for coverage
and gets 3 new `PROJECT_CONTEXT.md` App Identity fields (Product Category,
Target Audience, Brand Personality — added to `/init-prd` STEP 3.2's
template) for Step 4.5 instead of ever touching the PRD.

### A correction made during the port

The incoming branch's `release.md`/`framework-task-brief.template.md` fixes
pointed at a **new slice it had invented**, `.claude/context/quality-gates.md`,
on the assumption that the PRD has a "Section 9: 13 Quality Gates." That
assumption was never verified against this repo's actual files and turned
out to be wrong: `.claude/rules/quality-gates.md` already exists, is a
**static, framework-generic 14-gate file** (compile/lint/coverage/
force-unwrap/security-scan/a11y-scan/placeholder-text/architecture-
compliance/swift6/ux-copy/hardcoded-values/tap-target + 2 manual gates), not
derived from any project's PRD — only GATE 13/14 individually cited PRD
Section 15/16, and this repo's own v24.11 (below) had already fixed exactly
those two to read `ux-behavior.md`/`interaction.md` instead. There is no
PRD Section 9 quality-gate list anywhere in this framework.

Fixed during the port: dropped the invented `quality-gates.md` slice
entirely (never added to `/init-prd`'s Context Slice Index or STEP 3 in this
merge). `release.md`'s pre-flight check and `framework-task-brief.template.md`'s
`Target State`/`Acceptance Criteria` columns now point at the real
`.claude/rules/quality-gates.md`. Also corrected the template's own example,
which said "agent Security → Quality Gate 7 (Security)" — the real gate
number is **GATE 5**, per `.claude/rules/quality-gates.md`.

### Drift found in v24.12 itself, fixed here

Running this repo's own `scripts/version-check.sh` directly against the
uploaded v24.12 zip surfaced 2 failures v24.12 shipped with:
- `.claude/settings.json`'s `metadata.version` was still `v24.10-OPTIMAL`
  despite the top-level `version` field correctly saying `v24.12-OPTIMAL`
- `metadata.hooks` was still `13`, one behind the real `14` after
  `context-slice-guard.sh` was added

Also found, pre-dating v24.12 (not part of `version-check.sh`'s checked
file list, so never caught): `.mcp.json`'s `_version` and the header comment
in `.github/workflows/ios-ci.yml` were both still `v24.10-OPTIMAL`;
`.claude/rules/checkpoint-format.md`'s header was likewise still
`v24.10-OPTIMAL`; `HUONG-DAN-SU-DUNG.md`'s title was still `v24.8-OPTIMAL`.
All bumped to v24.13-OPTIMAL. The footer in `CLAUDE.md` was also missing an
entire `v24.11 = ...` summary line despite `CHANGELOG.md` having a full
v24.11 entry — added.

### Repo-wide sweep after the merge — 2 more copies of the same pattern found

Neither this repo's own v24.11/v24.12 work nor the incoming branch had
opened `.claude/rules/architecture.md` or `docs/BUILD_WORKFLOW.md`. A
repo-wide grep for `PRD Section [0-9]` / `read the PRD` / stale
`PROJECT_CONTEXT.md` patterns after the merge found:
- `.claude/rules/architecture.md` — "Pre-Feature Checklist" read "PRD
  Section 13 (Animation Contract)" / "PRD Section 14 (Security Contract)"
  directly, a near-duplicate of `feature-algorithm.md`'s PRE-STEP (already
  fixed in v24.11 below). Its own `STEP 5 → Tests` gate also still said
  "Coverage ≥ target in PROJECT_CONTEXT.md" — the same residual
  `feature-algorithm.md` had before v24.11 fixed it there but not here.
- `docs/BUILD_WORKFLOW.md` — a **3rd, older copy** of the same Feature
  Implementation task template (`TASK_3.1` area), with both the raw
  PRD-section-read lines and its own stale coverage-gate line.

Fixed all 4 to point at the same slices as their sibling copies
(`.claude/context/design-system.md`, `nfr-security.md`,
`domain-model.md`, `features/*.md`).

### Scope discipline

No skills or agents added or removed. Commands (12), hooks (14), rules (10)
unchanged from v24.12 other than the `metadata.hooks` drift fix above —
verified via `scripts/version-check.sh`, which passes clean after this
entry (see below).

### Verification

`python3 -c "import json; json.load(...)"` on `.claude/settings.json` after
every edit — valid throughout. `bash scripts/version-check.sh` run at the
end of this release: all checks pass, including the repo-wide stale-version
sweep.

---

## v24.12-OPTIMAL — 2026-07-20

### Hardening the Context Slicing loop — from "architecture" to "checked"

v24.10 built the slice architecture; v24.11 (previous entry below) closed
two places it wasn't consistently adopted. Both were still, at bottom,
**prose-enforced**: nothing checked that a slice-only read actually
happened, and a PRD-change advisory could be printed once and silently
never acted on. This entry, requested by the user after a discussion of
Context Slicing's strengths and limitations, converts each soft spot into
something a script actually checks — and along the way found one real bug
in v24.10/v24.11 that wasn't part of the original request.

**1. `file-changed.sh` was reading the wrong variable — likely never fired
correctly.** It read `$CLAUDE_CHANGED_FILE` (an env var). `.claude/settings.json`
invokes it as `bash .claude/hooks/file-changed.sh "$CLAUDE_TOOL_FILE"` — a
**positional argument** — the same convention `post-edit.sh` already used
correctly (`FILE="${1:-}"`). `$CLAUDE_CHANGED_FILE` is never set anywhere in
this wiring, so `CHANGED_FILE` fell through to its `"unknown"` default on
every invocation, meaning the entire v24.10/v24.11 PRD-diff block — the
"only regenerate the sections that changed" logic — could never have
matched a real path in an actual session. Found by comparing the hook body
against its own settings.json entry, not assumed. Fixed to read `$1`
(`CHANGED_FILE="${1:-${CLAUDE_CHANGED_FILE:-unknown}}"`), env var kept as a
fallback in case something else invokes it differently.

**2. No verification that a flagged PRD change was ever acted on.** v24.11's
hook printed "regenerate these slices" and moved on — nothing tracked
whether Claude did. Added a **pending-verification ledger**
(`.claude/context/.prd-snapshot/pending-verification.log`), written by a
new shared library `scripts/lib/prd-slice-diff.sh` (the old diff logic,
extracted out of `file-changed.sh` so `session-start.sh` can call it too —
see #3). Every flagged `(slice, heading)` pair gets a ledger line; the line
is cleared the moment that slice file is next written (`file-changed.sh`
now also fires on `.claude/context/*.md` writes, checking the ledger and
printing `✅ [ContextSlice] … verification cleared` when it matches). Loop
closes in real time within the same session instead of needing a separate
check-back step.

**3. PostToolUse can't see edits made while Claude Code wasn't running.**
`file-changed.sh` only fires on Claude's own Write/Edit/str_replace/MultiEdit
tool calls — a human editing the PRD directly in Xcode/VS Code between
sessions produces no event at all. `session-start.sh` now sources
`prd-slice-diff.sh` and runs the same section-diff once per session against
whatever PRD file it can find, and prints any ledger entries still
unresolved from before. This is the one case #1's fix alone couldn't cover.

**4. STEP 0.1b ("read only the listed slice") had no check behind it.**
Added `.claude/hooks/context-slice-guard.sh`, wired as a new `PreToolUse`
entry (matcher `Read`) in `settings.json`. When a Read targets
`.claude/context/features/*.md`, it compares the path against
`PROGRESS.md`'s `CURRENT_TASK` → `Context` column and prints a note (not a
block) on mismatch. Deliberately **warn-only**: PROGRESS.md table parsing
here is best-effort text matching, and reading an extra slice is wasteful,
not unsafe — a false-positive block would be worse than the cost it
prevents. Only checked for feature slices; the 5 general slices
(`domain-model.md`, `design-system.md`, `nfr-security.md`, `ux-behavior.md`,
`interaction.md`) are read every Phase 4+ feature by design, so flagging
those would be pure noise.

**5. No standalone way to check the whole system is in sync.** Added
`scripts/context-slice-audit.sh` — 3 checks: pending-verification ledger
empty, every `.claude/context/*.md` path `PROJECT_CONTEXT.md`'s index table
references exists on disk, every `context/*.md` path in `PROGRESS.md`'s
`Context` column exists on disk. Wired into `/ci` (Step 0, before
SwiftLint — meaningful even pre-code) and `/review` (Step 1.0, so a review
against a stale slice says so up front). Also runs as its own `ci-checks.sh`
section. Verified end-to-end with a fixture project: PRD edit → 2 ledger
entries → audit fails → both slices regenerated → ledger empties → audit
passes.

**6. GATE 14 (quality-gates.md, Phase 4+, manual) had no automated
pre-check for its objectively greppable items.** Added a new `ci-checks.sh`
section: flags manually-`.present()`ed view controllers (should be
`.sheet()`), and `Form`/`TextField` usages missing
`.scrollDismissesKeyboard`. `NavigationView` (deprecated vs. required
`NavigationStack`) was already checked in the Architecture section, so
GATE 14's 4th item is covered there, not duplicated. **GATE 13 got no
automated check** — JTBD, target emotion, and cognitive-load budget aren't
mechanically checkable; adding a grep that doesn't actually verify the
thing would be worse than leaving it manual and saying so.

**7. Context Slicing's entire savings claim had zero measurement behind
it.** `/go` STEP 0.1b now appends one log line per slice-load decision to
`.claude/agent-memory/session-log.md`
(`[context-slice] TASK=… SLICE=… ACTION=read|reuse|skip SLICE_LINES=… PRD_LINES=…`).
New `scripts/context-savings-report.sh` tallies these into an actual
lines-read-vs-lines-a-full-PRD-read-would-have-cost number. Still a line
count, not an exact token count — flagged as such in the report output —
but it's now a real, re-checkable figure instead of an architectural
assertion with nothing behind it.

**8. `/init-prd` STEP 3 (and `/onboard-existing` STEP 2) never created a PRD
snapshot baseline at generation time.** Without one, the first real PRD
edit after `/init-prd` would hit `prd_diff_and_ledger`'s "first run" branch
— which exists specifically to avoid a false-positive diff against nothing
— and silently skip reporting that very first change. Both commands now
call `prd_diff_and_ledger` once immediately after slice generation, so the
baseline reflects the PRD as already fully captured in the slices just
written, and the diff/ledger/audit system is live from day 1.

**Not changed / left alone on purpose:** `context-slice-guard.sh` stays
warn-only (see #4) — no plan to make it blocking. `ci-checks.sh`'s
pre-existing `set -euo pipefail` + `grep | wc -l` pattern can abort the
whole script early in a repo with literally zero matching Swift files
(observed during testing, in an isolated fixture with no App-Skeleton code)
— pre-existing behavior, not introduced by this entry, not touched here
since a real project always has *some* Swift files by the time `/ci` runs.

**Testing:** every new/changed script passed `bash -n`. `prd-slice-diff.sh`
+ `context-slice-audit.sh` + `context-slice-guard.sh` +
`context-savings-report.sh` were each exercised against a hand-built
fixture project (fake PRD, PROGRESS.md, PROJECT_CONTEXT.md, context
slices) covering: first-run baseline creation, a real PRD section edit,
ledger population with per-feature resolution via `F-\d\d\d` IDs, ledger
clearing on slice regeneration, audit pass/fail in both states, and all 4
guard-hook branches (correct slice / wrong slice / non-Read tool / general
slice). GATE 14's 2 new checks were verified against small hand-written
Swift fixtures containing a real `.present()` call and a real `Form` +
`TextField` missing `.scrollDismissesKeyboard`.

---

## v24.11-OPTIMAL — 2026-07-19

### Closing 2 gaps in the v24.10 Context Slicing work

v24.10 (previous entry below) added `.claude/context/*.md` slices and taught
`/go` §0.1b to load only the slice a task's PROGRESS.md `Context` column
points at. This entry closes two places where that architecture was adopted
inconsistently — found by direct file/line audit, not assumption, during a
review requested by the user of the actual v24.10-OPTIMAL zip in production.

**1. `.claude/context/design-system.md` and `nfr-security.md` only ever
covered PRD Section 12-14. Section 15 (UX Psychology), 16 (Interaction
Choreography), and 17 (Native iOS Integration) were never sliced.** As a
result, three files still said "read the PRD" directly for this content —
undermining the whole point of slicing, since two of them run on every
Phase 4+ feature:
- `.claude/rules/ux-hig-enforcement.md` — GATE UX-1 (line 27) and GATE UX-2
  (line 42) said "read the PRD" / "Read PRD Section 16"
- `.claude/rules/feature-algorithm.md` — PRE-STEP (lines 16-19) said "Read
  PRD Section 13/14/15/16" for every single feature, including Section 13/14
  which were *already* sliced into `design-system.md`/`nfr-security.md` at
  the time — the slices existed, this file just never read them
- `.claude/rules/quality-gates.md` — **GATE 13** (line 107) and **GATE 14**
  (line 116), both `Phase 4+`, i.e. re-run per feature, said "Claude reads
  PRD Section 15" / "Section 16"

Fixed: added `.claude/context/ux-behavior.md` (PRD §15) and
`.claude/context/interaction.md` (PRD §16-17) as two new slices, created by
`/init-prd` STEP 3.4b/3.4c and `/onboard-existing` STEP 2 (both updated).
All three files above now point at the slices instead of the PRD. Also
caught and fixed a pre-existing section-number drift in
`/onboard-existing` STEP 2, where `design-system.md` was sourced from "PRD
Section 13-16" and `nfr-security.md` from "PRD Section 19-20" — both
inconsistent with `/init-prd`'s own STEP 3.4/3.5 (12-13 and 7/14). Now
aligned to the same numbers in both commands.

**2. `.claude/hooks/file-changed.sh` was not actually incremental.** On any
PRD edit it printed "PRD file changed — Claude should re-read and update
PROJECT_CONTEXT.md" — a full re-read + rewrite of the whole
`.claude/context/` tree regardless of which section changed, the same cost
the v24.10 slicing work was meant to remove, just relocated to this hook.

Fixed: the hook now splits the PRD into its `## ` sections, hashes each one,
and diffs against a cached snapshot at
`.claude/context/.prd-snapshot/prev/` (sha256sum on Linux, `shasum -a 256`
fallback for macOS). It reports exactly which section(s) changed and which
slice each maps to (same section-number convention used throughout
`.claude/rules/*.md`, with a keyword fallback for PRDs that don't number
sections the same way), so only those slices get regenerated — not the
whole tree. Section 5 (Features) changes additionally grep the diffed
section body for `F-\d\d\d` IDs so Claude knows which
`.claude/context/features/*.md` files to check. First run on a project
creates the baseline snapshot with nothing to report; a touched-but-
unchanged PRD (e.g. re-saved with no edits) correctly reports zero affected
sections instead of triggering a re-read.

---



### 🔀 Comparative audit — parallel iOS-Codex-Framework (v1.3) vs. this framework (v24.9)

The user asked for a full diff/audit between this framework and
`iOS-Codex-Framework-v1.3` — a Codex CLI port of this framework's own
`v24.5-SYNTHESIS` base, which then evolved independently (its own
`.codex/CODEX_MIGRATION_NOTES.md` documents the conversion decisions and, in
its own words, 3 genuinely new additions made only on that side:
`onboard-existing` v1.0, `migrate-uikit-swiftui` v1.2, and "Context Slicing"
v1.3). This entry ports what that comparison found to be real, evidenced
improvements — and explicitly does not port anything the comparison couldn't
support with direct evidence.

### Comparison method
Both archives were unzipped and read in full. Every claim below is anchored
to actual file content and paths in one or both archives, not to either
side's own changelog claims (matching this framework's own standing practice
of re-verifying rather than trusting prior self-reports — see the v24.9
entry above for why that matters).

### Comparison results by criterion

**1. Quality gate reliability** — Byte-identical between the two lineages.
`rules/quality-gates.md` and `.claude/rules/quality-gates.md` diff to only
cosmetic renames (Codex↔Claude, `AGENTS.override.md`↔`CLAUDE.local.md`,
version string). No difference to port either direction.

**2. UX psychology / native-behavior-pattern enforcement** — Byte-identical
(`ux-hig-enforcement.md`, `emotion-design/SKILL.md`, same cosmetic-only
diff). **Important finding, stated plainly**: the task brief that prompted
this comparison described this gap as already patched by a
"ux-psychology-gap-filler skill." No file by that name, and no reference to
Hick's Law, Fitts's Law, the Peak-End Rule, or similar named
cognitive-psychology principles, exists anywhere in either archive (checked
with a case-insensitive search across every `.md` file in both). The
`emotion-design` skill covers delight/micro-interactions/animation
thoroughly but does not name or structurally enforce those specific laws in
either lineage. Since Codex has no stronger version of this to port from,
nothing was changed here this release — flagging honestly rather than
inventing new enforcement content that wasn't part of what this comparison
was scoped to evidence.

**3. Automation / less human-in-the-loop** — **Codex lineage wins on 3
specific, evidenced points**, all ported this release:
- `onboard-existing` (`.codex/skills/commands/onboard-existing/SKILL.md` +
  `scripts/audit-existing-codebase.sh`) — real capability gap: this
  framework's only entry point, `/init-prd`, always assumes a project
  starting from zero. Ported as `/onboard-existing` +
  `scripts/audit-existing-codebase.sh`.
- `migrate-uikit-swiftui` (`.codex/skills/commands/migrate-uikit-swiftui/SKILL.md`
  + `scripts/uikit-inventory.sh`) — no equivalent existed here. Ported as
  `/migrate-uikit-swiftui` + `scripts/uikit-inventory.sh`.
- Context Slicing (`.codex/CODEX_MIGRATION_NOTES.md` → "Context Slicing
  (v1.3)"; `.codex/skills/commands/init-prd/SKILL.md` STEP 3, `go/SKILL.md`
  STEP 0/0.1b) — confirmed this framework's `/init-prd` and `/go` still load
  the *entire* filtered PRD into `PROJECT_CONTEXT.md` and re-read it whole on
  every `/go` restart (verified by reading both files directly — no slicing
  present before this release). Ported: `PROJECT_CONTEXT.md` is now a small
  always-read index; detail moves to `.claude/context/{domain-model,
  design-system,nfr-security}.md` + `.claude/context/features/*.md`, loaded
  per-task via a new `Context` column already present in this framework's
  own `PROGRESS.md` phase tables (extended to Phase 4 features) and a new
  `ACTIVE_CONTEXT_SLICES` field in `CHECKPOINT.md`. Added status code
  `🔍 NEEDS_VERIFICATION` to `.claude/rules/checkpoint-format.md` (used by
  the two new commands above). Backward compatible: pre-v24.10 projects
  (no `.claude/context/`) still work — `/go` falls back to reading
  `PROJECT_CONTEXT.md` as the old full file.

**4. Maintainability / extensibility** — No clear evidence either lineage is
categorically better; both scored on the same skill/rule/hook conventions.
Not treated as a difference.

**5. Error handling & rollback** — **This framework (Claude Code side)
already stronger, evidenced directly from the Codex lineage's own
documentation, not assumed:**
- `.codex/CODEX_MIGRATION_NOTES.md` states plainly that of the 12 hook
  events converted, only `PreToolUse`/`PostToolUse` are
  documentation-confirmed to actually fire on Codex CLI; the other 9
  (including `PreCompact`, the hook this framework relies on to save
  `CHECKPOINT.md`/`agent-memory/` before context loss) are "an
  educated guess, NOT confirmed Codex actually emits these events." This
  framework's 13 hooks are all registered through Claude Code's own
  documented, matcher-based `settings.json.hooks` mechanism with no such
  caveat.
- `.codex/AGENTS_SUBAGENT_NOTES.md` states the 7 "subagents" converted for
  Codex are simulated expert roles running in the same session, explicitly
  **not** real parallel subagents — true Codex subagents would need
  additional `[agents.*]` config the migration author declined to hard-code
  because the schema wasn't confirmed. This framework's 7 agents are real,
  independently-invokable subagents via Claude Code's native Task-tool
  mechanism (`.claude/agents/*.md` + `settings.json`).
- `.codex/CODEX_MIGRATION_NOTES.md`'s own "Plugins" section states the
  `.claude-plugin/`/`plugins/` marketplace bundle (this framework's
  `ios-core`/`ios-quality`/`ios-release`, installable via
  `plugins/install.sh`) was never converted for Codex at all.
Nothing ported in this direction — noting it here because the comparison
was symmetric even though the outcome wasn't.

### Changes made this release
- **NEW** `.claude/commands/onboard-existing.md` (adapted from Codex
  `onboard-existing/SKILL.md`, translated to this framework's native
  `.claude/commands/` slash-command convention and Context Slicing layout).
- **NEW** `.claude/commands/migrate-uikit-swiftui.md` (adapted from Codex
  `migrate-uikit-swiftui/SKILL.md`, same treatment).
- **NEW** `scripts/audit-existing-codebase.sh`, `scripts/uikit-inventory.sh`
  (ported as-is — both scripts are framework-path-agnostic bash with no
  `.codex`/`.claude` references, only the header comment was updated).
- **CHANGED** `.claude/commands/init-prd.md` STEP 3/4 — Context Slicing.
- **CHANGED** `.claude/commands/go.md` STEP 0/0.1b, SECTION 2.1/2.2 —
  reads/writes the active context slice instead of the whole
  `PROJECT_CONTEXT.md`.
- **CHANGED** `.claude/rules/checkpoint-format.md` — added
  `ACTIVE_CONTEXT_SLICES` field and `🔍 NEEDS_VERIFICATION` status code.
- **CHANGED** `.claude/hooks/pre-compact.sh` — also stages
  `CHECKPOINT.md`/`PROGRESS.md` before the compaction commit, so
  `ACTIVE_CONTEXT_SLICES` survives compaction.
- **CHANGED** `.claude/commands/README.md`, `CLAUDE.md`, `README.md`,
  `.claude/settings.json`, `.mcp.json`, `.github/workflows/ios-ci.yml` —
  version bump (v24.9→v24.10) and count updates (10→12 commands, 17→19
  variants, 14→16 scripts). Skills (82), hooks (13), rules (10), agents (7)
  unchanged — nothing in those categories was added or removed this release.
- **NOT CHANGED** (audited, found identical or already stronger — see
  comparison above): `.claude/rules/ux-hig-enforcement.md`,
  `.claude/rules/quality-gates.md`, `.claude/skills/ui/emotion-design/SKILL.md`,
  hook registration mechanism, subagent model, plugin/marketplace packaging.
- **NOT ATTEMPTED**: fixing the pre-existing `README.md` "Numbers at a
  Glance" table drift (still reads 77 skills / 12 hooks, while
  `.claude/settings.json.metadata` and this same file's own footer both
  correctly say 82/13 — a stale-count bug that predates this release and
  wasn't introduced or found by the Codex comparison). Also left untouched:
  a pre-existing self-reference bug in `CLAUDE.md`'s v24.8 history footnote
  ("v24.8 = v24.9-OPTIMAL merged with the parallel v24.9-OPTIMAL lineage" —
  should read v24.7/v24.6 per the v24.8 CHANGELOG entry above). Both are
  real drift but out of scope for a Codex-comparison-driven release; noted
  here rather than silently left for the next reviewer to rediscover.

---

## v24.9-OPTIMAL — 2026-07-06

### 🔍 Fix — 4 issues found by an independent comparison of v24.7 vs. v24.8

The user asked for a comprehensive comparison between the uploaded v24.8 and
its own v24.7 parent. Rather than accept v24.8's own changelog/audit claims
at face value, the comparison ran the actual scripts, diffed real file
content, and cross-checked every count against reality. That process found
4 issues **in v24.8 itself**, none caught by v24.8's own merge audit:

**1. `metadata.permissions_allow` was stale (54) while the real
`permissions.allow` array had 56 entries** — matching what `CLAUDE.md`
already correctly claimed. This is the exact same drift *class* v24.6 and
v24.8 each fixed elsewhere, recurring a 4th time, this time inside the JSON
metadata block itself — the one place meant to be the source of truth.
**Root cause:** `version-check.sh` (even the v24.8 version) only ever
compared `CLAUDE.md`/`README.md` claims against reality; it never validated
`settings.json`'s own `metadata.*` object against reality. Fixed the data
(54→56) **and** the root cause (see item 5 below).

**2. Internal self-contradiction in `scripts/version-check.sh`'s own
comment.** The v24.8 comment explaining why the stale-version sweep was
widened claimed the string found in `.mcp.json`/`ios-ci.yml` was
`"v24.8-OPTIMAL"` — but `CHANGELOG.md`'s own v24.8 entry says those files
were frozen at `"v16.0-PRODUCTION"` and `"v15.1-PRODUCTION"` respectively.
Both can't be true. Corrected the comment to match the CHANGELOG account and
flagged the correction inline so it isn't silently rewritten as if it were
always right.

**3. `README.md`'s file-tree diagram still showed
`HUONG-DAN-SU-DUNG-IOS-FRAMEWORK-v15.md`/`v17.md` at repo root** — but
v24.8 itself moved them to `docs/archive/`. The archiving work in v24.8
created this exact stale reference and nothing caught it. Fixed.

**4. `STRUCTURE.md` was untouched — byte-identical — all the way from
before v24.7 through v24.8**, despite being badly stale: it claimed "14
lifecycle hooks" (actual 13), "77 skill files" (actual 82), and placed
`ANALYSIS.md`/`CHANGELOG.md` under `docs/meta/` (they're at repo root; a
genuinely stale, incomplete duplicate of `ANALYSIS.md` — missing every entry
from v24.5 onward — was in fact still sitting in `docs/meta/` unreferenced
except by this same stale line in `STRUCTURE.md`). Neither this framework's
own v24.6/v24.7 work nor v24.8's merge audit ever opened this file. Fixed
the layout diagram's counts and paths; archived the stale `docs/meta/`
duplicate to `docs/archive/ANALYSIS-stale-v24.4-duplicate.md` with an
explanatory note; left `STRUCTURE.md` §1 (the 2026-06-21 bug list) untouched
since it's accurate *history*, not a live claim.

**5. Root-cause fix, not just another one-off correction:** added a
`metadata.*` self-check block to `version-check.sh` that validates
`settings.json`'s own `metadata.version/skills/commands/hooks/rules/agents/
permissions_allow/permissions_deny` fields against the same real,
independently-computed values the rest of the script already uses — closing
the specific blind spot that let finding #1 happen. Verified this actually
catches drift (not just a check that trivially always passes): temporarily
set `metadata.permissions_allow` to a wrong value, confirmed the script
fails with exit code 1 and prints the mismatch, then restored the correct
value and reran to confirm a clean pass.

### On the pattern itself
This is now the 5th time in this framework's history that the same root
cause — a claim about the repo's own state going unverified — has been
found by the *next* review, not the one making the claim (v21.0 → the
2026-07-05 expert audit → v24.6 → v24.8 → this one). Each fix has been real
and each new check has been genuine. But "the next reviewer finds one more
blind spot" is a pattern, not a coincidence, and it will likely continue:
`version-check.sh` still does not check `STRUCTURE.md`'s prose claims (only
regressing to a stale-string grep would catch that, and even this pass fixed
it by hand, not by extending the script to parse prose). Documenting this
plainly rather than claiming v24.9 is now exhaustively self-checking.

**Skill/script/hook/rule/agent counts:** all unchanged from v24.8 (82 / 14 /
13 / 10 / 7) — this release corrected data and tooling, not scope.

### One more found while validating this release
Running the widened sweep after fix #2 immediately flagged
`scripts/version-check.sh` itself — its own comments now cite
`v16.0-PRODUCTION`/`v15.1-PRODUCTION`/`v22.0-STRUCTURE` as documented
historical examples, exactly the way `CHANGELOG.md` does, but the sweep
didn't exclude this file the way it excludes `CHANGELOG.md`. Added it to the
exclusion list with the same rationale. Verified by re-running the full
script to a clean pass afterward — included here as one more data point for
the pattern noted above, not hidden as a clean one-shot fix.

---

## v24.8-OPTIMAL — 2026-07-06

### 🔀 Merge — two parallel lineages reconciled

Both `v24.7-OPTIMAL` and a separate `v24.6-OPTIMAL` build had independently
evolved from the same `v24.5-SYNTHESIS` base (one via a third-party review
session, one directly). User uploaded v24.7 for comparison; this release
merges both, keeping every genuine improvement from each side and fixing
gaps present in **both** parents.

**Kept from v24.7 (base for this merge):**
- Skill name-collision fix (`ios-onboarding`/`ios-notifications`/
  `ios-monetization-ux` registered twice under identical `name:` — merged
  content, removed duplicates, 83→80 skills).
- `CREDITS.md` — attribution to Dimillian/Skills and steipete/agent-scripts
  (verified independently via web search: Dimillian/Skills is a real,
  MIT-licensed public repo with matching skill names — the lineage claim
  checks out).
- `generators/networking-layer`, `generators/deep-linking` (82 skills total).
- `scripts/crash-symbolicate.sh`, `scripts/sim-log-capture.sh` — real
  executable diagnostic tools (not just guidance skills).
- `.claude/agent-teams/`, `.github/workflows/ios-ci.yml` (pre-existing,
  audited for the first time this round).

**Re-added from the parallel v24.6-OPTIMAL (was missing from v24.7):**
- `scripts/safe-launch.sh` — emergency-checkpoint wrapper for rate-limit
  interruptions (see the v24.6 entry above for full detail). This had been
  lost entirely in the v24.7 lineage.
- `scripts/version-check.sh`'s repo-wide stale-version sweep — v24.7's copy
  had reverted to the pre-v24.6 version (source-of-truth + count checks only,
  no sweep), which is *why* `.mcp.json` and `ios-ci.yml`'s stale versions
  (below) went undetected in v24.7.

**New in v24.8 (fixes found during the merge itself, present in *both* parents):**
- `version-check.sh` sweep widened from `.sh`/`.md` only to also cover
  `.json`/`.yml`/`.yaml` — this is what caught `.mcp.json` (`_version:
  "v16.0-PRODUCTION"`) and `.github/workflows/ios-ci.yml` (header comment
  `v15.1-PRODUCTION`), both untouched since some point well before v24.5.
- `version-check.sh` now also validates **hooks count** and **permissions
  count** claims in `CLAUDE.md`/`README.md` footers — found CLAUDE.md
  claiming "17 commands · 12 hooks · 54 allow" while reality was 10/13/56.
  No prior check ever validated these two numbers.
- `version-check.sh` false-positive fix: the sweep now only flags a file as
  stale if it has an old version string **and never mentions the current
  version anywhere** — otherwise files that legitimately explain lineage
  history (e.g. "v24.8 = v22.0-STRUCTURE-FIX + ...") would incorrectly
  trip the check.
- `version-check.sh` wired into `.github/workflows/ios-ci.yml` as an actual
  CI job (`version-consistency`, runs before build) — both parent lineages'
  own changelogs *said* this should happen but neither did it.
- Archived `HUONG-DAN-SU-DUNG-IOS-FRAMEWORK-v15.md` and `-v17.md` (both
  stale — titles/content describe v15/v21-era "3 teams merging" history no
  longer accurate — and both duplicated byte-for-byte under `docs/meta/`)
  to `docs/archive/`. Replaced with one current `HUONG-DAN-SU-DUNG.md`.
- `scripts/safe-launch.sh` and `scripts/sim-log-capture.sh` were completely
  unreferenced anywhere Claude Code would discover them (plain scripts have
  no auto-discovery the way `.claude/skills/` does). Added a new "Operational
  Scripts" table to `CLAUDE.md` and a cross-reference from
  `quality/memory-concurrency-audit`.
- `.claude/skills/INDEX.md` GENERATORS section header said "(3 skills)" while
  listing 5 — fixed.

**Skill count:** 82 (unchanged — this merge added scripts and docs, not skills).
**Script count:** 13 → 14 (`safe-launch.sh` restored).

### Honesty note
This merge was done by comparing file trees and content directly (diffs,
targeted greps, running both parents' own `version-check.sh` against
themselves) rather than assumed from changelogs alone — several of the
"new in v24.8" fixes above were only found because the merge process itself
required re-auditing files neither parent's own tooling was checking.

---

## v24.6-OPTIMAL — 2026-07-05

### 🩹 Fix — duplicate skill-name collision (found during expert third-party review)

An independent review of the shipped v24.5-OPTIMAL package found that 3 skills
were registered **twice under the identical `name:` frontmatter field, from two
different folders**:

| Skill name | Kept canonical location | Removed duplicate |
|---|---|---|
| `ios-monetization-ux` | `.claude/skills/ui/` | `.claude/skills/advanced/` |
| `ios-notifications` | `.claude/skills/quality/` | `.claude/skills/advanced/` |
| `ios-onboarding` | `.claude/skills/ui/` | `.claude/skills/advanced/` |

This is a different, more severe class of problem than the already-documented
`swift-concurrency`/`swift-testing`/`swiftdata-*` overlap in
`.claude/skills/core/SKILL-OVERLAP-NOTE.md` — those have *different* names with
*similar* trigger descriptions (ambiguous but not colliding); these three had
the *same* `name:` value pointing at two different SKILL.md files with
different code samples, which is a genuine catalog defect, not just an
ambiguous-selection risk.

**Fix:** merged the unique content from each `advanced/` duplicate into its
canonical counterpart (no guidance deleted — `StoreService` transaction
listener + free-trial display helper into `ui/ios-monetization-ux`; APNs
registration + silent push + deep-linking into `quality/ios-notifications`;
welcome-screen hero animation into `ui/ios-onboarding`), then removed the 3
duplicate folders and every reference to their old paths
(`settings.json.skills.registered`, `.claude/skills/INDEX.md`,
`.claude/rules/ux-hig-enforcement.md`).

**Skill count:** 83 → 80 (3 duplicates removed, 0 net capability lost).

### Lesson
This is now the *third* time an audit of this framework has found the same
root cause — team/version merges introducing registry drift
(`ANALYSIS.md` v21.0 entry, the 2026-07-05 expert audit, and now this) —
without a `scripts/version-check.sh` pre-commit hook being run as part of the
release process. That script exists in this repo (see self-correction note
immediately below — it was overlooked while writing this entry, not missing
from the codebase) and should be wired into CI/pre-commit so it actually runs
automatically, since a script nobody executes doesn't prevent drift either.

---

### Self-correction (same-day follow-up)
The entry above (in its first draft) also claimed `scripts/version-check.sh`
"is still not implemented in this package." **That was wrong before the edit
above** — the script already existed and was verified to correctly catch
exactly the kind of drift this entry describes:
```
$ bash scripts/version-check.sh
Source of truth (CLAUDE.md): v24.6-OPTIMAL
  ✓ README.md matches v24.6-OPTIMAL
  ✓ CHANGELOG.md matches v24.6-OPTIMAL
  ✓ .claude/settings.json version field matches (v24.6-OPTIMAL)
  ✓ skills.registered (80) matches SKILL.md files on disk (80)
  ✓ commands map (10) matches command files on disk (10)
All version/count checks passed.
```
Also found and fixed one more instance of the drift class this script
doesn't yet catch: `scripts/ci-checks.sh` had a stale `v24.4-OPTIMAL` string
in its own header comment. `version-check.sh` only checks
README/CHANGELOG/settings.json — extending it to grep all `scripts/*.sh` and
`.claude/hooks/*.sh` headers is a cheap, not-yet-done follow-up.

---

## v24.7-OPTIMAL — 2026-07-05

### Integrated strengths from comparable public frameworks (Axiom, rshankras/claude-code-apple-skills, Dimillian/Skills lineage)

Following an independent-review request, this release imports the specific
strengths identified as gaps against those three projects — original
implementations closing the same functional gaps, not a copy of their code.

**1. Real executable diagnostic scripts (closing the Axiom tooling gap).**
`quality/build-diagnostics` and `quality/memory-concurrency-audit` were
markdown checklists only — no equivalent of Axiom's `xclog`/`xcsym`/`xcui`/
`xcprof` binaries. Added two new, actually-executable scripts:
- `scripts/sim-log-capture.sh` — wraps `xcrun simctl spawn booted log stream`
  with a process-name/subsystem filter and a timeout, so an agent can capture
  structured simulator console output instead of asking the user to paste it.
- `scripts/crash-symbolicate.sh` — wraps `xcrun atos` against a `.ips`/
  `.crash` file and the app's `dSYM` (auto-discovered under
  `~/Library/Developer/Xcode/DerivedData`, or passed explicitly), printing
  symbolicated frames instead of raw addresses.
Intentionally modest (bash + built-in Xcode CLI tools), not a reimplementation
of Axiom's Go/TypeScript toolchain — but real, runnable scripts, not more prose.

**2. Two new code generators (narrowing the rshankras generator-count gap).**
rshankras ships 62 generators against this framework's 3. Closing that gap
fully is out of scope for one release; two of the highest-value ones were
added with original content:
- `generators/networking-layer` — `URLSession` + `async/await` API client
  scaffold: typed `Endpoint` protocol, generic `APIClient`, retry/backoff,
  `Codable` error mapping.
- `generators/deep-linking` — Universal Links + custom URL scheme handling,
  `NavigationPath`-based deep-link router, App Intents entry point for Siri/
  Shortcuts.

**3. Attribution correction (Dimillian/Skills lineage).**
Several skill names in this framework's core set (`swift-concurrency*`,
`swiftui-liquid-glass`/`swiftui-ui-patterns`, `swiftui-view-refactor`,
`swiftui-performance-audit`, `ios-debugger-agent`) share a naming lineage
with the public `Dimillian/Skills` (Thomas Ricouard) and `steipete/agent-scripts`
(Peter Steinberger) collections, most likely via an intermediate fork
absorbed into this framework's original "Team1/Team2/Team3 v10 base" (see the
v21.0 entry below). No prior version of this file disclosed that. Added
`CREDITS.md` at the repo root documenting it. This corrects the provenance
record; no code changed as a result.

**Explicitly not done (said plainly rather than silently skipped):**
- Did not port Axiom's Go-based `xcui`/`xcprof` — no Go toolchain assumed for
  this framework, and reimplementing them well is a multi-week effort.
- Did not add the remaining ~59 rshankras-style generators — two were chosen
  by likely usage frequency for the six portfolio apps; the rest should be
  added on demand, not speculatively.
- Did not extend `version-check.sh` to cover `scripts/*.sh` header comments —
  noted as a follow-up, not done here to keep this release's diff reviewable.

---

## v24.5-OPTIMAL — 2026-07-05

### 🔀 Synthesis — external competitive audit against Axiom and claude-code-apple-skills

Following a user-requested comparative audit against two public Claude Code
Apple-platform skill collections (CharlesWiltgen/Axiom, 260 skills + 41 agents,
runtime diagnostics-focused; rshankras/claude-code-apple-skills, 147 skills,
62 code generators), this release imports the two capability classes this
framework was genuinely missing. No existing skill content was removed or
rewritten — purely additive.

**Added — `generators/` category (new, 3 skills)**
- `paywall-generator` — StoreKit 2 product fetch/purchase/restore/entitlement
  code, paired with the existing `ios-monetization-ux` strategy skill.
- `auth-flow` — Sign in with Apple + Keychain session persistence, paired with
  the existing `swift-security-expert` skill.
- `analytics-setup` — protocol-first analytics layer (vendor-swappable,
  privacy-checklist included), paired with `protocol-first`.

**Added — `quality/` runtime diagnostics (new, 2 skills)**
- `build-diagnostics` — xcodebuild failure triage order, common Swift 6/SwiftUI
  compiler error → fix map, token-efficient failure summary format. Distinct
  from the existing `ios-debugger-agent` (that's runtime/LLDB; this is
  compile-time).
- `memory-concurrency-audit` — static retain-cycle/data-race review checklist
  with an Instruments verification path for confirmed leaks.

**Added — `App-Skeleton/UI/Theme` and `UI/Components/Buttons` starter code**
- Previously 100% empty (`.gitkeep` only). Now ships `Spacing.swift` and
  `Typography.swift` (aligned with the existing `swiftui-design-principles`
  base-4/8 grid and type scale) and a `PrimaryButton.swift` reference component
  demonstrating token usage + Liquid Glass with pre-iOS-26 fallback.

**Skill count:** 78 → 83. Registered in `settings.json` `skills.registered`,
indexed in `.claude/skills/INDEX.md` under a new GENERATORS section.

---

## v24.4-OPTIMAL — 2026-07-04

### 🔀 Merge — v24.3 + Hook 4/5 (the two branches were still not fully reconciled)

v24.3 merged the `/prompt-audit` branch into v24.1, but did so from a copy of v24.1
taken *before* Hook 4 and Hook 5 were added — so v24.3 was still missing both. This
release adds them on top of everything v24.3 already had, with no regressions in
either direction.

**Kept from v24.3 (unchanged):**
- `/prompt-audit` command (read-only diagnostic-checklist audit of the framework's
  own commands/agents/skills)
- `⛔ Stop Conditions` / `⛔ Scope` additions to `ci.md`, `test.md`, `review.md`,
  `memory.md`, `release.md`, `debug.md`, `ios-orchestrator.md`
- Bug fix: `docs-generator.md` (both copies) — `git add .` → `git add docs/` in
  both occurrences (Step 5 description + AUTONOMOUS LOOP pseudocode)
- `release.md` Step 7 (Submit) confirmation gate before an irreversible action
- Doc-count fix (78 skills / 17 commands / 10 base, consistent everywhere)

**Added back from v24.1 (were missing in v24.3):**
- `release.md` Step 4.5 — Brand Voice Brief via Prompt Master (Hook 4): generates
  `.claude/agent-memory/brand-voice-brief.md` once per app from PRD's Product
  Category / Target Audience / Brand Personality, reused by every future release
  so `asc-metadata-sync` / `asc-whats-new-writer` write in the right tone per app
- `docs.md` Step 5.5 — Audience Brief via Prompt Master (Hook 5): a 3-question
  audience/seniority/purpose check before generating portfolio assets (CV, LinkedIn
  post, interview prep) in Section D — scoped to those 5 files only, technical docs
  and diagrams untouched
- `memory-manager.md` — `brand-voice-brief.md` added back to the list of files it
  maintains
- `FRAMEWORK-BRIDGE.md` — now documents all 5 hooks plus `/prompt-audit` as a
  related-but-separate tool; `skills/INDEX.md` META row updated to match

---

## v24.3-OPTIMAL — 2026-07-04

### 🔀 Merge — reconciled two parallel prompt-master integration branches

v24.1 and a separately-generated v24.2 diverged from the same v24.0 base (v24.2 was
built without visibility into v24.1's hook work). This release merges both, keeping
everything of value from each side and fixing the regressions found in the process.

**Kept from v24.1 (hooks-based integration):**
- `ios-orchestrator` §4.5 (fixed `framework-task-brief.template.md` for sub-agent
  delegation briefs) + `brief:` column in Agent Assignments
- `/debug` Step 1.5 (sharpen vague bug reports via Prompt Master)
- `/init-prd` STEP -1 (structure a raw idea into PRD-shaped input)
- `FRAMEWORK-BRIDGE.md`, `framework-task-brief.template.md`

**Merged in from v24.2 (diagnostic-audit integration), same files, non-overlapping sections:**
- `ios-orchestrator` — added `⛔ Stop Conditions` (confirm before merging to `main`,
  before force-deleting a worktree, before letting two agents claim overlapping files)
- `/debug` — added `⛔ Scope & Stop Conditions` (only edit files responsible for the
  bug; >3 files or a public API change needs confirmation)
- `/prompt-audit` command (new, 17th command / 10th base command) — read-only quality gate that runs
  Prompt Master's diagnostic checklist against every command/agent/SKILL.md in the repo
- Stop-condition additions to `ci.md`, `memory.md`, `release.md`, `review.md`, `test.md`
- **Bug fix carried over + completed**: `docs-generator.md` (agent) and its
  `plugins/ios-release/` copy used `git add .` after every generated doc file, which
  would have staged any unrelated uncommitted changes in the workspace. v24.1 had
  not yet picked up this fix. The earlier standalone v24.2 fix only caught the
  first occurrence (in the narrative Step 5 description) — this merge found and
  fixed a **second, missed occurrence** of the same `git add .` inside the
  `AUTONOMOUS LOOP` pseudocode block in the same file. Both are now `git add docs/`.
- **Bug fix carried over**: `release.md` Step 7 (Submit for App Store Review) now
  requires explicit confirmation before this irreversible action — v24.1 did not
  yet have this gate.

**Regressions fixed (introduced by the standalone v24.2 build, never present in v24.1):**
- Restored `.claude/worktrees/README.md` and `.claude/worktrees/SHARED_TASKS.md` —
  an overly broad `rm -rf .claude/worktrees/*` cleanup step before packaging v24.2
  deleted both files. They were intact in v24.1 the whole time; this merge just
  makes sure the final artifact keeps them.
- Fixed a documentation-count drift: v24.1 added the 78th skill (`prompt-master`)
  but never updated the "77 skills" text in `CLAUDE.md`/`README.md`/`INDEX.md`.
  Now consistently 78 skills / 17 commands (10 base) everywhere.
- `.claude/skills/INDEX.md` META section now lists all three ways to use
  `prompt-master` in one place: the SKILL itself, the fixed task-brief template, and
  `/prompt-audit` as the engine-consumer for framework self-audits.

---

## v24.1-OPTIMAL — 2026-07-01

### 🧩 Prompt Master integration (external skill)

Added `nidhinjs/prompt-master` (MIT) as `.claude/skills/meta/prompt-master/`, a new
META skill category. See `FRAMEWORK-BRIDGE.md` in that folder for the 3 hook points:
`ios-orchestrator` delegation briefs, `/debug` vague-report sharpening, `/init-prd`
raw-idea structuring. Deliberately NOT wired into `GO_PROTOCOL`'s per-task
`EXECUTE_TASK` loop to avoid adding prompt-engineering overhead to small, already
well-specified tasks.

Added `framework-task-brief.template.md` — a fixed field-by-field mapping between
Prompt Master's Template M (Opus Task Brief) and framework data sources
(agent-memory, PRD Quality Gates, claimed-files log, CLAUDE.md TECH RULES).
`ios-orchestrator` now writes one `TASK_BRIEF.md` per worktree from this template
instead of a one-line freeform assignment, so parallel sub-agents can no longer
drift from decisions already locked in `agent-memory`.

---

## v24.0-OPTIMAL — 2026-06-23

### 🎯 OPTIMAL SYNTHESIS — Best-of-all-three based on expert multi-version audit

Expert analysis of v21.0-MIGRATED (Step_2) + v22.0-STRUCTURE-FIX + v23.0-LEAN → v24.0-OPTIMAL.
No skill/Swift content changed. Structural synthesis only.

#### Synthesis Decision Matrix

| Feature | Source | Rationale |
|---|---|---|
| CLAUDE.md (192 lines, lean) | v23.0-LEAN | Optimal token economy — 43% smaller than v22 |
| Path-scoped rules (paths:) | v23.0-LEAN | Rules load only when working on matching files |
| @import local config | v23.0-LEAN | Worktree-safe; survives `git worktree add` automatically |
| skills/INDEX.md + commands/README.md | v23.0-LEAN | Human catalog outside AI context window |
| .claude-plugin/plugin.json format | v22.0-STRUCTURE-FIX | Matches official anthropics/claude-plugins-official schema |
| marketplace.json | v22.0-STRUCTURE-FIX | Enables `/plugin install` workflow |
| App-Skeleton/ directory | v21.0-MIGRATED | Ready-to-use Clean Architecture folder structure template |
| STRUCTURE.md | v21.0-MIGRATED | Excellent architectural documentation of why/how |
| docs/meta/multi-agent.md | v21.0-MIGRATED | Parallel agent coordination guide |
| .gitignore (Xcode/SPM complete) | v21.0-MIGRATED | P0 fix — was missing in earlier versions |

#### What v24.0-OPTIMAL Adds vs v23.0-LEAN

- **App-Skeleton/** — Complete Clean Architecture folder template developers can copy directly into their Xcode project root (App/, Domain/, Data/, Features/, UI/, Core/, Resources/, Tests/)
- **STRUCTURE.md** — Detailed architectural rationale document explaining every design decision
- **docs/meta/multi-agent.md** — Parallel agent coordination reference
- **.gitignore** — Complete Xcode + SPM + fastlane + Claude session state ignore rules

#### What v24.0-OPTIMAL Removes vs v23.0-LEAN

Nothing removed — pure addition of missing pieces.

---

## v23.0-LEAN — 2026-06-21

### ⚡ TOKEN-ECONOMY FIX — 3 changes based on real-world Claude Code practitioner experience

No skill/Swift content changed. Addresses "context rot" — the documented pattern where
bloated CLAUDE.md / unconditionally-loaded rule files degrade Claude's effective attention
even when each individual file is reasonable on its own. Sources: code.claude.com/docs/en/memory,
multiple anthropics/claude-code GitHub issues on rule-loading and skill-duplication bugs,
and practitioner reports of cutting setups from 49 plugins down to 3 for the same reason.

1. **CLAUDE.md cut from 335 → ~192 lines (-43%)**. Removed: the full 77-skill manual
   lookup table (skills are natively auto-discovered by Claude Code from each
   `SKILL.md`'s `description` frontmatter — the table was redundant context paid for
   every session) and the full 16-command-variant list (kept only the 4 most-used).
   Full references moved to `.claude/skills/INDEX.md` (human catalog, not loaded into
   context) and `.claude/commands/README.md`.
2. **`paths:` frontmatter added to 9/10 files in `.claude/rules/`**, so each rule only
   enters context when Claude touches a matching file instead of all 10 loading on
   every message regardless of relevance:
   - `swift-forbidden.md`, `swift-patterns.md` → `**/*.swift`
   - `architecture.md`, `security.md` → Domain/Data/Repository/UseCase/Auth/API
   - `feature-algorithm.md` → `**/Features/**`
   - `performance.md`, `ui-patterns.md`, `ux-hig-enforcement.md` → Views/ViewModels
   - `checkpoint-format.md` → `CHECKPOINT.md`, `PROGRESS.md`
   - `quality-gates.md` — left unscoped on purpose (CI/phase-gate checklist, not a
     per-file editing rule, so no file glob correctly represents "when to load")

   **Bug fixed in the same pass**: CLAUDE.md previously listed all 10 rules with
   `@.claude/rules/x.md` import syntax. `@import` always loads the target file at
   session launch regardless of any `paths:` frontmatter inside it — so the original
   draft of this fix would have silently forced all 10 rules into context on every
   message anyway, completely undoing the point of path-scoping. Fixed by removing the
   `@import` lines entirely; `.claude/rules/` is auto-discovered by Claude Code natively
   and doesn't need a CLAUDE.md pointer.
3. **`CLAUDE.local.md` migrated to the `@import` pattern**. Official docs: `CLAUDE.local.md`
   is deprecated in favor of `@~/.claude/<file>.md` imports because imports work correctly
   across multiple `git worktree` checkouts, while a repo-local file must be manually
   re-copied into every new worktree. This framework uses worktrees for parallel agent
   work, making it exactly the scenario the deprecation note targets. New:
   `.claude/templates/local-config.example.md` (the actual template) +
   `CLAUDE.local.md.example` now explains both the new `@import` path and the legacy
   repo-local fallback for teams that prefer it.

---

## v22.0-STRUCTURE-FIX — 2026-06-20

### 🏗️ STRUCTURAL FIX — Align with official Claude Code directory conventions

No skill/Swift content changed. Pure structural fix, verified against current
Claude Code docs (code.claude.com/docs, anthropics/claude-code, anthropics/claude-plugins-official).

1. **Skills relocated**: `skills/` (root, 77 files) → `.claude/skills/`.
   Project-scoped skills are only auto-discovered by Claude Code from
   `.claude/skills/` (or `~/.claude/skills/` for personal scope) — the root-level
   `skills/` folder was invisible to native skill discovery and required manual
   table-lookup workarounds in `CLAUDE.md`. All 77 path references in `CLAUDE.md`,
   `.claude/settings.json` and `.claude/commands/*.md` updated accordingly.
2. **Plugin manifests fixed**: `plugins/<name>/manifest.json` → `plugins/<name>/.claude-plugin/plugin.json`,
   matching the schema used by `anthropics/claude-plugins-official`. The old path/filename
   was not recognized by Claude Code's plugin loader, so the 3 plugins
   (`ios-core`, `ios-quality`, `ios-release`) could not actually be installed.
3. **Marketplace added**: new root `.claude-plugin/marketplace.json` registers all 3
   plugins so they can be installed via `/plugin marketplace add` + `/plugin install`.
4. **Memory consolidated**: root `agent-memory/` and `.claude/agent-memory/` had
   diverged (different content for `known-issues.md` and `project-decisions.md`).
   Merged into a single canonical `.claude/agent-memory/`. Same fix applied to
   `worktrees/` → `.claude/worktrees/`.

---

## v21.0-ULTIMATE — 2026-06-05

### 🔧 CRITICAL BUG FIXES — 4 Production-Breaking Issues Resolved

Expert audit of v20.0-ULTIMATE identified 4 critical configuration gaps that would prevent the framework from working correctly in production.

#### Bug Fix Matrix

| ID | Severity | Issue | Fix |
|---|---|---|---|
| BF-01 | 🔴 CRITICAL | `settings.json` version stuck at `v16.0-PRODUCTION` while CLAUDE.md was at v20.0-ULTIMATE — version mismatch causes confusion and incorrect behavior detection | Synced to `v21.0-ULTIMATE` throughout |
| BF-02 | 🔴 CRITICAL | `ux-hig-enforcement.md` (10th rule, added in v19) was **NOT in `rules.auto_load`** in settings.json — the UX/HIG gates existed as a file but were never automatically loaded by Claude Code | Added to `auto_load` array |
| BF-03 | 🟡 HIGH | 8 skills registered in CLAUDE.md skills table but **missing from `settings.json` registered list**: `visionos-spatial`, `ios-notifications` (advanced), `ios-onboarding` (advanced), `ios-monetization-ux` (advanced), `ios-debugger-agent`, `swiftui-accessibility-auditor`, `uikit-accessibility-auditor`, `appkit-accessibility-auditor` | All 77 skills now registered |
| BF-04 | 🟡 HIGH | `file-changed.sh` hook existed as a file but was **never wired into PostToolUse** in settings.json — hook was dead | Added to PostToolUse alongside post-edit.sh |

#### Additional Improvements

- `git worktree *` permission added (required by `new-worktree.sh` for parallel agent work)
- `bash scripts/new-worktree.sh *` permission added
- `bash scripts/check-prerequisites.sh` permission added
- `Notification` hook section added to settings.json hooks map (was defined but missing)
- Total permissions: 54 allow (was 53)

#### What Was NOT Changed
All skill content (77 SKILL.md files), all 10 rules, all 7 agents, all 13 hook scripts, all 16 commands, and all Python/bash scripts remain identical to v20.0-ULTIMATE. Only configuration files were modified.

#### v21.0 Final Metrics

| Metric | v20.0-ULTIMATE | v21.0-ULTIMATE |
|---|---|---|
| CLAUDE.md version | v20.0-ULTIMATE ✅ | v21.0-ULTIMATE ✅ |
| settings.json version | v16.0-PRODUCTION ❌ | v21.0-ULTIMATE ✅ |
| ux-hig auto_load | ❌ MISSING | ✅ Fixed |
| Skills registered | 69/77 (89%) ❌ | 77/77 (100%) ✅ |
| file-changed hook wired | ❌ Dead | ✅ Active |
| Permissions allow | 53 | 54 |

## v20.0-ULTIMATE — 2026-05-21

### 🚀 DESIGN SYSTEM GENERATOR + DUAL-TEAM SYNTHESIS ROUND 3

Expert analysis of Team1 (v19.0-EXPERT) vs Team2 (v19.0-FINAL) + addition of Step 1.5 Design System Generator.

#### Synthesis Decision Matrix

| Source | Contribution | Rationale |
|---|---|---|
| Team1 v19.0-EXPERT | **BASE (100%)** | Superior: has `ux-hig-enforcement.md` (10th rule), 14 quality gates (+5 UX gates), enhanced feature-algorithm with 10 PRE-STEP skills, 17 POST-FEATURE checks |
| Team2 v19.0-FINAL | `ANALYSIS-EXPERT-REPORT.md` (v18 round, now renamed v18.md) | Historical context from previous round analysis |
| v20.0-ULTIMATE NEW | `Step_1.5_Design_System_Generator/` | New bridge between PRD → Code: 9-layer Design System Generator covering Design Tokens, Motion Language, UX Psychology Map, Component Specs, Copy Library, Native iOS Behaviors, Accessibility Choreography, Edge-Case UX, Delight Map |

#### Key Technical Differences: Team1 (v19-EXPERT) vs Team2 (v19-FINAL)

| Metric | Team1 v19-EXPERT | Team2 v19-FINAL | v20-ULTIMATE |
|---|---|---|---|
| Rules | **10** ✅ (ux-hig-enforcement) | 9 ❌ | **10 + Step 1.5** ✅ |
| Quality gates | **14** ✅ | 9 ❌ | **14** ✅ |
| feature-algorithm PRE-STEP | **10 skills** ✅ | 5 ❌ | **10** ✅ |
| POST-FEATURE checks | **17** ✅ | 7 ❌ | **17** ✅ |
| HUONG-DAN guides | v15 + v17 ✅ | v15 + v17 ✅ | v15 + v17 ✅ |
| Design System Generator | ❌ | ❌ | **✅ NEW** |
| Version consistency | ✅ Expert | ✅ FINAL | **✅ ULTIMATE** |

#### What v20.0 Adds vs v19.0-EXPERT

The v19.0-EXPERT framework enforces UX quality at BUILD TIME (feature-algorithm gates). 
v20.0-ULTIMATE adds pre-build UX specification at DESIGN TIME via Step 1.5:

- **Step 1.5 Design System Generator** — 496-line prompt covering 9 UX layers
- Creates `DESIGN_SYSTEM.md` before code is written (not just enforcing after)
- Covers: Design Tokens, Motion Language, UX Psychology Map, Component Specs,
  Copy Library, Native iOS Behaviors, Accessibility Choreography, Edge-Case UX, Delight Map
- Bridge: PRD Sections 0A/0B/0C/15/16/17 → concrete Swift implementation spec
- Closes the final gap: "UX designed in PRD" → "UX specified in DESIGN_SYSTEM.md" → "UX enforced in code"

#### The Complete 3-Step Pipeline (v20.0)

```
Step 1:   MASTER-PROMPT-PRD-iOS-v4.5.md    → PRD document (1402 lines)
                    ↓
Step 1.5: MASTER-PROMPT-DESIGN-SYSTEM-v1.0.md → DESIGN_SYSTEM.md (9 layers)
                    ↓
Step 2:   CLAUDE.md auto-driver             → App code (with UX enforcement gates)
```

---

## v19.0-EXPERT — 2026-05-20

### 🎯 UX PSYCHOLOGY + APPLE HIG ENFORCEMENT — Closing the "Functional vs Delightful" Gap

Expert dual-team analysis of Team1 (v18.0-SYNTHESIZED) vs Team2 (v18.0-ULTIMATE) identified that both versions produce **functionally correct but UX-shallow** output. The framework builds features that compile and run, but lack the Emotion Design + Zero-Ambiguity + Apple HIG + iOS UX Patterns layer needed for App Store quality.

**Root cause**: UX psychology (PRD Sections 15, 16, 17) is designed in the PRD but has NO enforcement gates in the build framework. Emotion design is scheduled for Phase 6 instead of Phase 3 where it belongs.

#### Synthesis Decision Matrix

| Source | Contribution | Rationale |
|---|---|---|
| Team2 v18.0-ULTIMATE | **BASE (99%)** | Consistent version labeling throughout all files ("v18.0-ULTIMATE") |
| Team1 v18.0-SYNTHESIZED | `HUONG-DAN-v15.md` | Step-by-step quick-entry guide with team scenario table — unique content |
| v19.0-EXPERT NEW | `ux-hig-enforcement.md` (10th rule) | 6 new gates: UX Psychology, Interaction Choreography, HIG Compliance, Motion Language, Zero-Ambiguity Copy, Edge-Case UX |
| v19.0-EXPERT NEW | `feature-algorithm.md` enhanced PRE-STEP | 5 additional mandatory skill reads before feature code; 10 new POST-FEATURE checks |
| v19.0-EXPERT NEW | `quality-gates.md` Gates 10–14 | Hardcoded UI values ban, tap target gate, UX copy patterns gate, choreography gate |

#### The 5 UX Gaps Now Closed

| Gap | Before v19 | After v19 |
|---|---|---|
| Emotion Design timing | Phase 6 polish only | **Phase 3 feature build** — emotion-design mandatory PRE-STEP |
| UX Psychology enforcement | PRD only (no code gate) | **GATE UX-1**: JTBD + cognitive load verified per feature |
| Apple HIG compliance | @ui-reviewer optional | **GATE UX-3**: explicit HIG rules (navigation, controls, tap targets, typography) |
| Zero-Ambiguity copy | writing-for-interfaces skill exists but not triggered | **GATE UX-5**: verb-first, actionable, celebratory copy patterns enforced |
| Edge-case UX | 12 cases in PRD, not in build gate | **GATE UX-6**: explicit verification of EMPTY_FIRST_RUN, OFFLINE_READ, UNSAVED_CHANGES, etc. |

#### v19.0-EXPERT Final Metrics

| Metric | Team1 v18 | Team2 v18 | **v19.0-EXPERT** |
|---|---|---|---|
| Rules | 9 | 9 | **10** ✅ (+ ux-hig-enforcement) |
| Quality gates | 9 | 9 | **14** ✅ (+5 UX/HIG gates) |
| feature-algorithm PRE-STEP skills | 5 | 5 | **10** ✅ (+ swiftui-design-principles, writing-for-interfaces, Sections 15/16, ux-hig-enforcement) |
| POST-FEATURE checks | 7 | 7 | **17** ✅ (+ 10 UX/HIG checks) |
| HUONG-DAN versions | v15 + v17 | v17 only | **v15 + v17** ✅ |
| Version consistency | ⚠️ footer says v17 | ✅ consistent v18 | **✅ consistent v19** |
| __MACOSX noise | ❌ | ❌ | **❌** (clean) |
| Skills | 77 | 77 | **77** (unchanged) |
| Permissions | 53+4 | 53+4 | **53+4** (unchanged) |

---

## v18.0-ULTIMATE — 2026-05-19

### 🏆 DEFINITIVE SYNTHESIS — Two-Team Expert Merge + UX Psychology Uplift

Expert analysis of Team1 (v17.0-FINAL) vs Team2 (v17.0-FINAL) identified key differentials and gaps.

#### Synthesis Decision Matrix

| Source | Contribution | Rationale |
|---|---|---|
| Team1 (v17.0-FINAL) | **BASE (95%)** | Superior MASTER-PROMPT (1402 vs 785 lines), HUONG-DAN v17 (latest), Phase 0 JTBD + Emotional Journey Map, 12 mandatory edge cases (4 new v4.5) |
| Team2 (v17.0-FINAL) | `quality-gates.md` in `.claude/rules/` | Explicit CI quality gate rules referenced in CLAUDE.md — missing in Team1 |

#### Key Delta: MASTER-PROMPT (v4.5 — Team1 has 617 extra lines)
- **Phase 0 — Product Strategy Mapping**: Jobs-to-be-Done Canvas, Emotional Journey Map (absent in Team2)
- **12 mandatory edge cases** vs fewer: includes [UNSAVED_CHANGES], [INTERRUPTED_FLOW], [DEEP_LINK], [RTL_LAYOUT]
- **Analytics/A-B Testing spec**: Conversion funnel definitions, experiment hypotheses, error telemetry
- **Priority ordering in PRD generation**: 4-tier priority (CRITICAL → CORE → SUPPORTING → PLANNING)
- **More explicit writing standards**: STANDARD 1–4 with full templates

#### v18.0-ULTIMATE Final Metrics

| Metric | Team1 v17 | Team2 v17 | **v18.0-ULTIMATE** |
|---|---|---|---|
| P0 bugs | 0 ✅ | 0 ✅ | **0 ✅** |
| MASTER-PROMPT lines | 1402 ✅ | 785 | **1402 ✅** |
| quality-gates.md in rules/ | ❌ | ✅ | **✅** |
| HUONG-DAN version | v17 ✅ | v15 | **v17 ✅** |
| Skills | 77 | 77 | **77** |
| Hooks | 14 | 14 | **14** |
| Coverage threshold | 80% unified | 80% unified | **80% unified** |
| Phase 0 JTBD+Journey Map | ✅ | ❌ | **✅** |
| 12 edge cases (v4.5) | ✅ | ❌ | **✅** |

---

## v16.0-PRODUCTION — 2026-05-08

### 🔧 PRODUCTION HARDENING — Expert Audit Bug Fixes

Full expert audit of v15.0-ULTIMATE identified 9 issues (5 P0 critical, 2 P1 important, 2 P2 improvements).
All issues resolved. Zero known bugs. Production-ready.

#### P0 — Critical Fixes

| Fix | File | Issue |
|---|---|---|
| `session-start.sh` version banner | `.claude/hooks/session-start.sh` | Banner said "v12.0"; "Memory files" line printed 3 times |
| `MEMORY_DIR` path in 5 hooks | All memory-writing hooks | Path `"agent-memory"` → `".claude/agent-memory"` (canonical) |
| `user-prompt-submit.sh` no-op | `.claude/hooks/user-prompt-submit.sh` | `export REMINDER=` invisible to Claude → fixed to `echo` |
| Coverage threshold conflict | `quality-gates.md` + `test-coverage.sh` | 80% vs 70% discrepancy → unified to 80% everywhere |
| `SubagentStop` matcher | `.claude/settings.json` | `matcher: ""` → `matcher: "*"` — hook was silently skipped |

#### P1 — Important Fixes

| Fix | Details |
|---|---|
| Version strings unified | 15+ files had "v4", "v4.4", "v12.0", "v14.1-FINAL" → all → v16.0-PRODUCTION |
| `.claude/agent-memory/` init | `known-issues.md`, `project-decisions.md`, `team-preferences.md` were missing |

#### P2 — Improvements

| Improvement | Details |
|---|---|
| Removed HUONG-DAN v12 | Redundant; v13 and v14 remain |
| README.md rewritten | Removed stale v12.0 content blocks; complete v16 documentation |

#### v16.0-PRODUCTION Final Metrics

| Metric | v15.0-ULTIMATE | **v16.0-PRODUCTION** |
|---|---|---|
| P0 bugs | 5 | **0** ✅ |
| P1 bugs | 2 | **0** ✅ |
| Skills | 77 | **77** |
| Hooks | 14 | **14** |
| Coverage threshold | 70% (conflict) | **80% (unified)** |
| MEMORY_DIR paths | Mixed | **100% canonical** |
| Version strings | Mixed | **100% consistent** |

---

## v15.1-PRODUCTION — 2026-05-07

### 🏭 PRODUCTION HARDENING — Zero-Bug Release

Expert evaluation of v15.0-ULTIMATE identified 9 critical issues. All fixed.

#### P0 — Critical Fixes

| Fix | File | Issue |
|---|---|---|
| CLAUDE.md Skills Table deduplicated | `CLAUDE.md` | 219 duplicate rows removed (335 → 116 unique) |
| 4 new advanced/ skills registered | `CLAUDE.md` | widgetkit-development, ios-notifications, ios-onboarding, ios-monetization-ux now in table |
| Footer version corrected | `CLAUDE.md` | Was `v14.0-ULTIMATE` + `50 permissions` → `v15.1-PRODUCTION` + `53 permissions` |
| ASCII box realigned | `CLAUDE.md` | Box width matched to "v15.1-PRODUCTION" title length |

#### P1 — Important Fixes

| Fix | File | Issue |
|---|---|---|
| Phase 1 & 2 completion criteria added | `CLAUDE.md` | Only Phases 3–11 had criteria; now all 11 phases covered |
| README.md duplicate intro removed | `README.md` | Intro block appeared at line 3 and line 39 |
| HUONG-DAN v14 header corrected | `HUONG-DAN-SU-DUNG-IOS-FRAMEWORK-v14.md` | Was "v12.0", now "v15.0" throughout |
| GitHub CI made configurable | `.github/workflows/ios-ci.yml` | Hardcoded Xcode 16.2 → vars.XCODE_VERSION; added SPM cache + artifact upload |
| CLAUDE.local.md expanded | `CLAUDE.local.md.example` | Added ENABLE_VISIONOS, ENABLE_LIVE_ACTIVITIES, ENABLE_STOREKIT, ENABLE_REVENUECAT, ENABLE_SIRI, ENABLE_SPOTLIGHT |

#### P2 — Minor Fixes

| Fix | File | Issue |
|---|---|---|
| PROMPTS_GENERATE_DOCS version updated | `PROMPTS_GENERATE_DOCS_v4_ULTIMATE.md` | Was `v4.4-ULTIMATE` → `v15.1-PRODUCTION` |

#### v15.1-PRODUCTION Final Metrics

| Metric | v15.0-ULTIMATE | **v15.1-PRODUCTION** |
|---|---|---|
| Skills (SKILL.md files) | 77 | **77** |
| Skills table rows | 335 (219 dupes) | **77 (zero dupes)** |
| Advanced skills registered | 5 | **9** |
| Hooks | 14 | **14** |
| Phase gates | 9/11 | **11/11** |
| CLAUDE.md version footer | v14.0 ❌ | **v15.1 ✅** |
| GitHub CI configurability | Hardcoded | **Fully configurable via vars** |
| CLAUDE.local.md feature flags | 7 | **13** |

---

## v15.0-ULTIMATE — 2026-05-07

### ⭐ THREE-TEAM EXPERT SYNTHESIS + NEW SKILLS — Definitive v15 Production Version

Synthesized by expert analysis of Team 1 (v14.1-FINAL), Team 2 (v14-PERFECT), Team 3 (v14-ULTIMATE).

#### What's New vs v14.1-FINAL

| Addition | Source | Description |
|---|---|---|
| **4 new advanced skills** | Team 3 | `ios-monetization-ux`, `ios-notifications`, `ios-onboarding`, `widgetkit-development` in `skills/advanced/` |
| **GitHub Actions CI** | Team 3 | `.github/workflows/ios-ci.yml` — full CI: lint → test → build → security on push/PR |
| **worktrees/.gitkeep** | Team 3 | Git worktree directory for parallel agent development |
| **HUONG-DAN v14** | Team 3 | 850-line Vietnamese guide (comprehensive step-by-step) |
| **SubagentStop hook** | Team 1 | 14th hook — subagent completion tracking (team3 had only 13) |
| **Phase 5/8/10 gates** | Team 1 | All 11 build phases have explicit completion criteria |
| **Master Prompt v4.4** | Team 1 | Updated template references + full Gate 1-9 quality checks |

#### v15.0-ULTIMATE Final Metrics

| Metric | Team 1 (v14.1) | Team 2 (v14) | Team 3 (v14-ULT) | **v15.0-ULTIMATE** |
|---|---|---|---|---|
| Skills | 73 | 73 | 73 | **77** |
| Hooks | **14** | 13 | 13 | **14** |
| Agents | 7 | 7 | 7 | **7** |
| Permissions | 53 | 53 | 53 | **53** |
| Commands | 9 | 9 | 9 | **9** |
| GitHub CI | ❌ | ❌ | ✅ | **✅** |
| SwiftLint config | ✅ | ✅ | ✅ | **✅** |
| Phase gates (all) | ✅ 11/11 | partial | partial | **✅ 11/11** |
| Master Prompt | v4.4 ✅ | v4.4 ✅ | v4.3 ❌ | **v4.4 ✅** |
| __MACOSX noise | ❌ clean | ❌ clean | ✅ bad | **❌ clean** |
| HUONG-DAN v14 | ❌ | ❌ | ✅ | **✅** |

---

# iOS Claude Code Framework — Changelog


## v14.1-FINAL — 2026-05-05

### Sprint: P0/P1/P2 Bug Fixes — Production Hardening

**Tóm tắt:** v14.1 giải quyết toàn bộ 6 vấn đề được xác định trong đánh giá chuyên gia.
Không có thay đổi nào về skills hoặc architecture — chỉ là sửa lỗi và đồng bộ version.

#### P0 — Critical fixes (must fix before use)

| Fix | File | Chi tiết |
|---|---|---|
| MASTER-PROMPT v4.3 → v4.4 | `MASTER-PROMPT-PRD-iOS-v4.4.md` | Header, template reference, all internal mentions |
| 25 dark skills → skills table | `CLAUDE.md` | 73/73 skills (100%) now registered in SKILLS TABLE |
| HUONG-DAN v13 rewritten | `HUONG-DAN-SU-DUNG-IOS-FRAMEWORK-v13.md` | 429 lines — fully documents v13/v14 changes |

#### P1 — Should fix

| Fix | File | Chi tiết |
|---|---|---|
| SubagentStop error handling | `.claude/settings.json` | Added `2>/dev/null \|\| true` — consistent with all other hooks |
| Canonical agent-memory paths | `CLAUDE.md` | Clear docs: `.claude/agent-memory/` vs root `agent-memory/` |
| Version labels sync | rules/, .mcp.json, .claudeignore, .swiftlint.yml, .github/ | All updated to v14.1-FINAL |

#### P2 — Improvements

| Fix | File | Chi tiết |
|---|---|---|
| Phase 5/8/10 criteria added | `CLAUDE.md` | All 9 build phases now have explicit completion gates |
| PreCompact acknowledged | `CLAUDE.md` | Documented in Autonomous Operation Principles |

#### v14.1-FINAL Metrics (unchanged from v14.0)
| Metric | Value |
|---|---|
| Skills | **73** (100% coverage in CLAUDE.md) |
| Hooks | **13** (all events error-safe) |
| Agents | **7** |
| Permissions | **53 allow + 4 deny** |
| Phase gates | **9 phases** (all complete) |

## v14.0-ULTIMATE — 2026-05-05

### Sprint: Best-of-All Teams Synthesis (Team1 + Team2 + Team3 → v14)

#### Improvements over v13.0-ULTIMATE
| Improvement | Source | Details |
|---|---|---|
| **SubagentStop hook** | Team1 | Proper cleanup when subagent finishes — saves state to agent-memory |
| **14 hooks (was 13)** | All teams | Most complete hook coverage across all versions |
| **Clean __MACOSX removal** | Team2/3 | No macOS Finder metadata polluting the archive |
| **v14.0 version labels** | Synthesis | Consistent v14.0 across CLAUDE.md, settings.json, README.md |
| **subagent-stop.sh** | Team1 | Subagent completion tracking for parallel development workflows |
| **settings.json v14** | Synthesis | 53 permissions + 4 deny + 10 hook events (all lifecycle events covered) |

#### v14.0-ULTIMATE Final Metrics
| Metric | v13.0-ULTIMATE | v14.0-ULTIMATE |
|---|---|---|
| Skills | 73 | **73** (unchanged) |
| Hooks | 13 | **14** (+ SubagentStop) |
| Hook event types | 9 | **10** (full lifecycle) |
| Agent types | 7 | **7** (unchanged) |
| Permissions | 53 | **53** (unchanged) |
| __MACOSX noise | Present (Team3) | **✅ Removed** |
| Version consistency | Partial | **✅ Fully consistent** |



## v13.0-ULTIMATE — 2026-05-03

### Sprint: Platform Expansion (5 New Skills) + Automation Hooks
Based on best-of-all merge from Team1 (v13) + Team2 (v12) + Team3 (v12-ULTRA).

#### New Skills Added
| Skill | Category | Coverage |
|---|---|---|
| `ui/widgetkit-live-activities` | UI | Home Screen widgets, Lock Screen, Dynamic Island, ActivityKit, StandBy mode |
| `ui/ios-onboarding` | UI | First-run flows, permission pre-screens, empty states, TipKit progressive disclosure |
| `ui/ios-monetization-ux` | UI | StoreKit 2, paywall UX, subscription psychology, conversion optimization |
| `advanced/visionos-spatial` | Advanced | visionOS/Vision Pro, RealityKit, ImmersiveSpace, hand tracking, glass UI |
| `quality/ios-notifications` | Quality | APNs, rich notifications, notification service extension, actions, grouping |

#### New Hooks Added (from Team 1 v13)
| Hook | Type | Purpose |
|---|---|---|
| `notification.sh` | Informational | macOS system notifications on phase complete / error / manual gate |
| `permission-request.sh` | Blocking | Guards unauthorized filesystem writes outside project root |
| `stop.sh` | Informational | Saves CHECKPOINT state when Claude stops unexpectedly |
| `user-prompt-submit.sh` | Pre-submit | Auto-reminds Claude to read SKILL.md before writing Swift files |

#### Infrastructure
| Addition | Source | Details |
|---|---|---|
| `agent-teams/` config | Team 1 | Multi-agent parallel build presets: full-build-team (4 agents) + quality-team (3 agents) |
| `PREREQUISITES.md` | Team 1 | idb + required tools setup guide for ios-simulator |
| **73 skills registered** | Team1+Team3 | +5 vs v12: widgetkit, onboarding, monetization, visionos, notifications |
| **13 lifecycle hooks** | Team1+Team3 | Most complete hook coverage of any version |

#### v13.0-ULTIMATE Final Metrics
| Metric | v12.0-ULTRA | v13.0-ULTIMATE |
|---|---|---|
| Skills | 68 | **73** |
| Hooks | 9 | **13** |
| Agent types | 7 | **9** (+ parallel team presets) |
| Platform coverage | iOS/macOS/Widget | **+ Vision Pro + Notifications** |
| Automation hooks | 9 | **13** (4 new: notification, permission, stop, prompt-guard) |

## v12.0-ULTRA — 2026-05-01

### What's New in v12.0-ULTRA (Image anatomy fully implemented)

Based on "The Complete Anatomy of a Claude Code Project 2026" by Brij Kishore Pandey,
v12.0 adds every component shown in the image that was missing from v11:

| Component | Status | Details |
|---|---|---|
| **.claudeignore** | ✅ Added | Context boundaries — 50+ exclusion patterns for build artifacts, secrets, large binaries |
| **.mcp.json** | ✅ Added | 9 MCP integrations: GitHub, JIRA, Slack, Figma, Firebase, Sentry, App Store Connect, Postgres, Filesystem |
| **agent-memory/** | ✅ Added | 5 persistent knowledge files: project-decisions, architecture-snapshot, known-issues, team-preferences, api-contracts |
| **worktrees/** | ✅ Added | Git-level isolation for parallel agents with README + coordination guide |
| **plugins/** | ✅ Added | install.sh + update.sh for team distribution |
| **Hooks: SessionStart** | ✅ Added | Loads memory, prints project state at session start |
| **Hooks: SessionEnd** | ✅ Added | Saves session summary to agent-memory/session-logs/ |
| **Hooks: PreToolUse** | ✅ Added | Guards against destructive DB ops + accidental main branch pushes |
| **Hooks: FileChanged** | ✅ Added | Tracks new ViewModels in architecture-snapshot |
| **Hooks: SubagentStart** | ✅ Added | Prints context when specialist agent starts |
| **@ios-orchestrator agent** | ✅ Added | Multi-agent coordination, parallelism planning, worktree management |
| **@memory-manager agent** | ✅ Added | Maintains agent-memory files across sessions |
| **/memory command** | ✅ Added | View/update persistent knowledge |
| **new-worktree.sh script** | ✅ Added | Create properly configured worktrees |

### v12.0 Final Totals
| Metric | v11 | v12 |
|---|---|---|
| Hooks (lifecycle events) | 2 | **7** |
| Agents | 5 | **7** |
| Commands | 8 | **9** |
| Scripts | 8 | **9** |
| MCP integrations | 0 | **9** |
| .claudeignore | ❌ | **✅** |
| agent-memory | ❌ | **✅ (5 files)** |
| worktrees | ❌ | **✅** |
| plugins | ❌ | **✅** |

---

## v11.0-ULTIMATE — 2026-05-01

### What's New in v11.0-ULTIMATE (Best-of-All Teams Merge)
| Improvement | Source | Details |
|---|---|---|
| **53 permissions** | Team1+Team2 | Added zip/unzip/python3 over v10 base |
| **Logical permission ordering** | Team2 | Read/Write/Edit/MultiEdit listed first |
| **Deny rules** | Team1+Team2 | rm -rf/, sudo, curl|bash, wget|sh explicitly blocked |
| **Vietnamese guide (HUONG-DAN)** | Team2 | 11-step guide in Vietnamese for all teams |
| **CHANGELOG.md** | Team2 | Complete version history |
| **68 skills registered** | All teams | All 4 accessibility auditors + ios-debugger-agent |
| **Full reference files** | Team2+Team3 | All skill references, examples, resources included |
| **v11.0 labels** | v11.0 merge | All CLAUDE.md, README, HUONG-DAN updated consistently |
| **PRD template** | All teams | PRD-Template-iOS-v4.4-EN.docx preserved |

### Inherited from v10.0 (Team2 base — unchanged)
- Correct `PostToolUse` / `PreBashCommand` API event names
- ViewState `|| state == .error(...)` pull-to-refresh fix
- `pre-commit.sh` blocks with `exit 1`
- `generate-docs` v5.0 (LITE/STANDARD/ENTERPRISE tiers, 60KB)
- ERROR state recovery in `ensure-session.sh`
- Swift 6.2 strict concurrency policy
- 9 quality gates enforced
- Phase completion criteria before advancing
- `architecture.md` rule (layered arch + feature checklist)
- EXECUTE_TASK: skill-read step enforced
- Complete BUILD_WORKFLOW.md (11 phases)
- 8 slash commands: /init-prd /go /docs /review /test /debug /release /ci
- 5 specialist agents: @security-reviewer @accessibility-auditor @perf-auditor @ui-reviewer @docs-generator
- 9 rule files imported

---

## v10.0 — 2026-04-29

### What's New in v10.0 (from v9.0)
| Improvement | Details |
|---|---|
| **Logical permission ordering** | Read/Write/Edit first, then scripts → build → git → files → text → system |
| **50 permissions** | pbcopy + tee added over v9 Team1 base |
| **Merged CLAUDE.local.md.example** | TEAM_ID, SWIFT_VERSION, ENABLE_WATCHOS/TVOS/MACOS, both unit + integration coverage targets, LOCAL_COVERAGE_TARGET |
| **CHANGELOG.md** | This file — tracks version history |
| **ANALYSIS.md** | Framework decision log explaining Team1 vs Team2 choices |
| **Version labels** | All files updated to v10.0 |

### Inherited from v9.0-PRODUCTION (Team2 base)
- 62→68 skills across 6 categories
- Correct `PostToolUse` / `PreBashCommand` API event names
- ViewState `|| state == .error(...)` pull-to-refresh fix
- `pre-commit.sh` blocks with `exit 1`
- `generate-docs` v5.0 (LITE/STANDARD/ENTERPRISE tiers)
- ERROR state recovery in `ensure-session.sh`
- Swift 6.2 strict concurrency policy
- 9 quality gates (compile, lint, coverage, force-unwrap, security, a11y, placeholders, arch, swift6)
- Phase completion criteria enforced before advancing
- `pbcopy` + `tee *` permissions

### Inherited from v9.0 Team1 additions
- `architecture.md` rule (layered arch + feature checklist)
- EXECUTE_TASK: skill-read step — Claude must read SKILL.md before writing any file
- `str_replace` in PostToolUse hook matcher
- Comprehensive `.gitignore` (secrets, IDE artifacts, .claude_session)
- `git stash *`, `git branch *`, `git log --oneline *` permissions
- Comprehensive `CLAUDE.local.md.example`

---

## v9.0 — 2026-04-27

True merge: Team1 (skill-enforcement + permissions) + Team2 (correct foundations + quality-gates).

- 48→50 Bash permissions
- 68 skills registered
- 9 rule files
- Swift 6.2 default concurrency policy

---

## v8.0-ULTIMATE-FINAL — (pre-v9)

- generate-docs v5.0 with LITE/STANDARD/ENTERPRISE tiers
- `/ci` command (SwiftLint → tests → release build → security scan)
- `/review --security` (OWASP Mobile Top 10)
- ERROR state in ensure-session.sh
- quality-gates.md (9 automated gates)

---

*iOS Claude Code Framework · https://github.com/yourorg/ios-framework*

---

## Appendix — v26.2 seam remediation: rationale moved out of CLAUDE.md (2026-08-08)

> **v26.3 note.** This block was headed `## v26.2 — …` and sits below v22.0, so
> `grep '^## v' CHANGELOG.md` listed the newest release as the oldest entry. It
> is not a release entry at all — it is an appendix of prose extracted from
> `CLAUDE.md`. Retitled rather than relocated, so the release list is
> chronological again and none of the content moves.

Everything below was moved out of `CLAUDE.md` when it was trimmed from 19,666 to
12,709 bytes (P3-19). It is history, not instruction, which is why it lives here
now — a file read on every turn should carry what Claude must DO, and a changelog
should carry why it does it.

### Rationale removed from CLAUDE.md's OPERATIONAL SCRIPTS table

- **`gate-selfaudit.sh`** — v25.2 added §8 (skills with no frontmatter: 2 of 83
  were undiscoverable), §9 (agents using the ignored `allowed-tools:` field) and
  §10 (preset names referenced in prose that do not exist — which is what caught
  CLAUDE.md itself naming two presets renamed in v25.1). It audits gates for the
  shapes that produce silent passes: scanning a path nothing creates, `exit 0` on
  could-not-evaluate, pipelines that mask an exit code, roles with no agent file.
  This framework shipped five uncatchable gates across four releases.
- **`sync-plugins.sh`** — 3 of 36 mirrored skills had already diverged by v24.14.
  As of v26.2 the mirror is generated and `.gitignore`d; see P3-15 below.
- **`gen-motion-tokens.sh`** — PRD rule H-01 makes `AppMotion.swift` the single
  source of truth. Up to v26.0 it was hand-written in three places and 4 of the 5
  spring tokens contradicted the PRD (v26.1 F-05).
- **`prd-contract-check.sh`** — 7 of 9 hardcoded "PRD Section N" integers in this
  framework are wrong for the shipped template, which is why resolution is by
  heading text.
- **`config-staleness-check.sh`** — every version bump from v14 through v24.13 was
  triggered by a person noticing drift, never by a scheduled check. Run quarterly;
  `session-start.sh` reminds at 90+ days. Reports only — nothing here fails a
  build, all judgment calls stay with a human.

### Rationale removed from the MULTI-AGENT table

- **`@ios-orchestrator`** — v25.2 gave it the `Agent` tool; its `tools:` list had
  omitted it, so the delegation agent could not delegate.
- **`@ui-reviewer`** — read-only by construction (no Write/Edit) so it cannot fix
  what it judges. Dispatched at Phase 6.8 for FW-18 since v25.2.

### Version-provenance tags removed from prose

Phase 2.5 design-direction gate (v25.1) · Phase 6.8 aesthetic verdict (v25.2) ·
`/rollback` (v25.1) · agent-memory canonical paths (v22.0) · the skills lookup
table removal (v23.0, ~135 lines of root context per session) · the OPERATIONAL
SCRIPTS section's own origin note (v24.8) · GATE NAMESPACES (v25.1) ·
Configuration Review (v24.14).

### What v26.2 changed in CLAUDE.md itself

- Counts corrected: 23 gates (was 26), 59 resident + 25 opt-in skills (was 84),
  35 scripts.
- Phase 6 completion now names `ui-visual-capture.sh --verify <Screen>` — capture
  alone exits 0 unread (P1-4).
- Phase 3.5 completion now names `design-vocabulary-check.sh` (P2-10).
- Phase 6 completion now names WCAG contrast from PRD §0.3 (P1-9).
- The AUTO-EXECUTE and GO_PROTOCOL blocks are byte-for-byte unchanged, spliced in
  from extracts of the v26.1 file rather than retyped, and verified as exact
  substrings of the result.
