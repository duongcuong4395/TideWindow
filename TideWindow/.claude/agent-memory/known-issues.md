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
