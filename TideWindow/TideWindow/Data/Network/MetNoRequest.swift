//
//  MetNoRequest.swift
//  TideWindow
//
//  Builds every MET Norway request. §20.3 · R-1.1.2 · R-2.5.1.
//
//  This service's obligations are the sharpest in the app, and all three are
//  enforced HERE so no call site can violate them:
//
//    1. A unique identifying `User-Agent` CONTAINING CONTACT INFO is MANDATORY.
//       A missing or generic one returns 403, and a fake or random identifier
//       is a TOS breach that can escalate to a permanent block.
//    2. Coordinates carry AT MOST 4 DECIMALS. Five or more returns 403.
//    3. `Expires` is honoured and `If-Modified-Since` sent on revalidation.
//
//  §20.3 calls the User-Agent "a compliance artifact, not a cosmetic header",
//  and the unit test asserting it is named there as a RELEASE BLOCKER.
//

import Foundation

enum MetNoRequest {
    static let host = "api.met.no"

    /// PRD §4 and §20.3 both name `/compact`. **`/compact` does not carry
    /// `wind_speed_of_gust`** — MET Norway's data model marks that field as
    /// `complete`-only (fetched 2026-08-11,
    /// https://docs.api.met.no/doc/locationforecast/datamodel).
    ///
    /// Gust is not a nice-to-have here: `WindowRule` states its thresholds as
    /// `gustComfortKnots` / `gustCutoffKnots`, R-2.2.2 makes the gust cutoff a
    /// HARD verdict override, and §5.6's rationale string is literally
    /// "gust 9 kt from NW". On `/compact` every gust would be nil, so
    /// `ScoringUseCaseImpl.speedFactor`'s `?? windSpeedMps` fallback would fire
    /// on 100% of samples and the app would label sustained wind as gust on the
    /// number the user makes a go/no-go call on.
    ///
    /// `/complete` turned out not to have them either: gusts are published for
    /// the Nordic area only, and none came back for a US coast (2026-12-29).
    /// The National Weather Service is asked first for that reason, and a score
    /// made from this source is an estimate (R-2.2.1).
    ///
    /// Same host, same TOS, same key-free access — the only cost is payload
    /// size. Logged for PO sign-off in `.claude/agent-memory/known-issues.md`.
    static let path = "/weatherapi/locationforecast/2.0/complete"

    /// Contact information is the part MET Norway actually requires — an
    /// anonymous or generic agent is refused. Built once, from the bundle
    /// version, so it cannot drift per call site.
    static var userAgent: String {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String
        return "TideWindow/\(version ?? "1.0") (https://tidewindow.app/contact)"
    }

    /// R-1.1.2. Truncation happens here as well as on the entity and on deep-link
    /// ingestion — three layers, because a single missed spot means a 403 and a
    /// TOS incident rather than a bad pixel.
    static func truncated(_ value: Double) -> Double {
        (value * 10_000).rounded() / 10_000
    }

    /// - Parameter lastModified: the prior response's `Last-Modified`, sent as
    ///   `If-Modified-Since` so an unchanged forecast returns 304 and costs
    ///   MET Norway almost nothing. R-2.5.1 requires it.
    static func forecast(
        latitude: Double, longitude: Double, lastModified: String? = nil
    ) -> URLRequest? {
        var components = URLComponents()
        components.scheme = "https"
        components.host = host
        components.path = path
        // Formatted to EXACTLY 4 decimals: truncating the Double is not enough,
        // because a value like 37.8199 can still render as 37.819900000000001
        // through default Double description on some paths.
        components.queryItems = [
            URLQueryItem(name: "lat", value: String(format: "%.4f", truncated(latitude))),
            URLQueryItem(name: "lon", value: String(format: "%.4f", truncated(longitude))),
        ]

        guard let url = components.url else { return nil }

        var request = URLRequest(url: url)
        request.setValue(userAgent, forHTTPHeaderField: "User-Agent")
        if let lastModified {
            request.setValue(lastModified, forHTTPHeaderField: "If-Modified-Since")
        }
        request.timeoutInterval = 4        // §20.3, inside R-2.4.1's 6 s deadline
        request.cachePolicy = .useProtocolCachePolicy
        return request
    }

    /// R-2.5.1: "If no `Expires` header is present, default
    /// `expiresAt = fetchedAt + 1800 s`."
    static let defaultCacheLifetime: TimeInterval = 1800

    static func expiry(from response: HTTPURLResponse?, fetchedAt: Date) -> Date {
        guard let raw = response?.value(forHTTPHeaderField: "Expires"),
              let parsed = httpDateFormatter.date(from: raw)
        else {
            return fetchedAt.addingTimeInterval(defaultCacheLifetime)
        }
        return parsed
    }

    /// MET Norway stamps every timeseries entry as `2026-08-11T12:00:00Z`.
    ///
    /// A `DateFormatter` rather than the more obvious `ISO8601DateFormatter`,
    /// which Foundation does not mark `Sendable` — a shared static of it does
    /// not compile under strict concurrency, and reaching for
    /// `nonisolated(unsafe)` to silence that would be asserting a guarantee the
    /// SDK declines to make.
    static let iso8601: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd'T'HH:mm:ssZ"
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(identifier: "GMT")
        return formatter
    }()

    static let httpDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "EEE, dd MMM yyyy HH:mm:ss zzz"
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(identifier: "GMT")
        return formatter
    }()
}
