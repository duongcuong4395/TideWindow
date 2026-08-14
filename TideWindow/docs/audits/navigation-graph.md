# TASK_5.1 — Navigation Graph Audit
> **RESOLVED 2026-08-14.** All six missing screens are built and the three-tab
> shell exists. The audit below is preserved as the record of what was found
> and why; the closing section states what changed.
> 2026-08-14 · Phase 5, Integration & State Wiring
> Verified mechanically where possible; every claim below names how it was checked.

## Verdict

**The routing model is correct and complete. The SCREEN INVENTORY is not.**

`AppRoute` declares all 14 cases from PRD §12.1, it is the single source of
truth, and G-09 holds. But **6 of the 14 screens in §12.2 do not exist**, and
the app has **no tab shell at all** — §12.2 specifies three tabs and `RootView`
is a single `NavigationStack` rooted at Windows.

TASK_5.1 asks to "wire every screen from the PRD's screen list" and to "list any
orphans". The wiring is done for everything that exists; the orphans are below.
**Phase 5 cannot be completed past this task** without either building them or
an explicit decision to cut them.

## What was verified, and how

| Claim | Method | Result |
|---|---|---|
| One source of truth for routing | `grep -rn "NavigationLink("` across `TideWindow/` | **0 hits.** G-09 satisfied — no string-based or hand-built destinations anywhere |
| Every `AppRoute` case is accounted for | `AppRouteCoverageTests.everyDeclaredRouteIsListed` — parses `AppRoute.swift` | 14 declared, 14 listed |
| Which routes actually resolve | `AppRouteCoverageTests.unresolvedListMatchesTheSource` — parses `destination(for:)` | 7 resolve, 7 fall through |
| Which §12.2 ViewModels exist | `grep -rl "final class <Name>"` per row | 7 of 14 missing |

The route-coverage suite was written for F-009 after the same defect — a route
pointing at the Phase 3 scaffold — shipped four times. It is what makes this
audit mechanical rather than a reading.

## Orphans — routes that do not reach a screen

| Route | §12.2 screen | Owning feature | Status |
|---|---|---|---|
| `.spots` | Spots (**Tab 2 root**) | F-001 / E01-F01 AC1 | **No `SpotsView`, no `SpotsViewModel`** |
| `.stationPicker(spotId:)` | Station Picker | F-001 / E01-F01 AC3, AC6 | **No view, no view model** |
| `.onboarding(step:)` | Onboarding | F-001 / E01-F01 AC11 | **No view, no view model** |
| `.settings` | Settings (**Tab 3 root**) | — no feature owns it | **No view, no view model** |
| `.dataSources` | Data Sources | — (R-4.2.1 attribution) | **No view, no view model** |
| `.provenance(stationId:)` | Provenance | — no feature AC owns it | **No view, no view model** |
| `.accessPoints(spotId:)` | Access Points | F-005 / E01-F02 | `AccessPointSection` exists, but only INSIDE Spot Detail. §12.2 makes it a pushed screen with its own entry point |

## Not an orphan, but a deviation worth recording

§12.2 names a `FactorBreakdownViewModel`. There isn't one: the sheet is a
stateless view plus `FactorBreakdownLoader`, because the breakdown is pure
arithmetic over a window and a rule with no state machine to own. A view model
there would exist only to be injected. **Recorded as a deliberate deviation**,
not a gap — the screen, the route and its tests all exist.

## What this means for the Phase 4 record

Three §12.2 screens belong to **F-001 (E01-F01)**, which is marked
`🔍 NEEDS_VERIFICATION`. That status understates it: F-001 is materially
incomplete, not merely unverified. Only Add Spot was built.

Three more — Settings, Data Sources, Provenance — appear in §12.2 with **no
feature ID owning them**, so no Phase 4 task would ever have built them. That is
a gap in the feature decomposition, not in the execution.

My own F-010 commit message said "Phase 4 features are all built". That was
wrong: all ten numbered F-tasks were executed, but six PRD screens have no
implementation. Corrected in PROGRESS.md.

## Recommended order, if these are to be built

1. **Spots (Tab 2) + Station Picker + Onboarding** — completes F-001, the P0/M1
   feature the whole app depends on. Onboarding is the first-launch path; today
   a first launch lands on an empty Windows tab with no way to add a spot except
   the `+` that lives on a screen that does not exist.
2. **The tab shell** — deliberately NOT built yet. §12.2's tabs 2 and 3 have no
   screens, and wrapping scaffolds in a `TabView` would make placeholders
   reachable in the shipping UI. That is the exact defect class this project has
   already fixed four times (`.windows`, `.factorBreakdown`, `.ruleEditor`,
   `.paywall`), and building the shell first would reintroduce it deliberately.
3. **Settings + Data Sources** — Data Sources carries R-4.2.1 attribution, which
   is a licensing obligation for OSM data, not a nicety.
4. **Provenance** — smallest, and its content already exists inline in Spot
   Detail's header.


---

# RESOLUTION — 2026-08-14

All six screens built, plus the tab shell. `RootView.unresolvedRoutes` is down
to one entry.

| Screen | Built | Note |
|---|---|---|
| Spots (Tab 2) | ✅ | E01-F01 AC1's verbatim empty state; R-4.1.3's archived section shown, not hidden |
| Settings (Tab 3) | ✅ | Finally supplies R-3.1.1's `armLeadMinutes`, a parameter since F-004 |
| Data Sources | ✅ | R-4.2.1 licence obligation — CC BY 4.0 and ODbL credits verbatim |
| Station Picker | ✅ | Out-of-range stations shown DISABLED, so 70 km explains itself |
| Provenance | ✅ | R-1.2.2 stated as a reason, not a rule |
| Onboarding | ✅ | Wraps `AddSpotView` rather than duplicating the three steps |
| **Tab shell** | ✅ | Three tabs, ONE `NavigationStack` hosted by the selected tab |

## Still unresolved, deliberately

`.accessPoints(spotId:)`. `AccessPointSection` exists and works inside Spot
Detail, which is where E01-F02's ACs put it. §12.2 additionally lists it as a
pushed screen with its own entry point. That is a real gap, but a smaller one
than the six above: the FUNCTIONALITY ships, only the standalone route does not.
Left declared in `unresolvedRoutes` rather than quietly wired to a duplicate.

## What the shell fix exposed

`AppRouter.go(to:)` treated every tab root as `popToRoot()`. That was correct
while the only tab root was Windows and silently wrong the moment `.spots`
existed — `-screen spots` rendered the Windows list. A route can now SELECT a
tab, and `AppTab` is a separate type from `AppRoute` because a tab is a
persistent location and a route is a destination.

## Defects found by rendering these screens

- Station Picker AX5: the station ID split across two lines as "94156"/"25".
  Also affects Add Spot step 2, which has shipped with it since F-001.
- Provenance: "Last checked: 1 Jan 1 at 07:06" — `.distantPast` formatted.
- Onboarding AX5: both exits off-screen on a cover that cannot be swiped away.
- Onboarding: accent hero beside accent CTA (DV-04 again).
