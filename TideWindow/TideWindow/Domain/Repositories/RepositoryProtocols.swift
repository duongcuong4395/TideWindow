//
//  RepositoryProtocols.swift
//  TideWindow
//
//  Domain layer — interfaces ONLY. No implementations, no SwiftData, no
//  URLSession. PRD §13.2.
//
//  File-layout note: the Phase 3 template asks for one file per repository. All
//  five are here because each is under a dozen lines and they are read as a set
//  — the fan-out in R-2.4.1 touches three of them in one TaskGroup. The
//  implementations in Data/Repositories/ DO get one file each, alongside their
//  mocks, as the template intends.
//

import Foundation

// MARK: - Spots

protocol SpotRepository: Sendable {
    func fetchAll() async throws -> [Spot]
    func fetch(id: UUID) async throws -> Spot
    /// Saves the spot AND its station binding together. They are one fact: a
    /// spot whose station is written separately can be persisted bound and read
    /// back unbound, which silently destroys every prediction that follows.
    func save(_ spot: Spot, station: Station?) async throws
    func delete(id: UUID) async throws
    /// Archive rather than delete — a downgrade must never destroy user data
    /// (R-4.1.3), and archiving is reversible by design.
    func archive(id: UUID) async throws
    /// The other direction. The caller answers for the spot cap (R-4.1.1).
    func restore(id: UUID) async throws
}

// MARK: - Tide predictions (NOAA CO-OPS)

protocol TidePredictionRepository: Sendable {
    /// High/low extremes. Documented to 10 years ahead.
    func extremes(stationId: String, from: Date, to: Date) async throws -> [TideExtreme]
    /// Continuous 6-minute predictions for a detail curve. Harmonic stations
    /// only, +/- 12 h span, capped at 1 year ahead (R-1.2.1, R-4.1.2).
    func continuous(stationId: String, around: Date) async throws -> [TideExtreme]
    func refresh(stationId: String, horizonDays: Int) async throws
}

// MARK: - Forecast (National Weather Service, then MET Norway)

protocol ForecastRepository: Sendable {
    /// Implementations own the compliant `User-Agent` and the 4-decimal
    /// coordinate truncation (R-1.1.2). Both are enforced in the request
    /// builder, never at the call site, so a new caller cannot omit them.
    func samples(latitude: Double, longitude: Double, covering: DateInterval) async throws -> [ForecastSample]
    func invalidate(spotId: UUID) async
}

// MARK: - Rules

/// The user's rules, one per spot.
///
/// Separate from `SpotRepository` because the two have different lifetimes: a
/// rule is edited far more often than the spot it belongs to (E04-F01's whole
/// premise), and R-4.1.3 keeps custom rules on disk read-only through a
/// downgrade while spots are archived. Folding them together would make every
/// rule edit a spot write.
protocol RuleRepository: Sendable {
    /// - Returns: nil when the spot has no rule yet. The caller decides what a
    ///   ruleless spot means; this layer does not substitute a default, because
    ///   a silently-defaulted rule scores every window confidently and wrongly.
    func rule(forSpot spotId: UUID) async throws -> WindowRule?

    /// Every rule the user holds, keyed by spot. One query rather than N, so
    /// the R-2.4.1 fan-out does not spend its 6 s budget on the store.
    func allRules() async throws -> [UUID: WindowRule]

    func save(_ rule: WindowRule, forSpot spotId: UUID) async throws
    func delete(forSpot spotId: UUID) async throws
}

// MARK: - Live Activity and notifications

struct LaterStart: Equatable, Sendable {
    let at: Date
    /// The system insists on an alert. It says what the reminder says, silently:
    /// the reminder is the only alert this app makes (R-3.2.1).
    let alert: LeadNotification
}

/// ActivityKit, behind a protocol.
///
/// The framework is unavailable in a unit test, unusable in the simulator
/// without entitlements, and refuses requests outright when the user has
/// switched Live Activities off — so every arm-flow test would be INCONCLUSIVE
/// against the real thing. R-3.1.1's arithmetic lives in `ArmWindowUseCase` and
/// this seam covers only the parts that genuinely need the system.
protocol LiveActivityCoordinating: Sendable {
    /// AC6: FALSE is not a failure. The window still arms, the lead notification
    /// still schedules, and the user sees an informational row with "Open
    /// Settings" — the app does not treat a user preference as an error it caused.
    var areActivitiesEnabled: Bool { get async }

    /// Whether an Activity can be set to start later by itself: iOS 26.
    var canSchedule: Bool { get }

    /// Replaces one that is still waiting to start, without a moment in which
    /// neither exists.
    /// - Parameters:
    ///   - later: nil starts it now.
    ///   - scoreAtArm: FROZEN at arm time. R-3.1.1 and §22 both depend on it not
    ///     moving — a number that silently changed on the Lock Screen would
    ///     undermine the decision the user already made on it.
    ///   - datum: "MLLW", or "LWD" on the Great Lakes. R-1.2.2 and AP-05 forbid
    ///     showing a height without its datum, and that rule does not stop at
    ///     the app's process boundary — the Lock Screen shows a height.
    /// - Throws: `AppError.liveActivityUnavailable(reason:)` when the system
    ///   refuses the request. The caller keeps the window armed regardless.
    func start(
        windowId: UUID, spotName: String, activity: ActivityWindow,
        scoreAtArm: Int, datum: String,
        conditions: TideWindowActivityAttributes.ContentState, later: LaterStart?
    ) async throws

    /// True while it waits for its start time. The system ignores `update` then.
    func isScheduled(windowId: UUID) async -> Bool

    /// Whether the user has already been shown one for this window. If it is no
    /// longer there, they swiped it away.
    func wasShown(windowId: UUID, now: Date) async -> Bool

    /// What the Activity shows now. Nil when none runs for this window.
    func conditions(windowId: UUID) async -> TideWindowActivityAttributes.ContentState?

    func update(windowId: UUID, conditions: TideWindowActivityAttributes.ContentState) async

    /// R-3.1.2. `immediately` is the disarm path — no 15-minute tail, because
    /// the user has said they are not going.
    func end(windowId: UUID, immediately: Bool) async

    /// AC10: on launch, reconcile running Activities against the store. An
    /// Activity whose window no longer exists is ended `.immediate` — otherwise
    /// a force-quit leaves a countdown on the Lock Screen for a window the app
    /// has forgotten.
    func runningActivityWindowIds() async -> [UUID]
}

/// R-3.2.1. EXACTLY ONE notification category exists in this app: `WINDOW_LEAD`.
///
/// The protocol has no `schedule(anything:)` — the only method it exposes is the
/// one notification the PRD permits. §7.2 calls any additional notification type
/// a P0 defect rather than a feature request, and AP-06 explains why: the user
/// is being asked to trust an alert enough to drive 40 minutes on it, and one
/// unrequested notification permanently reclassifies this app's alerts as noise.
/// A narrow protocol is how that survives a future contributor.
protocol NotificationScheduling: Sendable {
    /// Requested ONLY at the first arm, never at launch, and only after the
    /// pre-prompt sheet (AC5).
    func requestAuthorization() async -> Bool
    var isAuthorized: Bool { get async }

    /// Fires at `startAt − armLeadMinutes`. Scheduling one cancels any previous
    /// one, so the post-condition — at most ONE pending request, ever — holds by
    /// construction rather than by discipline.
    /// Takes the fully-built content rather than the raw parts, so the copy is
    /// decided in one testable place (`LeadNotificationContent`) instead of
    /// inside a `UNMutableNotificationContent` that only a scheduled
    /// notification could reveal. AC3's "final copy, no placeholders" and AC5's
    /// "no marketing of any kind" are then assertable without the system.
    func scheduleLeadOnly(_ notification: LeadNotification, fireAt: Date) async throws

    func cancelLead() async
    func pendingRequestCount() async -> Int
}

// MARK: - Windows

/// Derived windows that must outlive the refresh that produced them.
///
/// R-2.1.1 re-derives windows from the tide extremes on every refresh, so a
/// naive implementation would insert a new row with a new UUID each time. That
/// breaks the three things this protocol exists for — deep links, armed
/// windows, and outcomes — all of which hold a window's id across time.
/// `upsert` therefore matches on the DERIVED IDENTITY (spot + start + end)
/// rather than on the UUID, and preserves the stored id and status.
protocol WindowRepository: Sendable {
    /// - Returns: the windows as stored, with ids and statuses reconciled
    ///   against what was already there.
    @discardableResult
    func upsert(_ windows: [TideWindow], forSpot spotId: UUID) async throws -> [TideWindow]

    func window(id: UUID) async throws -> TideWindow?

    /// Every stored window for a spot, soonest first.
    ///
    /// Spot Detail opens WITHOUT a focused window whenever it is reached from
    /// the Spots list rather than from a ranked row or a deep link, and showing
    /// nothing in that case would make the screen look broken on the most
    /// ordinary path into it.
    func windows(forSpot spotId: UUID) async throws -> [TideWindow]

    /// The single armed or running window, if any. R-3.1.1 allows exactly one.
    func armedWindow() async throws -> TideWindow?

    /// The window that completed last, if any has.
    func lastCompletedWindow() async throws -> TideWindow?

    /// Arming also records the score the window has at that moment.
    func setStatus(_ status: WindowStatus, forWindow windowId: UUID) async throws

    /// R-4.2.2: terminal rows older than 30 days are purged. Non-terminal rows
    /// are never purged by age — an armed window in the future is not stale.
    func purgeTerminal(olderThan cutoff: Date) async throws
}

// MARK: - Outcomes

/// The user's own record of how a window actually went — the NUMERATOR of the
/// North Star metric (windows acted on), and the input to rule refinement.
protocol OutcomeRepository: Sendable {
    /// AC9: "the prompt does not reappear for that window." A dismissal is a
    /// decision too, so what is recorded is "this window has been ASKED about",
    /// which is not the same as "an outcome was written".
    func hasResponded(windowId: UUID) async -> Bool

    /// Records that the prompt was shown and dismissed WITHOUT an answer. No
    /// `WindowOutcome` is written — the user declined to say, and inventing an
    /// `attended: false` would put a fact in the calibration set that the user
    /// never stated.
    func markDismissed(windowId: UUID) async throws

    func save(_ outcome: WindowOutcome) async throws
    func outcomes() async throws -> [WindowOutcome]
}

// MARK: - Access points (Overpass / OpenStreetMap)

protocol AccessPointRepository: Sendable {
    /// Never on the critical path: a failure here degrades one section of Spot
    /// Detail and nothing else (ERR-OSM-001).
    func points(near spot: Spot, radiusMeters: Double) async throws -> [AccessPoint]
}

// MARK: - Station index

protocol StationIndex: Sendable {
    /// Nearest stations by great-circle distance. Backed by a bundled snapshot,
    /// so binding works offline (E01-F01 AC2).
    func nearest(to latitude: Double, longitude: Double, limit: Int) async throws -> [Station]
    func station(id: String) async throws -> Station
    func refreshIndex() async throws
}
