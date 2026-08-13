//
//  OverpassRequest.swift
//  TideWindow
//
//  Builds every Overpass (OpenStreetMap) request. §20.3 · R-4.2.1 · R-4.2.2.
//
//  The obligations here are different in KIND from the other two services:
//
//    · CO-OPS asks us to space out load — behavioural, enforced by a spacer.
//    · MET Norway refuses non-compliant requests with 403 — enforced by headers.
//    · Overpass is a VOLUNTEER-RUN public instance with slot-based load
//      shedding. It will not usually refuse us; it will queue us, and then
//      everyone else too. The ceiling is a guideline (~10k requests/day), not a
//      quota, which makes it easier to abuse by accident.
//
//  So the discipline is in how RARELY this runs: once when a spot becomes
//  active, and again only when the cached data is older than 90 days (R-4.2.2).
//  That policy lives in the repository; this file makes each individual request
//  as cheap and as honest as it can be.
//

import Foundation

enum OverpassRequest {
    static let host = "overpass-api.de"
    static let path = "/api/interpreter"

    /// §11: parking, ramps, piers and paths within 1.5 km of the spot.
    static let searchRadiusMeters = 1500

    /// A short server-side budget. Overpass kills a query that exceeds it,
    /// which is better for the instance than a long one we then abandon.
    static let serverTimeoutSeconds = 25

    /// Identifies the app, as the Overpass usage policy asks. Same contact
    /// address as MET Norway's — one reachable human, not a per-service
    /// invention.
    static var userAgent: String { MetNoRequest.userAgent }

    /// The Overpass QL body.
    ///
    /// `out center` rather than full geometry: a slipway drawn as a way has
    /// dozens of nodes, and the app renders ONE pin at a distance. Asking for
    /// geometry we discard is load the volunteer instance absorbs for nothing.
    static func query(latitude: Double, longitude: Double) -> String {
        // R-1.1.2's truncation is not required by Overpass, but the coordinate
        // is a private spot (§20.2) and there is no reason to hand a volunteer
        // server more precision than the query needs.
        let lat = String(format: "%.4f", MetNoRequest.truncated(latitude))
        let lon = String(format: "%.4f", MetNoRequest.truncated(longitude))
        let around = "around:\(searchRadiusMeters),\(lat),\(lon)"

        return """
        [out:json][timeout:\(serverTimeoutSeconds)];
        (
          nwr[amenity=parking](\(around));
          nwr[leisure=slipway](\(around));
          nwr[man_made=pier](\(around));
          nwr[highway=footway](\(around));
        );
        out center tags;
        """
    }

    static func interpreter(latitude: Double, longitude: Double) -> URLRequest? {
        var components = URLComponents()
        components.scheme = "https"
        components.host = host
        components.path = path
        guard let url = components.url else { return nil }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue(userAgent, forHTTPHeaderField: "User-Agent")
        request.setValue("text/plain; charset=utf-8", forHTTPHeaderField: "Content-Type")
        request.httpBody = Data(query(latitude: latitude, longitude: longitude).utf8)

        // Longer than the 4 s the other two services get, and deliberately so:
        // this is NEVER on the critical path (ERR-OSM-001 degrades one section
        // of Spot Detail), and a public Overpass instance under load routinely
        // queues for many seconds. A 4 s timeout here would fail constantly and
        // retry constantly, which is exactly the load the policy asks us not to
        // create.
        request.timeoutInterval = 30
        return request
    }

    /// R-4.2.1. ODbL requires attribution wherever the data is shown, and AC5
    /// requires it in the empty and error states too — so it is a constant on
    /// the request builder rather than a string the View might forget.
    static let attribution = "© OpenStreetMap contributors, ODbL"
}
