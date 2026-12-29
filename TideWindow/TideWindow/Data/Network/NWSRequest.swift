//
//  NWSRequest.swift
//  TideWindow
//
//  US National Weather Service, api.weather.gov. No key, free for any use, and
//  it refuses requests without an identifying `User-Agent`.
//
//  The app's rules are written in gusts, and this is the source that has them:
//  MET Norway publishes gusts for the Nordic area only (G32).
//

import Foundation

enum NWSRequest {
    static let host = "api.weather.gov"

    /// Forecasts are published on a grid, so a coordinate is looked up first.
    struct Grid: Equatable, Sendable, Decodable {
        let gridId: String
        let gridX: Int
        let gridY: Int
    }

    /// Two requests in a row and then possibly MET Norway, all inside R-2.4.1's
    /// 6 s deadline. A normal answer takes about a second.
    static let timeout: TimeInterval = 2.5

    /// At most 4 decimals here too: the service rejects more, and R-1.1.2 does
    /// not send a user's spot more precisely than that anyway.
    static func point(latitude: Double, longitude: Double) -> URLRequest? {
        request(path: String(
            format: "/points/%.4f,%.4f", locale: Locale(identifier: "en_US_POSIX"),
            MetNoRequest.truncated(latitude), MetNoRequest.truncated(longitude)
        ))
    }

    static func forecast(_ grid: Grid) -> URLRequest? {
        request(path: "/gridpoints/\(grid.gridId)/\(grid.gridX),\(grid.gridY)")
    }

    private static func request(path: String) -> URLRequest? {
        var components = URLComponents()
        components.scheme = "https"
        components.host = host
        components.path = path
        guard let url = components.url else { return nil }

        var request = URLRequest(url: url)
        request.setValue(MetNoRequest.userAgent, forHTTPHeaderField: "User-Agent")
        request.timeoutInterval = timeout
        // The service sends max-age (a day for the lookup, an hour for the
        // forecast) and `Last-Modified`; URLSession honours both.
        request.cachePolicy = .useProtocolCachePolicy
        return request
    }
}
