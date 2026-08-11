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
