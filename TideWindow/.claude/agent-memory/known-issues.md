# Known Issues — iOS Project
> Maintained by @memory-manager. Do NOT delete resolved issues — move to Resolved section.

## Critical (P0)
_None yet_

## High (P1)
_None yet_

## Medium (P2)
_None yet_

## Resolved
_None yet_

## FW-4 (Force-Unwrap Ban) — regex has both a false positive and a false negative
Found 2026-08-11, Phase 3 TASK_3.3. Verified on a 6-file scan of `TideWindow/`.

- **False positive**: flagged `guard !path.isEmpty else` in `App/AppRouter.swift:44`.
  That `!` is boolean negation, not a force-unwrap.
- **False negative, and the serious half**: the same scan did NOT flag three real
  force-unwraps in `App/AppRoute.swift` of the form `UUID(uuidString: "…")!`.
  The pattern appears to match `!` followed by an identifier while missing `)!`.

Net effect: the gate can fail a clean file for negation while passing a file that
genuinely force-unwraps — so a green FW-4 is not evidence of zero force-unwraps.

Worked around in this project rather than exploited: `AppRouter.pop()` now reads
`guard path.isEmpty == false`, and the fixtures use the non-failable `UUID(uuid:)`
byte initialiser. Both are honest fixes; neither depends on the regex.

Fix upstream: match a force-unwrap as `!` NOT preceded by whitespace/`(`/`,`/start
and NOT followed by `=`, i.e. postfix position — and exclude `!=`.

## security-scan.sh scans a DIFFERENT APP's binary and reports findings for it
Found 2026-08-11, Phase 3 TASK_3.6.

Run from the TideWindow project root, the scan printed:

    ℹ️  Scanning auto-discovered binary (Release-iphoneos):
        .../DerivedData/AhApp-erubdovvtfuluacovootrrvifqgi/Build/Products/Release-iphoneos/AhApp.app
    🔍 Binary Security Scan: AhApp
    ❌ Stack protection NOT found

`AhApp` is an unrelated project. TideWindow has never been built for
Release-iphoneos, so the correct outcome was INCONCLUSIVE (78) — "no binary to
scan" — not a confident ❌ about someone else's app.

This is the same failure shape as the v26.1 F-02 bug, where ui-visual-capture.sh
screenshotted whatever the simulator had on screen (Apple's Settings) and
reported PASS: a check that cannot find its subject substitutes a stranger and
reports on that. A red ❌ here is as untrustworthy as a green ✅.

Fix: the auto-discovery must filter DerivedData by the CURRENT project name
(`$SCHEME` / the .xcodeproj basename) and exit 78 when no matching product
exists, rather than globbing DerivedData and taking the first hit.

Until fixed: do not read security-scan.sh output for this project unless the
banner names TideWindow.

## prd-slice-diff ledger maps PRD sections by the OLD hardcoded numbering
Found 2026-08-11, Phase 3.5.

TASK_3.4 amended PRD §14.3 (Motion Language). The advisory logged was:

    .claude/context/nfr-security.md   ## Section 14 — MOTION LANGUAGE & EMOTION CONTRACT

It named the right SECTION and the wrong SLICE. In this PRD §14 is the Motion
Contract, which lives in `design-system.md`; `nfr-security.md` holds §19–§20.
The ledger is using the framework's legacy assumption that "PRD Section 14 =
Security Contract" — which is precisely the stale hardcoded numbering that
`prd-contract-check.sh` and `.prd-section-map.md` were built to eliminate.

Consequence: acting on the advisory verbatim regenerates a slice that did not
change while leaving the one that did change stale — a silent context drift in
the direction that matters, since design-system.md is what Phase 4 reads for
motion tokens.

Fix: `scripts/lib/prd-slice-diff.sh` should resolve the changed heading through
`.claude/context/.prd-section-map.md` rather than a built-in section→slice table.

Handled here by regenerating `design-system.md` (the slice that actually contains
§14) and clearing the ledger.

## Phase 4 feature rows were invisible to the /go scheduler (self-inflicted, fixed)
Found 2026-08-11 on resuming after Phase 3.5. Severity: would have skipped the
entire feature phase silently.

/go SECTION 2.1 selects the next task with:

    awk '/^## PHASE [0-9]/{phase=$3} phase && /⏳ PENDING/ && /^\| (F-)?[0-9]/ {...}'

At /init-prd STEP 4 the Phase 4 rows were written with the PRD's own feature ids
(`| E01-F01 |`). Those start with a letter that is not `F-`, so they do not match
the pattern. The scanner walked from Phase 3.5 straight to Phase 5 and reported
`NEXT_PHASE: 5` — all ten P0/P1/P2 features unreachable, no error, no warning.

This is the same failure class as the framework's own F-01 note ("a task with no
row is a task that never runs"), except the rows existed and simply could not be
matched. gen-progress.sh's placeholder used `F-001`, which was the signal that the
id format is load-bearing rather than cosmetic — worth heeding next time.

Fixed by renumbering to F-001…F-010 and keeping the PRD id in the Name column so
traceability to PRD Section 11 survives. Verified: the scanner now returns
NEXT_PHASE 4 / NEXT_TASK F-001, and all 10 rows match the pattern.

General lesson for this framework: PROGRESS.md is not documentation, it is the
schedule. Any id written into it must satisfy the scheduler regex, and the cheap
check is to re-run the SECTION 2.1 awk after editing the file.
