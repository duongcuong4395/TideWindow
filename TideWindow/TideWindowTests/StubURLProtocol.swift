//
//  StubURLProtocol.swift
//  TideWindowTests
//
//  A URLSession that answers from a script instead of the network.
//
//  Written because AC3's Overpass backoff could not otherwise be TESTED, only
//  described. The first version of that test asserted
//  `rateLimitBackoff == 60` and an initial `isBackingOff == false` — both true
//  regardless of whether the backoff works, i.e. a test that cannot fail. This
//  is the machinery that makes it fail.
//
//  Deliberately minimal: one queue of responses, no matching, no partial
//  bodies. It exists to drive three assertions, not to become a mock server.
//

import Foundation

final class StubURLProtocol: URLProtocol, @unchecked Sendable {

    struct Response {
        let statusCode: Int
        let body: Data

        static func ok(_ body: Data) -> Response { Response(statusCode: 200, body: body) }
        static func status(_ code: Int) -> Response { Response(statusCode: code, body: Data()) }
    }

    /// Consumed in order, one per request. A lock rather than an actor because
    /// `URLProtocol` is a synchronous, non-isolated API.
    private static let lock = NSLock()
    nonisolated(unsafe) private static var queued: [Response] = []
    nonisolated(unsafe) private(set) static var requestCount = 0

    static func reset(_ responses: [Response]) {
        lock.lock(); defer { lock.unlock() }
        queued = responses
        requestCount = 0
    }

    static func session() -> URLSession {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [StubURLProtocol.self]
        return URLSession(configuration: configuration)
    }

    static func observedRequests() -> Int {
        lock.lock(); defer { lock.unlock() }
        return requestCount
    }

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        Self.lock.lock()
        Self.requestCount += 1
        let next = Self.queued.isEmpty ? Response.status(500) : Self.queued.removeFirst()
        Self.lock.unlock()

        let response = HTTPURLResponse(
            url: request.url ?? URL(fileURLWithPath: "/"),
            statusCode: next.statusCode, httpVersion: nil, headerFields: nil
        )
        if let response {
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        }
        client?.urlProtocol(self, didLoad: next.body)
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}
}
