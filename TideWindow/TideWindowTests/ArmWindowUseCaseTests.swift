//
//  ArmWindowUseCaseTests.swift
//  TideWindowTests
//
//  E03-F01 AC3 (BOUNDARY) · R-3.1.1 (UT-301) · R-3.1.2 (UT-302).
//
//  The eight-hour cap is HIG-01, and the system REJECTS a request that violates
//  it — so an unclamped window fails to arm at the exact moment the user
//  committed to it. Keeping the arithmetic pure is what makes that testable
//  without a device, an entitlement or a widget extension.
//

import Foundation
import Testing
@testable import TideWindow

@Suite("Arming arithmetic — R-3.1.1 · R-3.1.2")
struct ArmWindowUseCaseTests {

    private let now = Date(timeIntervalSince1970: 1_786_000_000)


    private func window(
        startsInHours: Double, lastsHours: Double, status: WindowStatus = .scored
    ) -> TideWindow {
        let start = now.addingTimeInterval(startsInHours * 3600)
        return TideWindow(
            id: UUID(), spotId: UUID(),
            startAt: start, endAt: start.addingTimeInterval(lastsHours * 3600),
            midHeightMeters: 1, score: 82, verdict: .go, confidence: .full,
            status: status, tideFactor: 1, windFactor: 1, conditionFactor: 1,
            rationale: "", scoredAt: now
        )
    }

    // MARK: - AC3 BOUNDARY, stated verbatim in the AC

    /// "Given `armLeadMinutes = 180` and a window lasting 6 hours (total 9 h >
    /// the 8 h HIG-01 cap), When the user arms it, Then `activityStart` is set
    /// to `endAt − 8 h` so the Activity lifetime is exactly 8 h."
    @Test("A 9-hour request is clamped to exactly 8 hours from the end")
    func nineHourRequestIsClampedToEight() {
        let w = window(startsInHours: 3, lastsHours: 6)
        let activity = ArmWindowUseCase.activityWindow(for: w, armLeadMinutes: 180, now: now)

        #expect(activity.duration == ArmWindowUseCase.maximumActivityDuration)
        #expect(activity.start == w.endAt.addingTimeInterval(-8 * 3600))
        #expect(activity.end == w.endAt)
        #expect(activity.wasClampedByEightHourCap == true)
    }

    /// AC3's copy: "the app shows a `.footnote` 'Live Activity starts 5 hours
    /// before the window'". Five, not the three the user configured — so the
    /// number has to be DERIVED from the clamped start, not read back from
    /// settings. Reporting 180 minutes here would be the app telling the user
    /// they have three hours of warning when they have five.
    @Test("The reported lead comes from the clamped start, not from settings")
    func reportedLeadReflectsTheClamp() {
        let w = window(startsInHours: 3, lastsHours: 6)
        let activity = ArmWindowUseCase.activityWindow(for: w, armLeadMinutes: 180, now: now)

        let lead = ArmWindowUseCase.actualLeadMinutes(activity, window: w)
        #expect(lead == 120, "8 h cap − 6 h window = 2 h of lead, not the 3 h requested")
        #expect(lead != 180)
    }

    @Test("A request inside the cap is left exactly as asked")
    func requestInsideTheCapIsUntouched() {
        let w = window(startsInHours: 3, lastsHours: 2)
        let activity = ArmWindowUseCase.activityWindow(for: w, armLeadMinutes: 60, now: now)

        #expect(activity.start == w.startAt.addingTimeInterval(-3600))
        #expect(activity.wasClampedByEightHourCap == false)
        #expect(activity.duration == 3 * 3600)
    }

    /// Exactly 8 h is INSIDE the cap — R-3.1.2 says "never exceeds", and
    /// clamping at equality would shave a second off a legal request.
    @Test("Exactly eight hours is not clamped")
    func exactlyEightHoursIsAllowed() {
        let w = window(startsInHours: 2, lastsHours: 6)
        let activity = ArmWindowUseCase.activityWindow(for: w, armLeadMinutes: 120, now: now)

        #expect(activity.duration == ArmWindowUseCase.maximumActivityDuration)
        #expect(activity.wasClampedByEightHourCap == false)
    }

    /// The `max(now, …)` half of the formula, which matters as much as the cap:
    /// a lead longer than the time remaining would request an Activity that
    /// began in the past, and the system rejects that.
    @Test("A lead longer than the time remaining starts now, not in the past")
    func leadLongerThanRemainingStartsNow() {
        let w = window(startsInHours: 0.5, lastsHours: 2)
        let activity = ArmWindowUseCase.activityWindow(for: w, armLeadMinutes: 180, now: now)

        #expect(activity.start == now)
        #expect(activity.start >= now, "an Activity may never start in the past")
    }

    /// R-3.1.2: `staleDate = endAt + 15 min`, so a force-quit renders the stale
    /// presentation instead of a countdown that is quietly wrong.
    @Test("staleDate is 15 minutes past the window end")
    func staleDateIsFifteenMinutesPastEnd() {
        let w = window(startsInHours: 3, lastsHours: 2)
        let activity = ArmWindowUseCase.activityWindow(for: w, armLeadMinutes: 60, now: now)

        #expect(activity.staleDate == w.endAt.addingTimeInterval(15 * 60))
        #expect(ArmWindowUseCase.dismissalTail == 15 * 60)
    }

    // MARK: - R-3.1.1 preconditions

    @Test("A free user cannot arm")
    func freeUserIsRefused() {
        let refusal = ArmWindowUseCase.refusal(
            armingInto: window(startsInHours: 2, lastsHours: 2),
            entitlement: .free, existingArmed: nil, existingArmedSpotName: nil, now: now
        )
        #expect(refusal == .notEntitled)
        #expect(refusal?.error == .entitlementRequired(feature: "liveActivity"))
    }

    /// R-3.1.1's exception path. The refusal CARRIES the other spot's name,
    /// because AC4's dialog offers "Keep [spot A]" — a nameless refusal cannot
    /// render that choice.
    @Test("A second window is refused, and the refusal names the first spot")
    func secondWindowIsRefusedByName() {
        let armed = window(startsInHours: 1, lastsHours: 2, status: .armed)
        let refusal = ArmWindowUseCase.refusal(
            armingInto: window(startsInHours: 4, lastsHours: 2),
            entitlement: .pro, existingArmed: armed,
            existingArmedSpotName: "Bodega Head North Jetty", now: now
        )
        #expect(refusal == .alreadyArmed(spotName: "Bodega Head North Jetty"))
    }

    /// Re-arming the window that is ALREADY armed is not a conflict with itself.
    @Test("Re-arming the same window is not refused")
    func rearmingTheSameWindowIsAllowed() {
        let w = window(startsInHours: 2, lastsHours: 2, status: .armed)
        let refusal = ArmWindowUseCase.refusal(
            armingInto: w, entitlement: .pro,
            existingArmed: w, existingArmedSpotName: "Same", now: now
        )
        #expect(refusal == nil)
    }

    @Test("A window that has already ended cannot be armed")
    func endedWindowIsRefused() {
        let refusal = ArmWindowUseCase.refusal(
            armingInto: window(startsInHours: -5, lastsHours: 2),
            entitlement: .pro, existingArmed: nil, existingArmedSpotName: nil, now: now
        )
        #expect(refusal == .windowAlreadyEnded)
    }

    /// AC6, and the reason `areActivitiesEnabled` is deliberately absent from
    /// the precondition set: a user who has switched Live Activities off must
    /// STILL be able to arm. The lead notification is the part they actually
    /// depend on, and refusing the arm would take it away over a preference.
    @Test("Live Activities being disabled is not a precondition of arming")
    func activitiesDisabledDoesNotBlockArming() {
        let refusal = ArmWindowUseCase.refusal(
            armingInto: window(startsInHours: 2, lastsHours: 2),
            entitlement: .pro, existingArmed: nil, existingArmedSpotName: nil, now: now
        )
        #expect(refusal == nil, "AC6: the arm succeeds; the Activity is what degrades")
    }
}

@Suite("Notification scope — R-3.2.1 (AP-06)")
struct NotificationScopeTests {

    /// E03-F03 moved the copy into `LeadNotificationContent` so AC3 and AC5
    /// could be asserted, which changed this signature.
    static func lead(spotName: String) -> LeadNotification {
        LeadNotification(
            title: "Opens in 30 min · \(spotName)",
            body: "Score 82 · Falling tide, gust 9 kt from NW",
            windowId: UUID(), spotId: UUID()
        )
    }

    private let now = Date(timeIntervalSince1970: 1_786_000_000)

    /// R-3.2.1's post-condition: "at most 1 request at any time". Scheduling
    /// REPLACES rather than adds, so the bound holds by construction — a second
    /// arm cannot leave the first window's alert pending.
    @Test("Scheduling twice leaves exactly one pending request")
    func schedulingReplacesRatherThanAccumulates() async throws {
        let scheduler = MockNotificationScheduler(authorized: true)

        try await scheduler.scheduleLeadOnly(
            Self.lead(spotName: "Alpha"), fireAt: now.addingTimeInterval(3600)
        )
        try await scheduler.scheduleLeadOnly(
            Self.lead(spotName: "Bravo"), fireAt: now.addingTimeInterval(7200)
        )

        #expect(await scheduler.pendingRequestCount() == 1)
        // The SECOND one survives — the first window's alert must not outlive
        // being replaced.
        #expect(await scheduler.scheduled.first?.notification.title.contains("Bravo") == true)
    }

    @Test("Disarming cancels the lead notification")
    func disarmCancelsTheLead() async throws {
        let scheduler = MockNotificationScheduler(authorized: true)
        try await scheduler.scheduleLeadOnly(
            Self.lead(spotName: "Alpha"), fireAt: now.addingTimeInterval(3600)
        )

        await scheduler.cancelLead()

        #expect(await scheduler.pendingRequestCount() == 0)
    }

    /// AC5: authorization is requested inside the arm flow and nowhere else.
    /// A scheduler that has never been asked has never prompted.
    @Test("Nothing requests authorization until something asks")
    func authorizationIsNotRequestedSpontaneously() async {
        let scheduler = MockNotificationScheduler()
        #expect(await scheduler.authorizationRequestCount == 0)
        #expect(await scheduler.isAuthorized == false)
    }

    /// A denial must not be an error: AC5 says "a denial still arms the window
    /// and still starts the Live Activity, and the app never re-prompts".
    @Test("A denied request returns false rather than throwing")
    func denialIsNotAnError() async {
        let scheduler = MockNotificationScheduler(grantOnRequest: false)
        #expect(await scheduler.requestAuthorization() == false)
        #expect(await scheduler.isAuthorized == false)
    }

    /// R-3.2.1's post-condition, asserted against the SOURCE rather than against
    /// a list this test controls.
    ///
    /// A first draft of this test compared a hand-written Set of method names to
    /// itself — it could not fail, which is the exact defect this project keeps
    /// finding in the framework's own gates. "Exactly one scheduling entry
    /// point" is a property of the protocol declaration, so the declaration is
    /// what gets read. Adding a second `schedule…` requirement fails this.
    @Test("The protocol declares exactly one scheduling entry point")
    func onlyOneSchedulingEntryPointExists() throws {
        let source = try #require(Self.repositoryProtocolsSource())
        let body = try #require(
            source.components(separatedBy: "protocol NotificationScheduling: Sendable {")
                .dropFirst().first?
                .components(separatedBy: "\n}").first
        )

        let schedulingFuncs = body
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { $0.hasPrefix("func schedule") }

        #expect(
            schedulingFuncs.count == 1,
            "R-3.2.1 permits ONE notification; §7.2 calls a second a P0 defect. Found: \(schedulingFuncs)"
        )
        #expect(schedulingFuncs.first?.contains("scheduleLeadOnly") == true)
        #expect(NotificationCategory.windowLead == "WINDOW_LEAD")
    }

    /// The protocol source, located relative to this test file so it does not
    /// depend on the working directory the test runner happens to use.
    static func repositoryProtocolsSource(file: StaticString = #filePath) -> String? {
        let testFile = URL(fileURLWithPath: "\(file)")
        let root = testFile.deletingLastPathComponent().deletingLastPathComponent()
        let target = root
            .appendingPathComponent("TideWindow/Domain/Repositories/RepositoryProtocols.swift")
        return try? String(contentsOf: target, encoding: .utf8)
    }
}
