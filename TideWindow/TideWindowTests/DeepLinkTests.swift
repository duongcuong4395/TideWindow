//
//  DeepLinkTests.swift
//  TideWindowTests
//
//  Every row of PRD §17.3, plus E01-F01 AC11.
//
//  These links arrive on COLD LAUNCH from the widget, the Live Activity and the
//  lead notification. A link that resolves to the wrong place is only observable
//  in production, which is why the whole table is asserted here rather than
//  spot-checked.
//

import Foundation
import Testing
@testable import TideWindow

@Suite("Deep links — §17.3")
struct DeepLinkTests {

    private func url(_ string: String) throws -> URL {
        try #require(URL(string: string))
    }

    private func route(_ string: String, onboarded: Bool = true) throws -> AppRoute? {
        switch DeepLink.resolve(try url(string), hasCompletedOnboarding: onboarded) {
        case .route(let route): return route
        case .deferUntilOnboardingComplete(let route): return route
        case .fallback: return nil
        // A window link is not a route yet — it names something the store must
        // resolve. `windowLink()` asserts it directly rather than through here.
        case .needsWindowLookup: return nil
        }
    }

    // MARK: - §17.3 table

    @Test("tidewindow://windows resets to the Windows root")
    func windowsLink() throws {
        #expect(try route("tidewindow://windows") == .windows)
    }

    /// This test used to assert `.spotDetail(spotId: id, focusWindow: id)` —
    /// i.e. it PINNED THE DEFECT. The URL names a window; the route needs the
    /// spot that owns it; the parser is pure and cannot look that up. Passing
    /// the window's UUID as the spotId made the assertion green and the link
    /// dead: Spot Detail would fetch a spot by a window id and find nothing.
    ///
    /// A test that encodes the same wrong assumption as the code is not
    /// evidence of anything, and it is worse than no test — it defends the bug.
    @Test("tidewindow://window/{uuid} reports a window that still needs resolving")
    func windowLink() throws {
        let id = UUID(uuid: (0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0xB2))
        let url = try #require(URL(string: "tidewindow://window/\(id.uuidString)"))
        let resolved = DeepLink.resolve(url, hasCompletedOnboarding: true)

        #expect(resolved == .needsWindowLookup(windowId: id, ifMissing: .windows))
    }

    @Test("tidewindow://spot/{uuid} opens Spot Detail with no focused window")
    func spotLink() throws {
        let id = UUID(uuid: (0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0xA1))
        #expect(try route("tidewindow://spot/\(id.uuidString)")
                == .spotDetail(spotId: id, focusWindow: nil))
    }

    @Test("tidewindow://settings/sources opens Data Sources")
    func dataSourcesLink() throws {
        #expect(try route("tidewindow://settings/sources") == .dataSources)
    }

    // MARK: - AC11 prefill and R-1.1.2

    /// The coordinate is truncated to 4 dp AT INGESTION, not only in the request
    /// builder. MET Norway returns HTTP 403 for 5+ decimals and treats
    /// non-compliance as a TOS breach, so an over-precise coordinate must never
    /// get far enough to be requested.
    @Test("spot/add truncates the incoming coordinate to 4 decimals")
    func addSpotPrefillIsTruncated() throws {
        let resolved = try route("tidewindow://spot/add?lat=41.365412345&lon=-70.515398765")

        guard case .addSpot(let prefill) = resolved, let prefill else {
            Issue.record("expected .addSpot with a prefill, got \(String(describing: resolved))")
            return
        }
        #expect(prefill.latitude == 41.3654)
        #expect(prefill.longitude == -70.5154)
    }

    @Test("spot/add carries an optional name")
    func addSpotPrefillName() throws {
        let resolved = try route("tidewindow://spot/add?lat=41.3654&lon=-70.5153&name=Cove%20B")

        guard case .addSpot(let prefill) = resolved else {
            Issue.record("expected .addSpot"); return
        }
        #expect(prefill?.name == "Cove B")
    }

    /// An out-of-range coordinate must not become a pin. Dropping the prefill
    /// still opens Add Spot, so the user can place a pin themselves rather than
    /// hitting a dead end.
    @Test("An out-of-range coordinate is rejected, not clamped")
    func invalidCoordinateIsRejected() throws {
        let resolved = try route("tidewindow://spot/add?lat=910.0&lon=-70.5")

        guard case .addSpot(let prefill) = resolved else {
            Issue.record("expected .addSpot"); return
        }
        #expect(prefill == nil)
    }

    @Test("Missing coordinates still open Add Spot, with no prefill")
    func missingCoordinates() throws {
        let resolved = try route("tidewindow://spot/add")

        guard case .addSpot(let prefill) = resolved else {
            Issue.record("expected .addSpot"); return
        }
        #expect(prefill == nil)
    }

    // MARK: - AC11 INTERRUPTED / onboarding queue

    /// "If onboarding has not been completed the deep link is QUEUED and
    /// executed immediately after onboarding rather than dropped."
    @Test("A link arriving before onboarding completes is queued, not dropped")
    func linkBeforeOnboardingIsQueued() throws {
        let resolution = DeepLink.resolve(
            try url("tidewindow://spot/add?lat=41.3654&lon=-70.5153"),
            hasCompletedOnboarding: false
        )

        guard case .deferUntilOnboardingComplete(let route) = resolution else {
            Issue.record("expected .deferUntilOnboardingComplete, got \(resolution)")
            return
        }
        guard case .addSpot(let prefill) = route else {
            Issue.record("the queued route must retain its payload"); return
        }
        #expect(prefill?.latitude == 41.3654, "the payload must survive the queue")
    }

    @Test("The same link navigates immediately once onboarding is complete")
    func linkAfterOnboardingNavigates() throws {
        let resolution = DeepLink.resolve(
            try url("tidewindow://windows"), hasCompletedOnboarding: true
        )
        #expect(resolution == .route(.windows))
    }

    // MARK: - Malformed input

    /// §17.3: "Invalid UUID → .windows". A stale widget must never dead-end the
    /// app, and it must never silently do nothing either.
    @Test("An invalid window UUID falls back to Windows")
    func invalidWindowUUID() throws {
        let resolution = DeepLink.resolve(
            try url("tidewindow://window/not-a-uuid"), hasCompletedOnboarding: true
        )
        #expect(resolution == .fallback(.windows))
    }

    @Test("An unknown spot UUID falls back to Spots")
    func invalidSpotUUID() throws {
        let resolution = DeepLink.resolve(
            try url("tidewindow://spot/nonsense"), hasCompletedOnboarding: true
        )
        #expect(resolution == .fallback(.spots))
    }

    @Test("A foreign scheme is refused rather than partially honoured")
    func foreignScheme() throws {
        let resolution = DeepLink.resolve(
            try url("https://tidewindow.app/window/abc"), hasCompletedOnboarding: true
        )
        #expect(resolution == .fallback(.windows))
    }

    @Test("An unknown host falls back to Windows")
    func unknownHost() throws {
        let resolution = DeepLink.resolve(
            try url("tidewindow://nope/123"), hasCompletedOnboarding: true
        )
        #expect(resolution == .fallback(.windows))
    }
}
