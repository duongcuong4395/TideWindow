# HarnessApp — the gate fixture

**Status:** built and executed on a real macOS host, 2026-08-10.
Xcode 26.3 · Swift 6.2.4 (language mode 6.0, strict concurrency `complete`) ·
iOS 26.2 simulator · Intel x86_64.

---

## Why this exists

Until now the framework shipped no buildable app: four `.swift` files, no
`.xcodeproj`, no target. That is the actual reason FW-16 / FW-18 / FW-19 have
been INCONCLUSIVE for three releases. `docs/VALIDATION.md` names *"run
`ui-visual-capture.sh` once on a macOS host with a simulator"* as **the single
highest-value action available**, and there has never been anything to run it
against.

Every gate acceptance test in the v27 proposals assumes a fixture app that did
not exist. This is that app.

It is not a sample or a starter template. Its only job is to be a **provable
failure surface**: one planted defect per screen, aimed at one gate, plus a
clean control that must pass everything. `IF IT CANNOT FAIL, IT IS NOT A
MECHANISM`, applied to the gates that have never demonstrated either outcome.

---

## Layout

```
.claude/gates/fixtures/HarnessApp/
  project.yml                      XcodeGen manifest (the .xcodeproj is generated)
  HarnessApp/
    App/       HarnessAppApp.swift · AppRoute.swift · Info.plist
    Screens/   CleanScreen · UnlabelledIconScreen · LowContrastScreen
               SmallTargetScreen · FixedFontScreen
    Support/   HarnessPalette.swift
  HarnessAppUITests/
    AccessibilityAuditTests.swift  7 tests, all green
```

Deployment target is **iOS 17.0**, not the framework's usual 26.0:
`performAccessibilityAudit` is available from 17.0, and a fixture whose job is
exercising gates should run on every runtime a host happens to have.

---

## Running it

```bash
cd .claude/gates/fixtures/HarnessApp
xcodegen generate
xcodebuild test -scheme HarnessApp \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro' \
  -derivedDataPath .build CODE_SIGNING_ALLOWED=NO
```

FW-16 capture, from the **framework root** (`APP_PATH` skips the rebuild):

```bash
export APP_PATH="$PWD/.claude/gates/fixtures/HarnessApp/.build/Build/Products/Debug-iphonesimulator/HarnessApp.app"
export APP_BUNDLE_ID="com.ioscctframework.fixtures.HarnessApp"
bash scripts/ui-visual-capture.sh HarnessApp CleanScreen
```

Static gates, from the framework root:

```bash
APP_DIR=.claude/gates/fixtures/HarnessApp/HarnessApp bash scripts/ci-checks.sh --section a11y
```

Aesthetic tells (FW-18's static half), from the framework root:

```bash
APP_DIR=.claude/gates/fixtures/HarnessApp/HarnessApp bash scripts/ci-checks.sh --section tells
```

Expected static output — **exact counts, treat a change as a regression**:

| Check | Expected |
|---|---|
| Icon-only interactive elements with no `accessibilityLabel` | **1** |
| Fixed font sizes | **1** |
| Tap targets under 44pt | **2** |
| `--section tells` findings | **5** (accent 1 · button 1 · shadow 2 · gradient 1) + 1 density warning |

---

## What each screen plants

| Route (`-screen`) | Defect | Runtime audit | Static gate |
|---|---|---|---|
| `CleanScreen` | none — the control | passes `.all` | passes |
| `UnlabelledIconScreen` | shape-labelled button; bare SF Symbol button | `.sufficientElementDescription` fires on the first | FW-6 grep fires on the second |
| `LowContrastScreen` | #818181 on #FFFFFF ≈ 3.90:1 | `.contrast` fires | not visible to it |
| `SmallTargetScreen` | 30×30pt and 12×12pt controls | `.hitRegion` fires on the 12pt only | FW-12 flags both |
| `FixedFontScreen` | `.font(.system(size: 34))` | `.dynamicType` fires | FW-6 grep fires |
| `DefaultsScreen` | every system default accepted as a decision | passes `.all` except the `.blue` tint | **FW-18 `--section tells` fires 5×** |
| *(any unknown value)* | — | renders `UnknownRouteScreen` | — |

---

## Findings produced by building it

These came out of running the thing, not from reading documentation. Each one
changes a v27 proposal.

### 1. `performAccessibilityAudit` is `XCUIApplication`-only

Both v27 proposals state it can be scoped to any `XCUIElement`, and
`improve2.md` F-07 justifies the finding on that basis ("maps directly onto the
framework's per-screen gate model"). It does not: the method appears in
`XCUIApplication.h` and nowhere else in `XCUIAutomation.framework`.

Per-screen scoping comes from **navigating first**, using the same
`-screen <name>` launch argument FW-16 uses. One app contract, two gates.

### 2. `.hitRegion` does not enforce the 44pt HIG minimum

Measured, by rendering and reading the element frame back:

| Control | Rendered frame | `.hitRegion` | `ci-checks.sh` FW-12 |
|---|---|---|---|
| 30 × 30 | exactly 30.0 × 30.0 | **no issue** | flags it |
| 12 × 12 | 14.0 × 12.0 | "Hit area is too small" | flags it |

Both proposals argue the audit should replace the grep because pattern matching
"cannot detect a hit region too small". For tap targets the opposite holds: the
static 44pt scan catches the common defect and the audit does not. **The audit
is additive here, not a replacement.** `testAuditDoesNotEnforceTheFortyFourPointMinimum`
pins this and will start failing if Apple tightens the threshold — at which
point the static check can be retired on evidence.

### 3. The contrast audit has a warning band above the WCAG threshold

`#767676` on white measures ≈4.54:1 — nominally passing AA's 4.5:1 — and the
audit rejected it with **"Contrast nearly passed"**.

Consequence: a palette that clears AA on paper, which is all
`scripts/contrast-check.sh` can tell you, can still fail at runtime. The two
contrast checks are not interchangeable and neither subsumes the other.

### 4. UIKit's own `.secondaryLabel` trips that warning band

On `.systemBackground`, `.secondaryLabel` returns "Contrast nearly passed".
`ux-hig-enforcement.md` UX-3 instructs authors to use semantic system colours —
and one of the two most common ones does not survive the audit the framework is
about to adopt. Worth deciding deliberately before FW-6 is switched over.

### 5. FW-16 did not check that its four renders are distinct — **FIXED (F-23)**

The first capture run produced `light-default.png` and `dark-default.png` with
**identical MD5s**, and `ui-visual-capture.sh` still printed `✅ 4 captures`.
The cause was a screen that ignored dark mode entirely — a real, common defect,
invisible to the gate.

`ui-visual-capture.sh` now compares all six pairs at capture time, records
`RENDER-DISTINCTNESS:` and `DUPLICATE-PAIRS:` in the MANIFEST, and `--verify`
FAILS while any pair is duplicated. The escape hatch is an unindented
`DISTINCTNESS-ACCEPTED: <reason>` of at least 12 characters, matching the
`// DESIGN:` convention. A MANIFEST captured before the check returns **78**,
never PASS.

It also now freezes the status bar (`simctl status_bar override`, the canonical
9:41). Without that the clock ticks between captures, which both defeats this
check and makes `--baseline`/`--diff` report drift on any run crossing a minute
boundary.

**What the check can and cannot see.** Byte-identity is a *sufficient* signal
that the matrix collapsed, not a necessary one: system chrome outside the app
can differ between appearances even when the app's own pixels do not. Measured
on `LowContrastScreen`, whose content is entirely appearance-independent,
`light-ax5 == dark-ax5` was caught while `light-default` vs `dark-default`
differed by ~900 bytes of chrome alone. A reported duplicate is always real; a
clean report is not proof the screen adapts. That judgment stays with verdict
questions 5 and 6.

### 6. `ci-checks.sh`'s window scans had no comment filter — **FIXED (F-24)**

The a11y window scan counted two **doc-comment lines** that merely mentioned the
SF Symbol initialiser in prose, reporting 3 violations where there was 1.

The false negative was worse than the false positive: a comment containing
`accessibilityLabel` or `Text(` inside the eight-line window **suppressed** a
real violation. A gate that can be switched off by writing the right word in a
comment is not a gate.

All three window scans — unlabelled-icon, tap-target, and `accessibilityHidden`
— now exclude comment-only lines as candidates and as window evidence. The
`// TAPTARGET: <reason>` escape hatch is still honoured from a comment, because
that tag is a comment by design. Same bug shape as v26.2's P1-8, third and
fourth copies.

### 7. `visual_diff.py` could not run at all — **FIXED (F-25)**

`--diff` calls `.claude/skills/quality/ios-simulator/scripts/visual_diff.py`,
which opened with `except ImportError: print("Error: Pillow not installed")`.
Pillow was not installed, and the caller ran it as
`python3 … 2>/dev/null || echo "(failed)"`, then `exit 0`. So the pixel-diff
path had never executed once, the reason was discarded, and `--diff` reported
success either way. Present, wired in, inert — three times over in two lines.

The dependency is now **removed rather than documented**. A new stdlib-only
`pngio.py` (zlib + struct) decodes and writes the 8-bit non-interlaced PNGs
`simctl` produces; a 1206×2622 screenshot decodes in ~1.8s. Palette, 16-bit and
interlaced files raise `UnsupportedPNG`, which becomes **78**, never a pass.
`pip3 install pillow` was never an acceptable thing for a build gate to require
— on a PEP-668 Python it does not even work.

Three further defects fixed in the same pass:

- **`--output` defaulted to `.`** — running it the only way the framework does,
  from the repo root, wrote `diff.png`, `side-by-side.png` and
  `diff-report.json` into the project root. It now defaults to a `.diff/`
  directory beside the current image.
- **Two exit states for three outcomes.** Now `0` within threshold, `1` drift or
  dimension mismatch, `78` cannot compare.
- **`getpixel`/`putpixel` per pixel** (~3.2M round trips per image) for the diff
  image. Byte-identical rows are now copied whole, so cost tracks the size of
  the change, not the size of the screen.

`ui-visual-capture.sh --diff` no longer hides stderr, no longer collapses
"drift detected" into "crashed", and exits with the worst result across the four
renders instead of always 0.

**Freezing the status bar mattered here too.** Without it, `--diff` reported
drift on any rerun that crossed a minute boundary. Verified after the fix: a
recapture minutes later still diffs clean at rc=0.

### 8. Still open

`screenshot_utils.py` uses Pillow for optional resize presets and degrades
gracefully without it. Left alone: it is genuinely optional and says so, unlike
`visual_diff.py`, which was load-bearing and silent.

---

## Verified end-to-end

- `xcodebuild build` — **BUILD SUCCEEDED**, zero warnings, `SWIFT_STRICT_CONCURRENCY: complete`.
- `xcodebuild test` — **7 of 7 passed**.
- `ui-visual-capture.sh HarnessApp CleanScreen` — booted, installed, launched at
  the requested route, asserted frontmost, captured 4 distinct renders. The PNGs
  show `CleanScreen`, not the Settings app: **the F-02 repair is confirmed
  working on a real host for the first time.**
- `ci-checks.sh --section a11y` against the fixture — fails with exactly the
  expected counts, so the static half is proven able to fail too.
