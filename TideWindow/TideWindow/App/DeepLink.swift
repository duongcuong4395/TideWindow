//
//  DeepLink.swift
//  TideWindow
//
//  Parses `tidewindow://` URLs into `AppRoute`. PRD §17.3.
//
//  Pure and synchronous so every row of the §17.3 table is unit-testable without
//  a running app — which matters because these links arrive on COLD LAUNCH from
//  the widget, the Live Activity and the lead notification, and a link that
//  resolves wrong is only observable in production.
//
//  HIG-03: a deep link must land on CONTENT, never on a tab root that still
//  needs navigating. `AppRouter.resetAndPush` is what honours that.
//

import Foundation

enum DeepLink {
    static let scheme = "tidewindow"

    /// What the app should do with an incoming URL.
    enum Resolution: Equatable {
        /// Navigate now.
        case route(AppRoute)
        /// E01-F01 AC11: onboarding is incomplete, so the link is QUEUED and
        /// executed immediately afterwards rather than dropped. Dropping it
        /// silently is the failure this case exists to prevent.
        case deferUntilOnboardingComplete(AppRoute)
        /// Unparseable or unknown — §17.3 sends these to a sensible root rather
        /// than doing nothing, so a stale widget can never dead-end the app.
        case fallback(AppRoute)
        /// `tidewindow://window/{uuid}` names a WINDOW, and `.spotDetail` needs
        /// the SPOT that owns it. The parser is pure and synchronous by design,
        /// so it cannot do that lookup — it reports the window id and the caller
        /// resolves it against the store.
        ///
        /// This used to be `.route(.spotDetail(spotId: id, focusWindow: id))`
        /// with a comment saying the router would resolve it. Nothing did. The
        /// window's UUID sat in the `spotId` slot, so Spot Detail would have
        /// fetched a spot by a window id and found nothing — a dead deep link
        /// from the widget and the Live Activity, on cold launch, where it is
        /// only observable in production. A type that cannot express "unresolved"
        /// forces the lie; this case makes it sayable.
        case needsWindowLookup(windowId: UUID, ifMissing: AppRoute)
    }

    /// - Parameter hasCompletedOnboarding: gates the queue-vs-navigate decision.
    static func resolve(_ url: URL, hasCompletedOnboarding: Bool) -> Resolution {
        guard url.scheme == scheme else {
            return .fallback(.windows)
        }

        // tidewindow://windows -> host "windows", no path
        let host = url.host()
        let segments = url.pathComponents.filter { $0 != "/" }

        switch host {
        case "windows":
            return gate(.windows, hasCompletedOnboarding)

        case "window":
            // tidewindow://window/{uuid} — from the widget and Live Activity.
            guard let raw = segments.first, let id = UUID(uuidString: raw) else {
                return .fallback(.windows)
            }
            // The parser's job is to say WHICH window, not to look it up.
            // `ifMissing` is where a stale widget lands when the window is gone.
            return .needsWindowLookup(windowId: id, ifMissing: .windows)

        case "spot":
            // tidewindow://spot/add?lat={d}&lon={d}
            if segments.first == "add" {
                return gate(.addSpot(prefill: prefill(from: url)), hasCompletedOnboarding)
            }
            // tidewindow://spot/{uuid}
            guard let raw = segments.first, let id = UUID(uuidString: raw) else {
                return .fallback(.spots)
            }
            return gate(.spotDetail(spotId: id, focusWindow: nil), hasCompletedOnboarding)

        case "settings":
            guard segments.first == "sources" else { return .fallback(.settings) }
            return gate(.dataSources, hasCompletedOnboarding)

        default:
            return .fallback(.windows)
        }
    }

    /// R-1.1.2 is enforced on INGESTION as well as on the request builder: a
    /// coordinate arriving from outside the app is truncated to 4 dp before it
    /// can reach a MET Norway request, where 5+ decimals returns HTTP 403 and is
    /// a TOS breach.
    private static func prefill(from url: URL) -> SpotPrefill? {
        guard let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems,
              let latRaw = items.first(where: { $0.name == "lat" })?.value,
              let lonRaw = items.first(where: { $0.name == "lon" })?.value,
              let latitude = Double(latRaw),
              let longitude = Double(lonRaw)
        else { return nil }

        let coordinate = Coordinate(latitude: latitude, longitude: longitude)
        guard coordinate.isValid else { return nil }

        return SpotPrefill(
            latitude: (latitude * 10_000).rounded() / 10_000,
            longitude: (longitude * 10_000).rounded() / 10_000,
            name: items.first(where: { $0.name == "name" })?.value
        )
    }

    private static func gate(_ route: AppRoute, _ hasCompletedOnboarding: Bool) -> Resolution {
        hasCompletedOnboarding ? .route(route) : .deferUntilOnboardingComplete(route)
    }
}


// MARK: - Window resolution

/// AC11's second half, kept OUT of the pure parser so `DeepLink.resolve` stays
/// synchronous and fully unit-testable, and kept out of the View so it can be
/// tested without one.
///
/// "When `tidewindow://window/{uuid}` is opened from a widget, the app
/// foregrounds directly to `.spotDetail(spotId:focusWindow:)` with that window's
/// band highlighted — and if the window has already EXPIRED, the app opens Spot
/// Detail scrolled to the next window with a `.footnote` 'That window has
/// passed'."
enum WindowLinkResolver {

    struct Landing: Equatable {
        let route: AppRoute
        /// True when the linked window had already ended, so the caller shows
        /// the "That window has passed" footnote. A silent redirect to a
        /// different window would be worse than the dead link it replaced —
        /// the user tapped a specific window and would be looking at another
        /// one with nothing to say so.
        let windowHasPassed: Bool
    }

    static func resolve(
        windowId: UUID,
        ifMissing: AppRoute,
        repository: any WindowRepository,
        now: Date
    ) async -> Landing {
        // `try?` on an Optional-returning throwing call flattens to one level,
        // so this single bind covers both "the fetch threw" and "no such row".
        guard let window = try? await repository.window(id: windowId) else {
            // A stale widget outliving its window. §17.3 sends unresolvable
            // links to a sensible root rather than dead-ending.
            return Landing(route: ifMissing, windowHasPassed: false)
        }

        let passed = window.endAt <= now
        return Landing(
            route: .spotDetail(
                spotId: window.spotId,
                // An expired window is still the anchor Spot Detail scrolls
                // FROM — it is how the screen knows which window to show the
                // next one after. The footnote is what tells the user why they
                // are not looking at what they tapped.
                focusWindow: window.id
            ),
            windowHasPassed: passed
        )
    }
}
