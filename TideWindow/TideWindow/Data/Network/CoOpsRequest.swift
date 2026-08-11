//
//  CoOpsRequest.swift
//  TideWindow
//
//  Builds every NOAA CO-OPS request. §20.3 + R-1.2.1 + R-1.2.2.
//
//  The obligations are enforced HERE, in the builder, and not at the call
//  sites — the same principle R-1.1.2 states for MET Norway coordinates
//  ("enforced at the request-builder layer, not at the call site"). A caller
//  cannot forget a parameter it never supplies:
//
//    • `datum` is mandatory on every water-level product (R-1.2.2)
//    • `application=TideWindow_iOS` identifies us in CO-OPS logs, which their
//      User Services expects and which is how a heavy client gets a warning
//      instead of a silent throttle
//    • `units=metric` + `time_zone=gmt` keep the canonical storage form fixed,
//      so conversion happens once at display time and never in the data layer
//

import Foundation

enum CoOpsRequest {
    static let host = "api.tidesandcurrents.noaa.gov"
    static let path = "/api/prod/datagetter"

    /// CO-OPS expects this on every request for client identification.
    static let applicationIdentifier = "TideWindow_iOS"

    enum Interval: String {
        /// High/low extremes. Documented to 10 years ahead, and the ONLY
        /// interval a subordinate station supports (R-1.2.1).
        case highLow = "hilo"
        /// Continuous 6-minute predictions. Harmonic stations only, capped at
        /// 1 year ahead, requested for a ±12 h span (R-4.1.2).
        case sixMinute = "6"
    }

    /// - Parameter datum: from the STATION, never hardcoded. Great Lakes
    ///   stations do not support MLLW and use LWD (R-1.2.2 exception), and the
    ///   displayed datum follows the persisted value.
    static func predictions(
        stationId: String,
        from: Date,
        to: Date,
        interval: Interval,
        datum: String
    ) -> URLRequest? {
        var components = URLComponents()
        components.scheme = "https"
        components.host = host
        components.path = path
        components.queryItems = [
            URLQueryItem(name: "station", value: stationId),
            URLQueryItem(name: "product", value: "predictions"),
            URLQueryItem(name: "interval", value: interval.rawValue),
            URLQueryItem(name: "datum", value: datum),
            URLQueryItem(name: "units", value: "metric"),
            URLQueryItem(name: "time_zone", value: "gmt"),
            URLQueryItem(name: "format", value: "json"),
            URLQueryItem(name: "begin_date", value: dateFormatter.string(from: from)),
            URLQueryItem(name: "end_date", value: dateFormatter.string(from: to)),
            URLQueryItem(name: "application", value: applicationIdentifier),
        ]

        guard let url = components.url else { return nil }

        var request = URLRequest(url: url)
        // §20.3: request timeout 4 s. The 6 s figure in that table is the
        // CONNECT budget; R-2.4.1's whole fan-out deadline is 6 s, so a single
        // request may not consume it.
        request.timeoutInterval = 4
        request.cachePolicy = .useProtocolCachePolicy
        return request
    }

    /// CO-OPS wants yyyyMMdd, in GMT because every request asks for GMT.
    private static let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyyMMdd"
        formatter.timeZone = TimeZone(identifier: "GMT")
        formatter.locale = Locale(identifier: "en_US_POSIX")
        return formatter
    }()
}

/// Enforces the minimum spacing CO-OPS asks clients for.
///
/// §20.3: "Minimum 250 ms spacing between successive CO-OPS calls (CO-OPS
/// explicitly asks clients to space out load and may throttle)." R-2.4.1 fans
/// out one task per spot, so without this a 9-spot refresh would issue nine
/// simultaneous requests — exactly the burst their User Services warns about,
/// and they can throttle with no prior notice.
///
/// An `actor` because the whole point is serialising callers that are
/// deliberately concurrent.
actor CoOpsRequestSpacer {
    static let minimumSpacing: TimeInterval = 0.250

    private var nextAllowed: Date = .distantPast
    private let clock: any AppClock

    init(clock: any AppClock = SystemClock()) {
        self.clock = clock
    }

    /// Suspends until this caller's slot. Callers await it immediately before
    /// issuing a request.
    func waitForSlot() async {
        let now = clock.now
        let earliest = max(now, nextAllowed)
        // Reserve the NEXT slot before suspending, so concurrent callers each
        // get a distinct one rather than all reading the same `nextAllowed`.
        nextAllowed = earliest.addingTimeInterval(Self.minimumSpacing)

        let delay = earliest.timeIntervalSince(now)
        guard delay > 0 else { return }
        try? await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
    }
}
