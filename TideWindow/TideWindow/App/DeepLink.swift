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
            // The owning spot is resolved by the router, which has the store;
            // the parser's job is to say WHICH window, not to look it up.
            return gate(.spotDetail(spotId: id, focusWindow: id), hasCompletedOnboarding)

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
