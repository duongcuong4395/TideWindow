//
//  LeadNotificationTests.swift
//  TideWindowTests
//
//  E03-F03 AC1 · AC2 · AC3 · AC4 · AC5. R-3.2.1 · AP-06.
//

import Foundation
import Testing
import UserNotifications
@testable import TideWindow

@Suite("Lead notification — E03-F03")
struct LeadNotificationTests {

    private let now = Date(timeIntervalSince1970: 1_786_000_000)

    private func window(
        startsInMinutes: Double = 45, score: Int = 82,
        rationale: String = "Falling tide, gust 9 kt from NW"
    ) -> TideWindow {
        let start = now.addingTimeInterval(startsInMinutes * 60)
        return TideWindow(
            id: UUID(), spotId: UUID(), startAt: start,
            endAt: start.addingTimeInterval(7200),
            midHeightMeters: 1.0, score: score, verdict: .go, confidence: .full,
            status: .armed, tideFactor: 1, windFactor: 0.8, conditionFactor: 1,
            rationale: rationale, scoredAt: now
        )
    }

    // MARK: - AC3

    /// "title 'Opens in [N] min · [Spot name]', body 'Score [S] · [tide stage],
    /// gust [G] kt [direction]' — final copy, no placeholders."
    @Test("The copy matches AC3 exactly")
    func copyMatchesTheAC() {
        let subject = window(startsInMinutes: 45, score: 82)
        let notification = LeadNotificationContent.make(
            spotName: "Bodega Head North Jetty", spotId: subject.spotId,
            window: subject, fireAt: now
        )

        #expect(notification.title == "Opens in 45 min · Bodega Head North Jetty")
        #expect(notification.body == "Score 82 · Falling tide, gust 9 kt from NW")
    }

    /// The Lock Screen cuts a long title at its end: "Bodega Head North Jetty
    /// opens i…". Nothing the user can name a spot may push the minutes there.
    @Test("The minutes come before the spot's name, however long it is", arguments: [5, 60, 240])
    func minutesComeFirst(lead: Int) {
        let name = String(repeating: "Long Beach ", count: 8)
        let subject = window(startsInMinutes: Double(lead))
        let title = LeadNotificationContent.make(
            spotName: name, spotId: subject.spotId, window: subject, fireAt: now
        ).title
        #expect(title.hasPrefix("Opens in \(lead) min"))
        #expect(title.hasSuffix(name))
    }

    /// "no placeholders" taken literally. A format string that reached the user
    /// unsubstituted is the most visible possible bug in the one alert this app
    /// is allowed to send.
    @Test("No unsubstituted format specifiers survive")
    func noPlaceholdersSurvive() {
        let notification = LeadNotificationContent.make(
            spotName: "Drakes Estero", spotId: UUID(), window: window(), fireAt: now
        )
        for marker in ["%@", "%d", "%1$", "%2$", "TODO", "[", "]"] {
            #expect(notification.title.contains(marker) == false, "title leaked \(marker)")
            #expect(notification.body.contains(marker) == false, "body leaked \(marker)")
        }
    }

    /// Firing at 29 min 40 s must say 30, not 29 — the user reads this as "how
    /// long have I got", and rounding down loses a minute at the moment it
    /// matters most.
    @Test("Lead minutes round rather than truncate")
    func leadMinutesRound() {
        let subject = window(startsInMinutes: 29.67)
        let notification = LeadNotificationContent.make(
            spotName: "S", spotId: subject.spotId, window: subject, fireAt: now
        )
        #expect(notification.title.contains("30 min"))
    }

    /// A notification that somehow fires after the window opened must not say
    /// "opens in -3 min".
    @Test("A window already open never reports negative minutes")
    func neverNegative() {
        let subject = window(startsInMinutes: -3)
        let notification = LeadNotificationContent.make(
            spotName: "S", spotId: subject.spotId, window: subject, fireAt: now
        )
        #expect(notification.title.contains("-") == false)
        #expect(notification.title.contains("0 min"))
    }

    /// A `.tideOnly` window degrades through its own rationale with no branch
    /// here — the scoring engine already says so in the user's vocabulary.
    @Test("A tide-only window carries its own rationale")
    func tideOnlyUsesItsRationale() {
        let subject = window(rationale: "Tide only — no forecast")
        let notification = LeadNotificationContent.make(
            spotName: "S", spotId: subject.spotId, window: subject, fireAt: now
        )
        #expect(notification.body == "Score 82 · Tide only — no forecast")
    }

    // MARK: - AC5 · AP-06

    /// "contains no marketing, upsell, or re-engagement copy of any kind."
    ///
    /// Asserted against the ONLY two strings the app can put in a notification.
    /// This is the AC most likely to be broken later by someone adding a
    /// well-meaning sentence, and §7.2 classes that as a P0 defect.
    @Test("The copy carries no marketing, upsell or re-engagement language")
    func noMarketingCopy() {
        let notification = LeadNotificationContent.make(
            spotName: "Bodega Head", spotId: UUID(), window: window(), fireAt: now
        )
        let forbidden = [
            "pro", "upgrade", "subscribe", "trial", "free", "offer", "sale",
            "don't miss", "come back", "we miss you", "new", "discover",
            "unlock", "premium", "limited", "!",
        ]
        let text = (notification.title + " " + notification.body).lowercased()
        for term in forbidden {
            #expect(text.contains(term) == false, "AP-06: notification copy contains '\(term)'")
        }
    }

    /// The app must be structurally incapable of a second notification type.
    /// One identifier means scheduling REPLACES, which is what makes R-3.2.1's
    /// post-condition true by construction rather than by discipline.
    @Test("There is exactly one notification category and one identifier")
    func onlyOneCategoryExists() {
        #expect(NotificationCategory.windowLead == "WINDOW_LEAD")
        #expect(NotificationCategory.leadRequestIdentifier == "window-lead")
    }

    // MARK: - AC1 · AC2

    /// "exactly one pending request exists at any time."
    @Test("Scheduling repeatedly never leaves more than one pending request")
    func atMostOnePendingRequest() async throws {
        let scheduler = MockNotificationScheduler(authorized: true)

        for index in 1...5 {
            let subject = window(startsInMinutes: Double(index) * 10)
            try await scheduler.scheduleLeadOnly(
                LeadNotificationContent.make(
                    spotName: "Spot \(index)", spotId: subject.spotId,
                    window: subject, fireAt: now
                ),
                fireAt: now.addingTimeInterval(Double(index) * 60)
            )
            #expect(await scheduler.pendingRequestCount() <= 1, "R-3.2.1 after \(index) schedules")
        }
        #expect(await scheduler.pendingRequestCount() == 1)
    }

    /// AC2: "disarming cancels the request".
    @Test("Cancelling leaves nothing pending")
    func cancelClearsThePendingRequest() async throws {
        let scheduler = MockNotificationScheduler(authorized: true)
        let subject = window()
        try await scheduler.scheduleLeadOnly(
            LeadNotificationContent.make(
                spotName: "S", spotId: subject.spotId, window: subject, fireAt: now
            ),
            fireAt: now
        )
        #expect(await scheduler.pendingRequestCount() == 1)

        await scheduler.cancelLead()
        #expect(await scheduler.pendingRequestCount() == 0)
    }

    // MARK: - AC4

    /// "tapping routes to `.spotDetail(spotId:focusWindow:)`."
    ///
    /// Through the SAME `DeepLink` path the widget uses — including
    /// `.needsWindowLookup`, which is what turns a WINDOW id into the SPOT that
    /// owns it. This app's deep-link code got that wrong once already, putting
    /// a window's UUID in the `spotId` slot.
    @Test("A tap resolves to a window lookup carrying the same id")
    func tapResolvesToTheWindow() throws {
        let windowId = UUID()
        let resolution = try #require(
            NotificationTapHandler.resolution(
                windowIdString: windowId.uuidString, hasCompletedOnboarding: true
            )
        )
        guard case .needsWindowLookup(let resolved, _) = resolution else {
            Issue.record("expected a window lookup, got \(resolution)")
            return
        }
        #expect(resolved == windowId)
    }

    @Test("A payload without a window id resolves to nothing")
    func garbagePayloadIsIgnored() {
        #expect(
            NotificationTapHandler.resolution(
                windowIdString: "not-a-uuid", hasCompletedOnboarding: true
            ) == nil
        )
    }

    /// A notification arriving before onboarding finishes must be QUEUED, not
    /// dropped — the user armed a window and is owed the alert.
    @Test("A tap before onboarding completes is deferred, not lost")
    func tapBeforeOnboardingIsDeferred() throws {
        let resolution = try #require(
            NotificationTapHandler.resolution(
                windowIdString: UUID().uuidString, hasCompletedOnboarding: false
            )
        )
        if case .route = resolution {
            Issue.record("navigated straight past incomplete onboarding")
        }
    }

    // MARK: - G18: the tap that starts the app

    @Test("A tap that comes before the first screen is kept, and handled once")
    @MainActor func tapBeforeTheFirstScreen() throws {
        let delegate = NotificationDelegate(), first = UUID(), last = UUID()
        delegate.tapped(windowIdString: first.uuidString)
        delegate.tapped(windowIdString: last.uuidString)

        var landed: [DeepLink.Resolution] = []
        delegate.attach(hasCompletedOnboarding: { true }, onResolution: { landed.append($0) })
        #expect(landed == [.needsWindowLookup(windowId: last, ifMissing: .windows)])

        delegate.attach(hasCompletedOnboarding: { true }, onResolution: { landed.append($0) })
        #expect(landed.count == 1, "a screen that appears again must not navigate again")
    }

    @Test("A tap while the app is open goes straight through")
    @MainActor func tapWhileOpen() {
        let delegate = NotificationDelegate(), window = UUID()
        var landed: [DeepLink.Resolution] = []
        delegate.attach(hasCompletedOnboarding: { true }, onResolution: { landed.append($0) })

        delegate.tapped(windowIdString: "not-a-uuid")
        delegate.tapped(windowIdString: window.uuidString)

        #expect(landed == [.needsWindowLookup(windowId: window, ifMissing: .windows)])
    }

    private func source(_ path: String) throws -> String {
        try String(
            contentsOf: URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
                .appending(path: path), encoding: .utf8
        )
    }

    /// The system asks for it before any screen exists.
    @Test("The app registers its delegate when it starts, not when a screen does")
    @MainActor func registeredByTheApp() throws {
        #expect(try source("TideWindow/App/TideWindowApp.swift")
            .contains("UNUserNotificationCenter.current().delegate = notificationDelegate"))
        #expect(UNUserNotificationCenter.current().delegate is NotificationDelegate)
    }

    /// A tap cannot be made in a unit test. The `async` form compiles, works on
    /// iOS 17 and crashes the app on iOS 26.
    @Test("Taps are answered with the completion handler, not from an async method")
    func answeredOnTheMainThread() throws {
        let handler = try source("TideWindow/App/NotificationTapHandler.swift")
        #expect(handler.contains("withCompletionHandler completionHandler: @escaping @Sendable () -> Void"))
        #expect(handler.contains(") async") == false)
    }
}
