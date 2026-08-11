# NFR & Security — TideWindow
> Slice of PROJECT_CONTEXT.md | Read when running quality gates, security/perf/accessibility audits
> Source: PRD §19 (Accessibility Specification), §20 (Non-Functional Requirements incl. 20.2 Security & Privacy, 20.3 Network Security, 20.4 Privacy Manifest)

## Section 20 — NON-FUNCTIONAL REQUIREMENTS

> Gate G-01: every NFR has a number + device model + measurement tool. Gate G-06: every PII field and network call has an entry in 20.2 + 20.3.

### 20.1 Performance

| Metric | Target | Measurement Tool |
|---|---|---|
| Cold launch to first paint of the ranked list (from cache) | < 400 ms on iPhone 12 (iOS 17.0) | Instruments Time Profiler — pre-main + post-main |
| Hot launch (background → foreground) | < 200 ms on iPhone 12 | Instruments Timeline |
| Ranked list scroll frame rate, 400 windows | ≥ 60 fps sustained on iPhone 12; ≥ 120 fps on iPhone 15 Pro (ProMotion) | Instruments Core Animation |
| Tide curve render + scrub, 288 six-minute points | ≥ 60 fps sustained during drag on iPhone 12 | Instruments Core Animation, Canvas draw time < 8 ms/frame |
| Scoring 9 spots × 40 windows (pure computation, no I/O) | < 120 ms on iPhone 12 | Swift Testing benchmark + Instruments Time Profiler |
| Rule Editor live preview recompute (20 windows) | < 100 ms on iPhone 12 per threshold change | Instruments Time Profiler |
| Refresh fan-out wall clock (9 spots, warm cache) | < 2.0 s typical; **hard deadline 6.0 s** (R-2.4.1) on normal 4G | Instruments + `signpost` around the TaskGroup |
| CO-OPS request P95 | < 1200 ms on normal 4G | `URLSession` metrics + Charles Proxy |
| MET Norway request P95 | < 900 ms on normal 4G | `URLSession` metrics + Charles Proxy |
| Overpass request P95 | < 4000 ms (public instances are slow and this is off the critical path) | `URLSession` metrics |
| Memory ceiling, 9 spots × 10-year horizon | < 150 MB on iPhone 12 during peak use | Instruments Allocations |
| Widget timeline generation (96 entries) | < 300 ms, well inside the WidgetKit budget | Instruments on the widget extension target |
| Live Activity content update | < 16 ms per update on iPhone 15 Pro | Instruments on the widget extension target |
| Crash rate | < 0.1% of sessions (7-day rolling) | Xcode Organizer (MetricKit) |
| Battery drain, Live Activity running 2 h in background | < 3% on iPhone 12 | Instruments Energy Log |
| On-device store size, 9 spots, 30-day retention | < 25 MB | `URL.resourceValues` on the store file + Instruments |

### 20.2 Security & Privacy Contract

> ⚠️ Gate G-06: every field classified PII / Credential / Financial has an entry here. Compliance target: OWASP MASVS L1. **This app has no user account, no server, and no API keys** — all three data services are key-free — so the security surface is precise location and entitlement state.

| Field / Data | Classification | Storage Method | Logging Policy / Clear on Logout |
|---|---|---|---|
| `Spot.latitude` / `Spot.longitude` | **Sensitive (precise location, user-designated)** | SwiftData `.allowsCloudEncryption`, private CloudKit database | **NEVER LOG.** Not indexed in Spotlight. Not included in analytics events at any precision. No logout exists; deleted with the spot |
| `Spot.forecastLatitude` / `forecastLongitude` | Sensitive (location, 4 dp ≈ 11 m) | SwiftData `.allowsCloudEncryption` | `OSLog .private` only, and only inside the forecast repository's diagnostic path |
| `Spot.name` | PII-adjacent (a user-chosen place name can be identifying in combination) | SwiftData, not encrypted | `OSLog .private`. **NEVER LOG together with coordinates** |
| `AccessPoint.latitude` / `longitude` | Sensitive (co-located with a private spot) | SwiftData `.allowsCloudEncryption` | NEVER LOG |
| `KeychainKey.cachedEntitlement` | Credential-adjacent (entitlement state) | Keychain, `kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly` | NEVER LOG the value; log only "entitlement resolved" |
| `KeychainKey.experimentAssignments` | Pseudonymous | Keychain, same accessibility class — must survive reinstall or the experiment is invalid | Safe to log the variant name, never the install identifier alongside it |
| `KeychainKey.installIdentifier` | Pseudonymous identifier | Keychain, rotates on explicit user request in Settings | NEVER LOG together with any coordinate or spot name |
| Station ID, station name, station coordinates | Public (published NOAA data) | SwiftData, not encrypted | Safe to log |
| Tide extremes, forecast samples | Public (published scientific data) | SwiftData, not encrypted | Safe to log |
| `WindowOutcome` | Behavioural, user-authored | SwiftData, private CloudKit | Aggregate only in analytics (`attended`, `assessment`); never joined to a spot identifier in an outbound event |
| Payment details | Financial PII | **NEVER STORED** — handled entirely by StoreKit 2 / App Store | NEVER LOG. No receipt server exists in V1 |

> Classification: Credential | PII | Financial PII | Sensitive (health/location) | Public
>
> **Additional controls:** `AppLogger` accepts coordinates only as `OSLogPrivacy.private` — the API makes the unsafe call impossible to write. Analytics events carry no coordinate at any precision and no spot name; spots are referenced by a per-install pseudonymous index (0, 1, 2…), not by UUID. Settings exposes "Delete all data", which removes the SwiftData store, the CloudKit private zone, all Keychain items and the Spotlight index in one action.

### 20.3 Network Security

| Endpoint / Base URL | Auth | Cert Pinning | Timeout / Cache Policy |
|---|---|---|---|
| `https://api.tidesandcurrents.noaa.gov/api/prod/datagetter` | None (key-free public API). `application=TideWindow_iOS` sent on every request, as CO-OPS expects for client identification in its logs | No pinning — a US Government public data endpoint with no credential to protect; pinning would create an availability risk with no confidentiality gain | connect: 6 s / request: 4 s (per R-2.4.1) / cache: `.useProtocolCachePolicy`; predictions additionally cached in SwiftData for 7 days. **Minimum 250 ms spacing between successive CO-OPS calls** (CO-OPS explicitly asks clients to space out load and may throttle) |
| `https://api.tidesandcurrents.noaa.gov/mdapi/prod/webapi/stations.json` | None | No pinning | connect: 6 s / request: 10 s / cache: 30 days. Called at most monthly to refresh the bundled index |
| `https://api.met.no/weatherapi/locationforecast/2.0/compact` | None (key-free), **but a unique identifying `User-Agent` containing contact information is MANDATORY** — a missing or generic User-Agent returns HTTP 403, and fake or random identification strings are a TOS breach that can result in a permanent ban | No pinning | connect: 6 s / request: 4 s / cache: **honour the `Expires` header exactly**; revalidate with `If-Modified-Since` from the prior `Last-Modified`; default 1800 s when `Expires` is absent (R-2.5.1). Coordinates truncated to **max 4 decimals** — 5+ decimals returns 403 (R-1.1.2) |
| `https://overpass-api.de/api/interpreter` | None | No pinning | connect: 6 s / request: 20 s / cache: 90 days in SwiftData. Public instances apply per-IP slot-based load shedding with a broad fair-use guideline of roughly 10,000 requests and 1 GB per day per client; our per-user volume is ~1 request per new spot plus a 90-day refresh, so we sit far below it. On a runtime rate-limit error, back off 60 s and degrade to the cached set (ERR-OSM-001) |
| StoreKit 2 | Apple-managed | N/A | System-managed |
| CloudKit (private database) | Apple ID, system-managed | N/A | System-managed |

> TLS 1.2+ enforced by App Transport Security. `NSAllowsArbitraryLoads = false` with **no exceptions**. All four third-party hosts are HTTPS-only.
>
> **The `User-Agent` string is a compliance artifact, not a cosmetic header.** It is constructed once in `MetNoForecastRepository` as `TideWindow/{version} ({support contact URL})` and is covered by a unit test asserting it is non-empty, contains a contact token, and is not a system default. This test is a release blocker.

### 20.4 Privacy Manifest (PrivacyInfo.xcprivacy)

| API Category | APIs Used / Purpose |
|---|---|
| `NSPrivacyAccessedAPITypes` | `NSPrivacyAccessedAPICategoryUserDefaults` — reason `CA92.1` (access only to app's own defaults) │ `NSPrivacyAccessedAPICategoryFileTimestamp` — reason `C617.1` (display file timestamps to the user: cache fetch times shown in the UI) │ `NSPrivacyAccessedAPICategorySystemBootTime` — reason `35F9.1` (measure elapsed time for the refresh deadline). **No DiskSpace API is used** |
| `NSPrivacyCollectedDataTypes` | `NSPrivacyCollectedDataTypeProductInteraction` — linked to user: **NO**, used for tracking: **NO**, purposes: `Analytics`, `AppFunctionality`. Collected only when `UserSettings.analyticsOptIn == true` (opt-in, default off) │ `NSPrivacyCollectedDataTypeCrashData` — via MetricKit / Xcode Organizer, linked: NO, tracking: NO, purpose: `AppFunctionality`. **`NSPrivacyCollectedDataTypePreciseLocation` is NOT declared** because spot coordinates never leave the device except into the user's own private CloudKit database, which is not collection by the developer |
| `NSPrivacyTrackingUsage` | `false` — no tracking, no ATT prompt, no advertising identifier, no third-party SDK. `NSPrivacyTrackingDomains` is therefore empty |
| Third-party SDK manifests | None — V1 ships zero third-party SDKs, which is a deliberate decision to keep this manifest short and truthful (Section 8, Crash Reporting row) |

### 20.5 Scalability & Reliability

| Metric | Target | Implementation Strategy |
|---|---|---|
| Concurrent users | Unbounded — there is no first-party server. The scaling constraint is aggregate load on three third-party services, not our own infrastructure | Per-user request budget enforced client-side: ≤ 30 MET Norway requests/day (R-2.5.1 caching), ≤ 20 CO-OPS requests/day at 250 ms spacing, ≤ 1 Overpass request per new spot. At 10,000 daily active users this is ~300k MET Norway requests/day, which is a scale that warrants proactive contact with MET Norway — logged as RK-10 |
| Data volume per user | < 25 MB with 9 spots and 30-day retention | R-4.2.2 purge on launch; `#Predicate` fetch limits; the ranked list never fetches beyond the horizon |
| Offline capability | **Read-only full function** — every scored window derived from cache remains visible and interactive; arming works offline; only fresh data requires network | SwiftData local cache is the source of truth for rendering; the network layer only refreshes it |
| Third-party SLA | **None available from any of the three services.** All three are free public services with no uptime guarantee | Each has an explicit degradation path: CO-OPS down → cached extremes, up to 7 days (ERR-TID-001). MET Norway down → tide-only scoring, verdict capped at MARGINAL (R-2.2.3). Overpass down → access points section only (ERR-OSM-001). No single failure blanks the app |
| Retry strategy | 3 attempts, exponential backoff 2^n seconds, jittered, only for idempotent GETs | Never retries a 403 from MET Norway — a 403 means our request was non-compliant and retrying it identically is both futile and a TOS-relevant behaviour |

### 20.6 Localization & i18n

| Category | Specification |
|---|---|
| Languages V1 | `en-US` only. Pseudo-locale and `ar` RTL testing are performed despite no Arabic translation shipping, because layout mirroring is a P0 AC (RTL_LAYOUT) and must be correct before the first translation lands |
| String Catalog | `String(localized:)` everywhere; no literal strings in Views. `.xcstrings` auto export/import |
| RTL Support | `@Environment(\.layoutDirection)`. Every stack uses leading/trailing, never left/right. Symbols that indicate direction use `.flipsForRightToLeftLayoutDirection`. **Deliberate exceptions, documented so a reviewer does not flag them as bugs:** the map does not mirror (geographic), the tide curve's time axis does not mirror (chart convention, with the axis explicitly labelled), and the compass arc control does not mirror (bearings are geographic) |
| Units & measurement | `Measurement<UnitLength>` and `Measurement<UnitSpeed>` with `.formatted(.measurement(width: .abbreviated))`. Canonical storage is metres and m/s; display follows `UserSettings.unitSystem`, which defaults from `Locale.current.measurementSystem`. Wind is displayed in knots for both systems, because knots is the vernacular of the domain — this is a deliberate departure from the locale default and is stated in Settings |
| Date/Number Format | `.formatted()` with locale-aware `FormatStyle`. Times displayed in the **station's** time zone, not the device's, with the zone abbreviation shown whenever it differs from the device zone. `DateFormatter` is not used directly anywhere |
| String Freeze Date | 2026-09-25 (Phase 6 exit) — after this date no new user-facing string may be added without a translation plan |


## Section 19 — ACCESSIBILITY SPECIFICATION

> Gate G-12: VoiceOver order table correct per screen. 0 traps. Contrast ≥ 4.5:1. "Disabled" ≠ reduced motion. Audit on a physical device.

### 19.1 VoiceOver Reading Order

| Screen | VoiceOver Order (per element) | Label (exact text) | Trait |
|---|---|---|---|
| Windows | 1. Nav title / 2. Offline or stale banner (if present) / 3. Day header / 4. Window row (combined) / 5. …repeat rows / 6. Refresh hint | 1. "Windows" / 2. "Offline. Showing your last saved windows." / 3. "Thursday 6 August" / 4. "Cove B, go, score 82 of 100, 4:10 PM to 6:40 PM, falling tide, gust 9 knots from northwest" / 6. "Pull down to refresh" | 1. `.header` / 2. `.staticText` + announcement on appear / 3. `.header` / 4. `.button` |
| Spot Detail | 1. Nav title / 2. Station chip / 3. Verdict summary / 4. Tide chart / 5. Scrub readout / 6. Factor breakdown link / 7. Access points section / 8. Arm button / 9. Attribution | 1. "[Spot name]" / 2. "Station Point Bonita, 9414815, 4.1 kilometres" / 3. "Go, score 82 of 100" / 4. "Tide curve, 4:10 PM to 6:40 PM window" / 5. "1.2 metres above M L L W, predicted, at 4:10 PM" / 6. "Score breakdown" / 7. "Access points, 3 items" / 8. "Arm Window" / 9. "Data sources" | 1. `.header` / 2. `.button` / 3. `.staticText` / 4. chart descriptor (Audio Graph rotor) / 5. `.staticText` `.updatesFrequently` / 6. `.button` / 7. `.header` / 8. `.button` / 9. `.button` |
| Add Spot step 1 | 1. Nav title / 2. Cancel / 3. Step indicator / 4. Name field / 5. Search field / 6. Map / 7. Use my location (if permitted) / 8. Next | 1. "New Spot" / 2. "Cancel" / 3. "Step 1 of 3" / 4. "Spot name" / 5. "Search for a place" / 6. "Map. Pin at [latitude], [longitude]" / 7. "Use my location" / 8. "Next" | 1. `.header` / 2. `.button` / 3. `.staticText` / 4–5. text field / 6. `.allowsDirectInteraction` with a "Move pin" custom action / 7–8. `.button` |
| Station Picker | 1. Nav title / 2. Station rows in ascending distance / 3. "Why this matters" footnote | 1. "Choose Station" / 2. "Point Bonita, 9414815, 4.1 kilometres, harmonic station, selected" / 3. "Tide predictions come from this station, not from your pin." | 1. `.header` / 2. `.button` + `.isSelected` / 3. `.staticText` |
| Rule Editor | 1. Cancel / 2. Rule name / 3. Preview summary / 4. Stage control / 5. Gust comfort stepper / 6. Gust cutoff stepper / 7. "More conditions" disclosure / 8. Save | 2. "Rule name" / 3. "12 of the next 20 windows pass" / 4. "Tide stage, falling" / 5. "Comfortable gust limit" / 6. "Gust cutoff" / 7. "More conditions" / 8. "Save" | 4. `.button` / 5–6. `.adjustable` with mandatory `accessibilityValue` "[N] knots" / 7. `.button` + `.isExpanded` / 8. `.button` |
| Paywall | 1. Close / 2. Context headline / 3. Plan picker / 4. Price and terms / 5. Start trial / 6. Restore / 7. Privacy and Terms links | 1. "Close" / 2. "Custom rules are part of TideWindow Pro" / 3. "Billing period, annual" / 4. "39 dollars 99 per year after a 7-day free trial" / 5. "Start 7-day free trial" / 6. "Restore Purchases" | 1,5,6. `.button` / 3. `.adjustable` / 4. `.staticText` |
| Live Activity (Lock Screen) | 1. Combined element | "TideWindow. Cove B opens in 42 minutes. Score 82 of 100. Gust 9 knots from northwest." | `.staticText` `.updatesFrequently` — no button traits, matching HIG-03 |
| Settings | 1. Nav title / 2. Units / 3. Arm lead time / 4. Horizon / 5. Subscription / 6. Data Sources / 7. Analytics opt-in | 2. "Units, imperial" / 3. "Alert lead time, 60 minutes" / 4. "Planning horizon, 7 days" / 7. "Share anonymous usage data, off" | 2–4. `.button` / 7. `.switch` with `accessibilityValue` |

> **Focus-trap audit:** no screen in this app disables `.accessibilityHidden` on a container while presenting a modal; every sheet is dismissible by the VoiceOver escape gesture, including the paywall. The onboarding `fullScreenCover` is the only non-swipe-dismissible surface and exposes "Skip for now" on step 1 as its escape.

### 19.2 Dynamic Type

| Rule | Specification |
|---|---|
| Text styles | SwiftUI TextStyles only, `.largeTitle` → `.caption2`. No hardcoded sizes. Every screen tested at xSmall and AX5. |
| Layout reflow | At `.accessibilityMedium` and above: `WindowRow` reflows from a single 64pt row to a two-line stacked layout with the `ScoreBar` moving below the spot name; the Windows day headers stop being sticky; the Rule Editor's side-by-side steppers stack vertically; the tide curve keeps its height and drops axis labels rather than shrinking type. |
| Min size | `minimumScaleFactor(0.75)` permitted ONLY on the tab bar labels and the nav title, where truncation is worse than scaling. Never on a numeral. |
| lineLimit | `lineLimit(nil)` for rationale strings and all body content. `lineLimit(1)` only on tab bar labels and nav titles. |
| Fixed heights | FORBIDDEN on any container holding text. `rowHeight: 64pt` from Section 15.3 is a **minimum**, expressed as `.frame(minHeight: 64)`, never `.frame(height: 64)`. |

### 19.3 Color Contrast Ratios

| Element | Normal Contrast | Disabled Contrast | Verification Tool |
|---|---|---|---|
| Body text on background | ≥ 4.5:1 (WCAG AA) — measured 16.9:1 Light / 16.2:1 Dark | 3.0:1 minimum via `.opacity(0.38)` + `.allowsHitTesting(false)` | Xcode Accessibility Inspector |
| Secondary text (units, datum, timestamps) | ≥ 4.5:1 — measured 5.1:1 Light / 8.4:1 Dark | N/A | Xcode Accessibility Inspector |
| Headline / large text (≥ 18pt) | ≥ 3.0:1 | N/A | Contrast Analyser |
| `ScoreBar` accent fill against `colorSurface` | ≥ 3.0:1 (non-text UI component) | 30% opacity for `.skip` rows — permitted because the verdict is ALSO carried by weight, position and symbol (AP-01), so opacity is never the sole channel | Xcode Accessibility Inspector |
| `colorWarning` partial badge outline on `colorSurface` | ≥ 3.0:1 | N/A | Manual review |
| Error state text | ≥ 4.5:1 | N/A | Xcode Accessibility Inspector |
| Tide curve stroke on `colorBackground` | ≥ 3.0:1 | N/A | Manual review — the curve is meaningful, not decorative |

> **No state in this app is conveyed by colour alone.** Verdict = bar length + weight + position + symbol. Staleness = badge text + timestamp, not a tint. Selected tab = `.fill` symbol variant + tint. Armed = `bolt.horizontal.fill` symbol + pinned position + label.

### 19.4 Reduce Motion

| Rule | Enforcement |
|---|---|
| Global env | `@Environment(\.accessibilityReduceMotion)` injected into every View using a spring or keyframe. Never checked inline inside a subview. |
| Fallback | Every preset has a named alternative: `screenEnter`/`screenExit` → opacity crossfade at `AppDuration.fast`. `listItemAppear` → all rows appear simultaneously at t=0. `buttonPress` → opacity 1.0→0.85→1.0. `successBounce` → label crossfade, no scale. `verdictReveal` → bar set to final width instantly. `windowBandFill` → band renders at its correct current fraction, updating in discrete one-minute steps rather than continuously. `skeletonShimmer` → static `colorSkeleton` fill, no loop. `errorShake` → `colorWarning` border appears at `AppDuration.fast` with no translation. |
| ❌ FORBIDDEN | "Disabled" is NOT a reduceMotion fallback. Every animation above has a *named alternative that still communicates the state change*. Disabled means non-interactive: `.opacity(0.38)` + `.allowsHitTesting(false)`, never a transparency trick to fake it. |
| Also honoured | `@Environment(\.accessibilityDimFlashingLights)` — the Window Band's fill never pulses or flashes under any setting; it only advances. |

### 19.5 Voice Control Labels

| Rule | Spec |
|---|---|
| Unique action labels | Every actionable element on a screen has a unique `.accessibilityLabel`. On Windows, rows are labelled by spot name, so two spots may never share a name — enforced by validation in `AddSpotViewModel.save()` with copy "You already have a spot called [name]." |
| Visible label match | The visible text and the `accessibilityLabel` match for every button: "Arm Window", "Add a Spot", "Pick another station", "Loosen a rule". Where a button is icon-only (the map pin control, the close ✕), the label is the action verb, not the symbol name. |
| Image buttons | `StationChip`, `PartialBadge` and the scrub handle all carry full labels. The SF Symbol name is never used as a label. |

