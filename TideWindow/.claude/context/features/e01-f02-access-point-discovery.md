# Feature: Access Point Discovery (E01-F02)
> Slice of PROJECT_CONTEXT.md | Priority: P1 | Milestone: M2
> Source: PRD §11 Functional Requirements, verbatim. Domain rules: R-4.2.1, R-4.2.2
> The Acceptance Criteria below are the ONLY evidence /go and /review use to confirm this feature was implemented correctly.

#### Feature [E01-F02] — Access Point Discovery

| Field | Content | Priority | Effort |
|---|---|---|---|
| User Story | As a Weekend Provisioner, I want to see where I can park and where the ramp is near a spot, so that I don't arrive and discover there is nowhere to leave the car. | 🟡 P1 | M |
| Context | Runs once when a spot becomes `active`, and refreshes if `AccessPoint.fetchedAt` is older than 90 days (R-4.2.2). Never on the critical path — a failure here degrades one section of Spot Detail and nothing else (ERR-OSM-001). |
| Domain Rule Ref | R-4.2.1 Mandatory Attribution → enforced in `AccessPointSection` / `AppError.accessPointsUnavailable` on failure |
| API Contract | `POST https://overpass-api.de/api/interpreter` — auth required: NO. Overpass QL body querying `amenity=parking`, `leisure=slipway`, `man_made=pier`, `highway=footway` within `around:1500` of the spot. Response ODbL. Public instances apply per-IP slot-based load shedding; guideline ceiling ~10,000 requests/day per client. |
| Acceptance Criteria | AC1 [UT-F102-01] P1 EMPTY_STATE — no elements returned → inline `EmptyStateView` with `parkingsign` symbol, headline "No mapped access points", body "OpenStreetMap has nothing tagged near here yet." AC2 [UT-F102-02] P1 OFFLINE — cached access points render with their `fetchedAt` date; no request attempted. AC3 [UT-F102-03] P1 ERROR_RECOVERY — Overpass returns a rate-limit runtime error → `ErrorStateView` inline with Retry, backoff 60 s, rest of Spot Detail unaffected. AC4 [UT-F102-04] P1 BOUNDARY — more than 50 elements returned → the 20 nearest are persisted, sorted by `distanceMeters`, and a `.footnote` reads "20 nearest shown". AC5 [UT-F102-05] P1 ATTRIBUTION — the section always renders "© OpenStreetMap contributors, ODbL" as a `.caption2` footer, present even in the empty and error states. |
| UI Spec | [Access row] / `AccessPointRow` / tap opens Apple Maps directions / `AppMotion.listItemAppear` / `impact(.light)`; [Attribution] / `.caption2` in `colorTextSecondary` / static / none / none |
| Figma | None — spec-driven |
| Dependencies | Overpass public instance availability → Section 24.2 |

