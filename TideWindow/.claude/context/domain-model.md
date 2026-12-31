# Domain Model — TideWindow
> Slice of PROJECT_CONTEXT.md | Read when coding Domain/Data layer
> Source: PRD §9 (Domain Model) + §10 (Data Model, SwiftData) — resolved by heading, see .claude/context/.prd-section-map.md
> Heights are canonically METRES above the station datum; speeds canonically m/s from MET Norway, converted to knots inside the scoring engine.

## Section 9 — DOMAIN MODEL

> Single source of truth for data structure, state transitions, business rules, and error handling. Gate G-02 + Gate G-04 check this section.

### 9.1 Entities

| Entity | Key Attributes (name: SwiftType, constraint, security) | Relationships |
|---|---|---|
| Spot | id: UUID (PK, unique — security: public) / name: String (required, 1–40 chars — security: public) / latitude: Double (−90…90, stored full precision — security: **PII-sensitive**, `.allowsCloudEncryption`) / longitude: Double (−180…180 — security: **PII-sensitive**, `.allowsCloudEncryption`) / forecastLatitude: Double (derived: latitude truncated to 4 dp — security: encrypted) / forecastLongitude: Double (derived: longitude truncated to 4 dp — security: encrypted) / status: SpotStatus (see 9.2 — security: public) / createdAt: Date (default `.now` — security: public) / updatedAt: Date (security: public) / sortIndex: Int (security: public) | → Station (many:1, nullify) / → WindowRule (1:1, cascade delete) / → AccessPoint (1:many, cascade delete) / → TideWindow (1:many, cascade delete) |
| Station | id: String (PK, CO-OPS 7-char station ID, unique — security: public) / name: String (from CO-OPS metadata — security: public) / latitude: Double (security: public) / longitude: Double (security: public) / stationType: StationType (.harmonic / .subordinate — security: public) / supportsContinuousPredictions: Bool (derived: `stationType == .harmonic` — security: public) / timeZoneIdentifier: String (security: public) / lastMetadataFetch: Date (security: public) | → Spot (1:many, nullify) / → TideExtreme (1:many, cascade delete) |
| TideExtreme | id: UUID (PK — security: public) / timestamp: Date (UTC, from `t` — security: public) / heightMeters: Double (canonical metres above datum — security: public) / kind: ExtremeKind (.high / .low — security: public) / datum: String (constant "MLLW" — security: public) / fetchedAt: Date (cache age — security: public) | → Station (many:1, cascade delete) |
| WindowRule | id: UUID (PK — security: public) / name: String (1–30 chars — security: public) / presetKey: String? (nil for custom — security: public) / stagePhase: StagePhase (.rising / .falling / .highSlack / .lowSlack — security: public) / stageFractionMin: Double (0.0–1.0 — security: public) / stageFractionMax: Double (0.0–1.0, > min — security: public) / heightMinMeters: Double? (nil = unconstrained — security: public) / heightMaxMeters: Double? (nil = unconstrained — security: public) / gustComfortKnots: Double (0–60 — security: public) / gustCutoffKnots: Double (> gustComfortKnots, ≤ 80 — security: public) / preferredBearingDegrees: Double? (0–359, nil = any — security: public) / bearingArcDegrees: Double (0–180, default 45 — security: public) / cloudMaxPercent: Double (0–100, default 100 — security: public) / lightPreference: LightPreference (.day / .night / .any — security: public) / isCustom: Bool (security: public) | → Spot (1:1, cascade delete) |
| TideWindow | id: UUID (PK — security: public) / startAt: Date (UTC — security: public) / endAt: Date (UTC, > startAt — security: public) / midHeightMeters: Double (interpolated at window midpoint — security: public) / score: Int (0–100 — security: public) / verdict: Verdict (.go / .marginal / .skip — security: public) / confidence: WindowConfidence (.full / .tideOnly / .stale — security: public) / status: WindowStatus (see 9.2 — security: public) / tideFactor: Double (0.0–1.0 — security: public) / windFactor: Double (0.0–1.0 — security: public) / conditionFactor: Double (0.0–1.0 — security: public) / rationale: String (generated, ≤ 90 chars — security: public) / scoredAt: Date (security: public) | → Spot (many:1, cascade delete) / → ForecastSample (1:many, cascade delete) / → WindowOutcome (1:0..1, cascade delete) |
| ForecastSample | id: UUID (PK — security: public) / validAt: Date (UTC — security: public) / windSpeedMps: Double (security: public) / windGustMps: Double? (nullable — MET Norway omits gust at some steps — security: public) / windFromDegrees: Double (0–359 — security: public) / cloudAreaFractionPercent: Double (0–100 — security: public) / airTemperatureCelsius: Double? (security: public) / expiresAt: Date (from HTTP `Expires` — security: public) / fetchedAt: Date (security: public) | → TideWindow (many:1, cascade delete) |
| AccessPoint | id: String (PK, OSM element type + id, e.g. "node/1234567" — security: public) / kind: AccessKind (.parking / .slipway / .pier / .footpath — security: public) / name: String? (nullable — many OSM elements are unnamed — security: public) / latitude: Double (security: encrypted — co-located with a private spot) / longitude: Double (security: encrypted) / distanceMeters: Double (from spot — security: public) / attribution: String (constant "© OpenStreetMap contributors, ODbL" — security: public) / fetchedAt: Date (security: public) | → Spot (many:1, cascade delete) |
| WindowOutcome | id: UUID (PK — security: public) / respondedAt: Date (security: public) / attended: Bool (security: public) / assessment: Assessment? (.betterThanScored / .asScored / .worseThanScored — nil if not attended — security: public) / scoreAtArm: Int (immutable snapshot — security: public) | → TideWindow (1:1, cascade delete) |
| UserSettings | id: UUID (PK, single row — security: public) / unitSystem: UnitSystem (.metric / .imperial — security: public) / armLeadMinutes: Int (0–180, default 60 — security: public) / hasCompletedOnboarding: Bool (security: public) / analyticsOptIn: Bool (default false — security: public) / lastEntitlementCheck: Date (security: public) | — (no relationships) |

> **NEVER LOG combos:** `Spot.latitude` + `Spot.longitude` together in any form │ `Spot.name` + coordinates together │ `AccessPoint.latitude` + `AccessPoint.longitude` │ any full CO-OPS or MET Norway request URL containing a spot's coordinates (log the truncated forecast coordinate at `.private` only, never the full-precision pair).

### 9.2 State Machines

| Spot States | Specification |
|---|---|
| Valid States | `draft`, `unbound`, `active`, `archived` — exhaustive |
| Transitions | (draft) × [coordinateConfirmed] → unbound [guard: latitude and longitude valid] / (unbound) × [stationBound] → active [guard: station != nil AND distance ≤ 40 km, side effect: enqueue prediction fetch + Overpass access-point fetch] / (unbound) × [bindingFailed] → unbound [side effect: throw `AppError.noStationInRange(kilometers:)`, spot remains editable] / (active) × [stationUnbound] → unbound [side effect: purge that spot's TideWindow rows] / (active) × [archive] → archived [side effect: cancel any armed window for this spot] / (archived) × [restore] → active [guard: entitlement allows the resulting spot count, R-4.1.1] |
| Terminal States | None. `archived` is reversible by design — a user who downgrades must not lose spots, only access to them (R-4.1.3) |
| Invalid Transition | `throw AppError.validationFailed(field: "spot.status", reason: "Cannot transition from [X] to [Y]")` |

| TideWindow States | Specification |
|---|---|
| Valid States | `derived`, `scored`, `armed`, `running`, `completed`, `expired`, `voided` — exhaustive |
| Transitions | (derived) × [scoreComputed] → scored [guard: rule != nil, side effect: persist tideFactor/windFactor/conditionFactor + rationale] / (scored) × [arm] → armed [guard: entitlement `.pro` AND no other window in `armed` or `running` AND `endAt > .now`, side effect: schedule `Activity` start per R-3.1.1] / (armed) × [activityStarted] → running [side effect: Live Activity visible] / (armed) × [disarm] → scored [side effect: `Activity.end(dismissalPolicy: .immediate)`] / (running) × [windowEnded] → completed [side effect: `Activity.end` per R-3.1.2, present in-app outcome prompt] / (running) × [disarm] → scored [side effect: `Activity.end(.immediate)`] / (scored) × [endTimePassed] → expired [no side effect] / (scored) × [ruleEdited] → derived [side effect: discard factors, re-enter scoring queue] / (scored \| armed \| running) × [predictionsInvalidated] → voided [side effect: if armed or running, end the Activity and surface `AppError.dataInvalidated`] |
| Terminal States | `completed`, `expired`, `voided` — no transitions out. Rows in a terminal state older than 30 days are purged (R-4.2.2) |
| Invalid Transition | `throw AppError.validationFailed(field: "window.status", reason: "Cannot transition from [X] to [Y]")` — never silently ignored, and never recovered by resetting to `derived` |

### 9.3 Domain Rules

| Rule ID | Component | Content |
|---|---|---|
| **R-1.1.1** | Rule Name | Station Binding by Proximity |
| | Trigger | A Spot transitions `draft → unbound` (coordinate confirmed), or the user taps "Change station" on an existing spot |
| | Pre-cond | Spot latitude ∈ [−90, 90] and longitude ∈ [−180, 180]; the CO-OPS station index (bundled snapshot, refreshed monthly) is loaded. Violated → `AppError.validationFailed(field:reason:)` |
| | Behavior | Compute great-circle distance from the spot to every station in the index that supports `product=predictions`. Sort ascending. Present the nearest 5. Default selection = nearest. If the nearest station is > 40,000 m away, present none and fail. Distance formula: haversine, Earth radius 6,371,008.8 m |
| | Post-cond | Spot.station is non-nil and `distance(spot, station) ≤ 40,000 m`; Spot.status == `active` |
| | Exception | Zero stations within 40 km (non-US coastline, inland) → `AppError.noStationInRange(kilometers: 40)`, spot stays `unbound` and editable, never deleted |
| | Test ID | UT-101 |
| **R-1.1.2** | Rule Name | Forecast Coordinate Truncation (MET Norway TOS) |
| | Trigger | Any write to `Spot.latitude` or `Spot.longitude` |
| | Pre-cond | Coordinates are valid doubles |
| | Behavior | `forecastLatitude = (latitude * 10_000).rounded() / 10_000`; same for longitude. Every MET Norway request uses **only** the truncated pair, formatted with exactly 4 decimal places |
| | Post-cond | No outbound request to `api.met.no` contains a coordinate with more than 4 decimal places |
| | Exception | None. A request with 5+ decimals returns HTTP 403 from MET Norway and is a TOS breach, so this is enforced at the request-builder layer, not at the call site |
| | Test ID | UT-102 |
| **R-1.2.1** | Rule Name | Subordinate Station Capability Degradation |
| | Trigger | Station metadata is fetched or refreshed for a bound station |
| | Pre-cond | Station metadata response parsed successfully |
| | Behavior | If `stationType == .subordinate`, set `supportsContinuousPredictions = false`. For such stations: request `interval=hilo` only; derive the tide curve by monotone cubic interpolation between consecutive extremes for display; mark the Spot Detail curve with a `.footnote` "Interpolated between published extremes". If `.harmonic`, additionally request `interval=6` for the ±12h span around any window being displayed in detail |
| | Post-cond | No request is issued with `interval=6` or `interval=h` for a subordinate station; `TideWindow.midHeightMeters` is populated in both cases |
| | Exception | CO-OPS returns an error body for an unsupported interval → treat as `.subordinate` and retry once with `interval=hilo`; log WARN |
| | Test ID | UT-103 |
| **R-1.2.2** | Rule Name | Mandatory Datum |
| | Trigger | Any CO-OPS water-level or prediction request is built |
| | Pre-cond | Product is a water-level family product (`predictions`, `water_level`, `hourly_height`) |
| | Behavior | Append `datum=MLLW` unconditionally. Store every height in metres (`units=metric`) as the canonical value; convert to feet only at display time when `UserSettings.unitSystem == .imperial` |
| | Post-cond | Every persisted height has `datum == "MLLW"`; every displayed height is accompanied by its unit and "MLLW" (AP-05) |
| | Exception | Great Lakes stations do not support MLLW → use `datum=LWD` and persist `datum == "LWD"`; the displayed datum string follows the persisted value, never a hardcoded "MLLW" |
| | Test ID | UT-104 |
| **R-2.1.1** | Rule Name | Tide Window Derivation |
| | Trigger | A Spot becomes `active`, its rule changes, or its cached extremes are refreshed |
| | Pre-cond | ≥ 2 consecutive `TideExtreme` rows exist for the bound station covering the horizon; `WindowRule` is non-nil. Violated → `AppError.predictionsUnavailable(stationId:)` |
| | Behavior | (1) Order extremes ascending by timestamp. (2) For each consecutive pair `(e1, e2)`, the segment is `rising` if `e2.kind == .high`, `falling` if `e2.kind == .low`. (3) Skip segments whose phase ≠ `rule.stagePhase`, except that `.highSlack` selects the span from `e.timestamp − 60min` to `e.timestamp + 60min` around each `.high` extreme, and `.lowSlack` likewise around each `.low`. (4) For a matched rising/falling segment of duration `D`, the window is `[e1.timestamp + D × rule.stageFractionMin, e1.timestamp + D × rule.stageFractionMax]`. (5) Discard any window shorter than 30 minutes. (6) `midHeightMeters` = monotone cubic interpolation of height at the window midpoint using the four nearest extremes. (7) Emit the window in state `derived` |
| | Post-cond | Every emitted window satisfies `endAt − startAt ≥ 1800s`, has `endAt > .now`, ends within the requested horizon (one already open is included: R-2.3.1 lists it until it ends), and has a non-nil `midHeightMeters` |
| | Exception | A pair of extremes more than 16 hours apart indicates a gap in the CO-OPS response → skip that segment and log WARN `ERR-TID-002`; do not interpolate across the gap |
| | Test ID | UT-201 |
| **R-2.2.1** | Rule Name | Window Scoring Formula |
| | Trigger | A window enters state `derived` and its forecast samples are available or determined unavailable |
| | Pre-cond | Window has `midHeightMeters`; `WindowRule` is non-nil |
| | Behavior | **T (tide factor):** if `rule.heightMinMeters`/`heightMaxMeters` are both nil, `T = 1.0`. Else if `midHeightMeters` ∈ [min, max], `T = 1.0`. Else `T = max(0, 1 − (distanceOutsideBandMeters / 0.1524))` — i.e. linear falloff to zero across 0.5 ft outside the band. **W (wind factor):** `W = speedFactor × directionFactor`. `maxGust` = max of `windGustMps` (falling back to `windSpeedMps` where gust is null) across all samples overlapping the window, converted to knots. `speedFactor = 1.0` if `maxGust ≤ rule.gustComfortKnots`; `= (rule.gustCutoffKnots − maxGust) / (rule.gustCutoffKnots − rule.gustComfortKnots)` between comfort and cutoff; `= 0.0` at or above cutoff. `meanBearing` = circular mean of `windFromDegrees` across overlapping samples. `directionFactor = 1.0` if `rule.preferredBearingDegrees` is nil, or if the circular difference ≤ `rule.bearingArcDegrees / 2`; `= 0.5` if ≤ `rule.bearingArcDegrees / 2 + 45`; `= 0.0` otherwise. **C (condition factor):** `cloudOK = meanCloudPercent ≤ rule.cloudMaxPercent`; `lightOK = rule.lightPreference == .any`, or the fraction of the window falling in the preferred light period (civil twilight boundaries at the spot's coordinate) ≥ 0.5. `C = 1.0` if both, `0.5` if exactly one, `0.0` if neither. **Score** `= round(100 × (0.50 × T + 0.30 × W + 0.20 × C))`, clamped to 0…100 |
| | Post-cond | `score ∈ [0, 100]`; `tideFactor`, `windFactor`, `conditionFactor` all persisted; the same inputs always produce the same score (pure function, no clock read inside the formula — the clock is an injected parameter) |
| | Exception | No forecast samples overlap the window → apply R-2.2.3 (Partial Scoring) instead of substituting defaults. Never substitute a "typical" wind value |
| | Test ID | UT-202 |
| **R-2.2.2** | Rule Name | Verdict Banding and Hard Cutoff |
| | Trigger | A score is computed by R-2.2.1 |
| | Pre-cond | `score` is populated |
| | Behavior | If `speedFactor == 0.0` (gust at or above the rule's cutoff), `verdict = .skip` regardless of score — a hard override, because a window the user physically cannot stand in is not a marginal window. Otherwise: `score ≥ 70 → .go`; `40 ≤ score < 70 → .marginal`; `score < 40 → .skip`. If `confidence == .tideOnly`, `verdict` is capped at `.marginal` (never `.go`) |
| | Post-cond | Every window has exactly one verdict; no window with `windFactor == 0.0` carries `.go` or `.marginal` |
| | Exception | None |
| | Test ID | UT-203 |
| **R-2.2.3** | Rule Name | Partial Scoring on Missing Forecast |
| | Trigger | Scoring runs and either no forecast samples overlap the window, or the window starts beyond the MET Norway forecast horizon |
| | Pre-cond | `midHeightMeters` is available |
| | Behavior | Set `windFactor = 0`, `conditionFactor = 0`, `confidence = .tideOnly`, and `score = round(100 × 0.50 × T)` — the tide term only, un-renormalised, so a tide-only score can never exceed 50 and therefore can never reach the `.go` band. `rationale` prefix is the localized string "Tide only — no wind data" |
| | Post-cond | `score ≤ 50`; `verdict ≤ .marginal`; the row renders with the `colorWarning` partial badge |
| | Exception | None. Renormalising the weights on missing data would let a tide-only window outrank a fully-scored one, which is the failure mode this rule exists to prevent |
| | Test ID | UT-204 |
| **R-2.3.1** | Rule Name | Ranked Ordering |
| | Trigger | The Windows list is rendered or refreshed |
| | Pre-cond | ≥ 1 window in state `scored`, `armed` or `running` with `endAt > .now` |
| | Behavior | Include only windows with `endAt > .now` and `startAt < now + horizon` (R-4.1.2). Sort by: (1) `score` descending; (2) `startAt` ascending; (3) `spot.name` ascending (locale-aware, case-insensitive); (4) `id.uuidString` ascending as a total-order tiebreak. Group visually by calendar day in the spot's station time zone, but the sort is global, not per-day |
| | Post-cond | The ordering is a total order and is stable across renders given identical inputs |
| | Exception | An `armed` or `running` window is pinned to position 1 regardless of score, with a `bolt.horizontal.fill` marker; the remaining windows follow the ordering above |
| | Test ID | UT-205 |
| **R-2.4.1** | Rule Name | Refresh Fan-Out Deadline |
| | Trigger | Pull-to-refresh, app foreground with cache older than its `Expires`, or a scheduled background refresh |
| | Pre-cond | ≥ 1 active spot |
| | Behavior | Run one `TaskGroup` with a task per spot. Each task fetches station predictions (if the cache is older than 7 days or the horizon has advanced) and the MET Norway forecast (if `now > ForecastSample.expiresAt`). Global deadline **6.0 s**; per-request timeout 4.0 s. On deadline, cancel outstanding tasks and score every spot with whatever data landed, applying R-2.2.3 where forecast is missing. Requests to CO-OPS are serialised with a **250 ms minimum spacing** between successive calls (CO-OPS explicitly asks clients to space out load) |
| | Post-cond | The list always re-renders within 6.5 s of the trigger; no spot is left in `loading` after the deadline; no more than 4 concurrent MET Norway requests are in flight |
| | Exception | A cancelled task never writes partial data — writes are transactional per spot |
| | Test ID | UT-206 |
| **R-2.5.1** | Rule Name | Forecast Cache Honouring (MET Norway TOS) |
| | Trigger | A MET Norway request is about to be issued for a spot |
| | Pre-cond | A prior `ForecastSample` set exists for that spot |
| | Behavior | If `now < expiresAt`, do not issue the request; serve from cache. If `now ≥ expiresAt`, issue the request with `If-Modified-Since` set to the prior response's `Last-Modified`. On HTTP 304, extend `expiresAt` from the new `Expires` header without rewriting samples. If no `Expires` header is present, default `expiresAt = fetchedAt + 1800 s` |
| | Post-cond | Per-user MET Norway request volume ≤ 30/day at 9 spots refreshed on a normal usage pattern (guardrail metric, Section 7.2) |
| | Exception | A manual pull-to-refresh may bypass the cache **at most once per 10 minutes per spot**; beyond that the refresh returns cached data and the timestamp row shows the true `fetchedAt` |
| | Test ID | UT-207 |
| **R-2.5.2** | Rule Name | Staleness Marking |
| | Trigger | Any window is rendered |
| | Pre-cond | `ForecastSample.fetchedAt` exists for the window |
| | Behavior | If `now − fetchedAt > 3 h`, set `confidence = .stale` and render the `colorWarning` staleness banner with the exact fetch time. If `now − fetchedAt > 12 h`, additionally re-cap verdict at `.marginal` |
| | Post-cond | No `.go` verdict is ever displayed from forecast data older than 12 h |
| | Exception | Tide predictions do not stale by this rule — they are valid for years; only forecast-derived factors stale |
| | Test ID | UT-208 |
| **R-3.1.1** | Rule Name | Single Armed Window |
| | Trigger | The user taps "Arm Window" |
| | Pre-cond | Entitlement is `.pro`; no other window is `armed` or `running`; `endAt > .now`; `ActivityAuthorizationInfo().areActivitiesEnabled == true`. Violated → `AppError.entitlementRequired(feature:)`, `AppError.windowAlreadyArmed(spotName:)`, or `AppError.liveActivityUnavailable(reason:)` |
| | Behavior | Transition the window to `armed`. Compute `activityStart = max(now, startAt − UserSettings.armLeadMinutes × 60)` and `activityEnd = endAt`. If `activityEnd − activityStart > 8 h`, set `activityStart = activityEnd − 8 h`. Request `Activity.request(...)` with `staleDate = endAt + 15 min` |
| | Post-cond | Exactly one `Activity<TideWindowAttributes>` exists; exactly one window in the store is `armed` or `running` |
| | Exception | The user arms a second window → present a confirmation dialog offering to replace the first; on confirm, disarm the first (ending its Activity `.immediate`) then arm the second, in that order, never overlapping |
| | Test ID | UT-301 |
| **R-3.1.2** | Rule Name | Live Activity Duration Cap and Forced End (HIG-01) |
| | Trigger | An Activity is running |
| | Pre-cond | Activity exists |
| | Behavior | The Activity's total lifetime never exceeds 8 hours (enforced at request time by R-3.1.1). At `endAt`, call `Activity.end(content:dismissalPolicy: .after(endAt + 15 min))` so the final state is briefly readable, then it is removed. If the app is terminated, the `staleDate` causes the system to render the stale presentation rather than a wrong countdown |
| | Post-cond | No Activity persists more than 15 minutes past its window's `endAt`; no Activity exceeds 8 h of lifetime |
| | Exception | The user disarms mid-window → `.immediate` dismissal, no 15-minute tail |
| | Test ID | UT-302 |
| **R-3.2.1** | Rule Name | Notification Scope Restriction (AP-06) |
| | Trigger | Any code path that would schedule a `UNNotificationRequest` |
| | Pre-cond | — |
| | Behavior | Exactly one notification category exists in the app: `WINDOW_LEAD`, scheduled only at arm time, only for the armed window, only at `startAt − armLeadMinutes`. No other notification may be constructed. Notification permission is requested only at the moment of the first arm, never at launch, and is preceded by a pre-prompt sheet |
| | Post-cond | `UNUserNotificationCenter.getPendingNotificationRequests` returns at most 1 request at any time |
| | Exception | None. Any additional notification type is a P0 defect (Section 7.2 guardrail), not a feature request |
| | Test ID | UT-303 |
| **R-4.1.1** | Rule Name | Free Tier Spot Cap |
| | Trigger | The user attempts to save a new spot |
| | Pre-cond | Entitlement resolved (cached value acceptable within 24 h) |
| | Behavior | If entitlement is `.free` and the count of spots with `status ∈ {unbound, active}` is ≥ 3, block the save and route to the paywall with the reason string "Free includes 3 spots". If `.pro`, unlimited |
| | Post-cond | A free user never holds more than 3 non-archived spots |
| | Exception | If entitlement cannot be resolved (StoreKit unreachable), fall back to the last cached entitlement; if none was ever cached, treat as `.free` |
| | Test ID | UT-401 |
| **R-4.1.2** | Rule Name | Planning Horizon by Tier and by API Limit |
| | Trigger | Windows are derived for a spot |
| | Pre-cond | Station bound |
| | Behavior | Free tier horizon = **7 days**. Pro tier horizon = user-selected, up to **10 years** — the CO-OPS documented cap for high/low predictions. Regardless of tier, any window starting beyond the MET Norway forecast horizon is scored under R-2.2.3 as `.tideOnly`. Continuous (`interval=6`) prediction requests, used only for harmonic-station detail curves, are capped at **1 year** ahead per the CO-OPS limit and are requested only for a ±12 h span |
| | Post-cond | No request exceeds a documented CO-OPS data-length limit; no `.go` verdict exists beyond the forecast horizon |
| | Exception | CO-OPS returns an error for a request past its cap → surface `AppError.predictionHorizonExceeded(maximumDays:)` and clamp the user's horizon selection to the documented maximum |
| | Test ID | UT-402 |
| **R-4.1.3** | Rule Name | Downgrade Preserves Data |
| | Trigger | Entitlement transitions `.pro → .free` (expiry, cancellation, refund) |
| | Pre-cond | — |
| | Behavior | Archive all but the 3 most recently used spots (by `updatedAt` descending) — never delete. Custom rules are retained on disk and shown read-only with a "Pro" lock. Horizon clamps to 7 days. Any armed window is disarmed and its Activity ended `.immediate` |
| | Post-cond | Zero user-authored data is destroyed by a downgrade; re-subscribing restores access with no re-entry |
| | Exception | None |
| | Test ID | UT-403 |
| **R-4.2.1** | Rule Name | Mandatory Attribution Display |
| | Trigger | Any screen renders data derived from MET Norway or Overpass |
| | Pre-cond | — |
| | Behavior | The Settings screen carries a permanently visible "Data sources" section naming NOAA CO-OPS, MET Norway (with the CC BY 4.0 licence link) and OpenStreetMap (with the ODbL link). Additionally, the Spot Detail footer renders a `.caption2` attribution line naming whichever sources contributed to what is on screen, and the Access Points list renders the OSM attribution inline |
| | Post-cond | No screen displays MET Norway or Overpass data without a licence-compliant attribution reachable without leaving that screen |
| | Exception | The Live Activity and widget presentations are exempt from inline attribution due to space; attribution is carried by the app they open into. This is a deliberate interpretation and is logged as Q-006 for legal review |
| | Test ID | UT-404 |
| **R-4.2.2** | Rule Name | Local Data Retention |
| | Trigger | App launch, at most once per 24 h |
| | Pre-cond | — |
| | Behavior | Delete `TideWindow` rows in a terminal state with `endAt < now − 30 days`, and their cascaded `ForecastSample` rows. Delete `TideExtreme` rows with `timestamp < now − 7 days`. `WindowOutcome` rows are retained indefinitely — they are the user's own record and feed rule refinement. `AccessPoint` rows refresh if `fetchedAt < now − 90 days` |
| | Post-cond | On-device store stays below the Section 20.5 per-user data ceiling |
| | Exception | If a purge would delete the only data backing a currently-visible window, it is deferred to the next launch |
| | Test ID | UT-405 |

### 9.4 Error Taxonomy

| Code | Trigger | AppError case + User Message (final) + Recovery Action | Log | Gate |
|---|---|---|---|---|
| ERR-NET-001 | No connectivity (`NWPath.status != .satisfied`) | `.networkUnavailable` / Msg: "No network connection. Showing your last saved windows." / Recovery: `colorWarning` offline banner pinned above the list + Retry button; cached windows remain interactive | INFO | G-06 |
| ERR-NET-002 | Request timeout (> 4 s per request) | `.requestTimedOut(service:)` / Msg: "The tide service didn't respond in time." / Recovery: Retry button + `AppMotion.errorShake` on the banner + `notification(.error)` haptic | WARN | G-06 |
| ERR-TID-001 | CO-OPS returns an error body, or HTTP ≥ 400 | `.predictionsUnavailable(stationId:)` / Msg: "NOAA has no predictions for [station name] right now." / Recovery: "Pick another station" → `.stationPicker(spotId:)`; the spot's existing cached windows stay visible marked stale | ERROR | G-06 |
| ERR-TID-002 | Gap > 16 h between consecutive extremes in a response | `.predictionGap(stationId:from:to:)` / Msg: "Some predictions are missing for this station." / Recovery: affected day rendered as an inline gap row with "Missing data" and a Retry; adjacent days remain scored | WARN | G-06 |
| ERR-TID-003 | Requested span exceeds a documented CO-OPS data-length limit | `.predictionHorizonExceeded(maximumDays:)` / Msg: "NOAA publishes tide predictions up to 10 years ahead. Showing the maximum." / Recovery: horizon slider clamps to the maximum and the value animates to the clamp with `AppMotion.verdictReveal` | WARN | G-06 |
| ERR-GEO-001 | No CO-OPS prediction station within 40 km | `.noStationInRange(kilometers:)` / Msg: "No NOAA tide station within 40 km of this spot. TideWindow covers the US coast and the Great Lakes." / Recovery: "Move the pin" returns to the map with the pin editable; the spot is kept in `unbound`, never discarded | WARN | G-06 |
| ERR-GEO-002 | Location permission denied or restricted | `.locationPermissionDenied` / Msg: "Location is off, so we can't centre the map on you. You can still search or drop a pin." / Recovery: map centres on the last-used spot or the continental US; a secondary "Open Settings" button appears once, not repeatedly | INFO | G-06 |
| ERR-FCT-001 | MET Norway returns HTTP 403 | `.forecastRejected(reason:)` / Msg: "Wind data is unavailable right now. Showing tide-only scores." / Recovery: all affected windows re-score under R-2.2.3 and display the partial badge; a diagnostic is logged with the outbound User-Agent and coordinate precision, because 403 from this service means our own request was non-compliant | ERROR | G-06 |
| ERR-FCT-002 | MET Norway returns HTTP 429, or no samples overlap the window | `.forecastUnavailable` / Msg: "Wind data is unavailable right now. Showing tide-only scores." / Recovery: same as ERR-FCT-001; next automatic retry deferred to `Retry-After` or 30 min, whichever is longer | WARN | G-06 |
| ERR-OSM-001 | Overpass rate-limited, times out, or returns a runtime error | `.accessPointsUnavailable` / Msg: "Couldn't load parking and access points." / Recovery: the Access Points section renders an inline `ErrorStateView` with Retry; **the rest of Spot Detail is unaffected** — access points are never on the critical path | INFO | G-06 |
| ERR-VAL-001 | Required field empty or out of range in the Rule Editor | `.validationFailed(field:reason:)` / Msg: "Enter a gust cutoff above the comfort limit." / Recovery: scroll to field + `colorWarning` border + `AppMotion.errorShake` on the field + focus returned to it | INFO | G-07 |
| ERR-LIV-001 | `areActivitiesEnabled == false`, or `Activity.request` throws | `.liveActivityUnavailable(reason:)` / Msg: "Live Activities are turned off for TideWindow." / Recovery: the window still arms (state `armed`) and the lead notification still schedules; a one-time inline row offers "Open Settings" | WARN | G-06 |
| ERR-LIV-002 | User attempts to arm a second window | `.windowAlreadyArmed(spotName:)` / Msg: "[Spot name] is already armed." / Recovery: `.confirmationDialog` with "Replace armed window" (default) and "Keep [spot name]" (cancel) | INFO | G-07 |
| ERR-SUB-001 | Entitlement required for a Pro-gated action | `.entitlementRequired(feature:)` / Msg: "Custom rules are part of TideWindow Pro." / Recovery: `.sheet(.large)` → `.paywall(context:)` with the triggering feature named at the top | INFO | G-06 |
| ERR-SUB-002 | StoreKit purchase fails or is unverified | `.purchaseFailed(underlying:)` / Msg: "That purchase didn't go through. You haven't been charged." / Recovery: Retry + "Restore Purchases"; the paywall stays open and retains the selected plan | ERROR | G-06 |
| ERR-SYN-001 | CloudKit sync conflict on a Spot or WindowRule | `.syncConflict(entityId:)` / Msg: "This spot was changed on another device." / Recovery: present both versions side by side with the differing fields highlighted; the user picks one; no silent last-write-wins | WARN | G-06 |
| ERR-DAT-001 | Cached predictions invalidated (station changed, datum changed, rule deleted) while a window is armed | `.dataInvalidated(reason:)` / Msg: "The predictions behind your armed window changed. It's been disarmed." / Recovery: Activity ended `.immediate`; the spot re-scores and the new top window is highlighted, not auto-armed | WARN | G-06 |

## Section 10 — DATA MODEL (SwiftData)

> Code-ready schema. Fields match Section 9.1 entities 100%. Heights are canonically metres; speeds canonically m/s from MET Norway and converted to knots inside the scoring engine.

> ⚠️ NEVER LOG combos are declared per model below and enforced by `AppLogger`, which accepts only `OSLogPrivacy.private` for any coordinate value.

### 10.1 @Model Definitions

```swift
enum SpotStatus: String, Codable, CaseIterable { case draft, unbound, active, archived }
enum StationType: String, Codable { case harmonic, subordinate }
enum ExtremeKind: String, Codable { case high, low }
enum StagePhase: String, Codable, CaseIterable { case rising, falling, highSlack, lowSlack }
enum LightPreference: String, Codable, CaseIterable { case day, night, any }
enum WindowStatus: String, Codable { case derived, scored, armed, running, completed, expired, voided }
enum Verdict: String, Codable { case go, marginal, skip }
enum WindowConfidence: String, Codable { case full, tideOnly, stale }
enum AccessKind: String, Codable { case parking, slipway, pier, footpath }
enum Assessment: String, Codable { case betterThanScored, asScored, worseThanScored }
enum UnitSystem: String, Codable { case metric, imperial }

@Model
final class Spot: Identifiable {
  @Attribute(.unique) var id: UUID              // PK — security: public
  var name: String                              // required, 1...40 — security: public
  @Attribute(.allowsCloudEncryption) var latitude: Double    // security: PII-sensitive
  @Attribute(.allowsCloudEncryption) var longitude: Double   // security: PII-sensitive
  @Attribute(.allowsCloudEncryption) var forecastLatitude: Double   // R-1.1.2, 4 dp
  @Attribute(.allowsCloudEncryption) var forecastLongitude: Double  // R-1.1.2, 4 dp
  var statusRaw: String                         // SpotStatus — see 9.2
  var createdAt: Date                           // default .now — security: public
  var updatedAt: Date                           // security: public
  var sortIndex: Int                            // security: public

  @Relationship(deleteRule: .nullify) var station: Station?
  @Relationship(deleteRule: .cascade) var rule: WindowRule?
  @Relationship(deleteRule: .cascade, inverse: \AccessPoint.spot) var accessPoints: [AccessPoint] = []
  @Relationship(deleteRule: .cascade, inverse: \TideWindow.spot) var windows: [TideWindow] = []

  // NEVER LOG: latitude+longitude together; name+coordinates together;
  //            any request URL built from latitude/longitude
}

@Model
final class Station: Identifiable {
  @Attribute(.unique) var id: String            // CO-OPS 7-char station ID — security: public
  var name: String                              // security: public
  var latitude: Double                          // public station location — security: public
  var longitude: Double                         // security: public
  var stationTypeRaw: String                    // StationType — R-1.2.1
  var datum: String                             // "MLLW" or "LWD" (Great Lakes) — R-1.2.2
  var timeZoneIdentifier: String                // security: public
  var lastMetadataFetch: Date                   // security: public

  @Relationship(deleteRule: .cascade, inverse: \TideExtreme.station) var extremes: [TideExtreme] = []

  var supportsContinuousPredictions: Bool { stationTypeRaw == StationType.harmonic.rawValue }
}

@Model
final class TideExtreme: Identifiable {
  @Attribute(.unique) var id: UUID              // PK — security: public
  var timestamp: Date                           // UTC — security: public
  var heightMeters: Double                      // above station datum — security: public
  var kindRaw: String                           // ExtremeKind — security: public
  var datum: String                             // copied from Station — AP-05
  var fetchedAt: Date                           // security: public
  @Relationship(deleteRule: .nullify) var station: Station?
}

@Model
final class WindowRule: Identifiable {
  @Attribute(.unique) var id: UUID              // PK — security: public
  var name: String                              // 1...30 — security: public
  var presetKey: String?                        // nil when custom — security: public
  var stagePhaseRaw: String                     // StagePhase — R-2.1.1
  var stageFractionMin: Double                  // 0.0...1.0
  var stageFractionMax: Double                  // 0.0...1.0, > min
  var heightMinMeters: Double?                  // nil = unconstrained
  var heightMaxMeters: Double?                  // nil = unconstrained
  var gustComfortKnots: Double                  // 0...60 — R-2.2.1
  var gustCutoffKnots: Double                   // > comfort, <= 80 — R-2.2.2 hard cutoff
  var preferredBearingDegrees: Double?          // 0...359, nil = any
  var bearingArcDegrees: Double                 // 0...180, default 45
  var cloudMaxPercent: Double                   // 0...100, default 100
  var lightPreferenceRaw: String                // LightPreference
  var isCustom: Bool                            // Pro gate — R-4.1.1
  @Relationship(deleteRule: .nullify) var spot: Spot?
}

@Model
final class TideWindow: Identifiable {
  @Attribute(.unique) var id: UUID              // PK — security: public
  var startAt: Date                             // UTC — security: public
  var endAt: Date                               // UTC, > startAt
  var midHeightMeters: Double                   // R-2.1.1 step 6
  var score: Int                                // 0...100 — R-2.2.1
  var verdictRaw: String                        // Verdict — R-2.2.2
  var confidenceRaw: String                     // WindowConfidence — R-2.2.3 / R-2.5.2
  var statusRaw: String                         // WindowStatus — see 9.2
  var tideFactor: Double                        // 0.0...1.0
  var windFactor: Double                        // 0.0...1.0
  var conditionFactor: Double                   // 0.0...1.0
  var rationale: String                         // generated, <= 90 chars, localized
  var scoredAt: Date

  @Relationship(deleteRule: .nullify) var spot: Spot?
  @Relationship(deleteRule: .cascade, inverse: \ForecastSample.window) var samples: [ForecastSample] = []
  @Relationship(deleteRule: .cascade, inverse: \WindowOutcome.window) var outcome: WindowOutcome?
}

@Model
final class ForecastSample: Identifiable {
  @Attribute(.unique) var id: UUID              // PK — security: public
  var validAt: Date                             // UTC — security: public
  var windSpeedMps: Double                      // security: public
  var windGustMps: Double?                      // nullable — MET Norway omits at some steps
  var windFromDegrees: Double                   // 0...359
  var cloudAreaFractionPercent: Double          // 0...100
  var airTemperatureCelsius: Double?
  var expiresAt: Date                           // from HTTP Expires — R-2.5.1
  var fetchedAt: Date                           // R-2.5.2
  @Relationship(deleteRule: .nullify) var window: TideWindow?
}

@Model
final class AccessPoint: Identifiable {
  @Attribute(.unique) var id: String            // "node/123456" — OSM element identity
  var kindRaw: String                           // AccessKind
  var name: String?                             // many OSM elements are unnamed
  @Attribute(.allowsCloudEncryption) var latitude: Double   // co-located with a private spot
  @Attribute(.allowsCloudEncryption) var longitude: Double
  var distanceMeters: Double
  var attribution: String                       // "© OpenStreetMap contributors, ODbL" — R-4.2.1
  var fetchedAt: Date
  @Relationship(deleteRule: .nullify) var spot: Spot?

  // NEVER LOG: latitude+longitude
}

@Model
final class WindowOutcome: Identifiable {
  @Attribute(.unique) var id: UUID
  var respondedAt: Date
  var attended: Bool
  var assessmentRaw: String?                    // Assessment, nil if not attended
  var scoreAtArm: Int                           // immutable snapshot for calibration
  @Relationship(deleteRule: .nullify) var window: TideWindow?
}

@Model
final class UserSettings: Identifiable {
  @Attribute(.unique) var id: UUID              // single row
  var unitSystemRaw: String                     // UnitSystem
  var armLeadMinutes: Int                       // 0...180, default 60 — R-3.1.1
  var horizonDays: Int                          // 7 (free) ... 3650 (pro) — R-4.1.2
  var hasCompletedOnboarding: Bool
  var analyticsOptIn: Bool                      // default false — opt-in, never opt-out
  var lastEntitlementCheck: Date
}
```

### 10.2 KeychainKey Enum

> ⚠️ Every Keychain access MUST use a `KeychainKey` case. Raw string literals = FORBIDDEN throughout the codebase. **Note:** none of the three data services uses an API key — all are key-free — so the Keychain here protects entitlement state and experiment assignment, not credentials.

```swift
enum KeychainKey: String {
  case cachedEntitlement     = "com.tidewindow.entitlement"       // "free" | "pro" + expiry
  case entitlementCheckedAt  = "com.tidewindow.entitlementCheckedAt"
  case experimentAssignments = "com.tidewindow.experiments"       // survives reinstall — S21.3
  case installIdentifier     = "com.tidewindow.installId"         // rotating, non-advertising
  // Add ALL keys here — NEVER use raw strings elsewhere
}
```
