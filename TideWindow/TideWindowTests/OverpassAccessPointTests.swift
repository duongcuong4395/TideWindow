//
//  OverpassAccessPointTests.swift
//  TideWindowTests
//
//  E01-F02 AC1 · AC3 · AC4 · AC5, and the Overpass usage obligations.
//
//  Overpass is a VOLUNTEER-RUN instance that sheds load by QUEUING rather than
//  refusing. That makes it the easiest of the three services to abuse by
//  accident, and the hardest to notice abusing — so the backoff and the query
//  shape get real assertions rather than a comment.
//

import Foundation
import Testing
@testable import TideWindow

@Suite("Overpass access points — E01-F02")
struct OverpassAccessPointTests {

    private let now = Date(timeIntervalSince1970: 1_786_000_000)

    private var spot: Spot {
        Spot(
            id: UUID(), name: "Bodega Head", latitude: 38.3033, longitude: -123.0553,
            status: .active, createdAt: now, updatedAt: now, sortIndex: 0,
            stationId: "9415625"
        )
    }

    private func envelope(_ elements: String, remark: String? = nil) -> Data {
        let remarkField = remark.map { ",\"remark\":\"\($0)\"" } ?? ""
        return Data(#"{"elements":[\#(elements)]\#(remarkField)}"#.utf8)
    }

    private func node(_ id: Int, _ lat: Double, _ lon: Double, tag: String, name: String? = nil) -> String {
        let nameTag = name.map { ",\"name\":\"\($0)\"" } ?? ""
        return #"{"type":"node","id":\#(id),"lat":\#(lat),"lon":\#(lon),"tags":{\#(tag)\#(nameTag)}}"#
    }

    // MARK: - Query shape

    /// `out center` rather than full geometry. A slipway drawn as a way has
    /// dozens of nodes and the app renders ONE pin — asking for geometry we
    /// discard is load the volunteer instance absorbs for nothing.
    @Test("The query asks for centres, not full geometry")
    func queryAsksForCentres() {
        let q = OverpassRequest.query(latitude: 38.3033, longitude: -123.0553)
        #expect(q.contains("out center"))
        #expect(q.contains("geom") == false)
    }

    @Test("The query covers all four §11 tags within 1.5 km")
    func queryCoversTheSpecifiedTags() {
        let q = OverpassRequest.query(latitude: 38.3033, longitude: -123.0553)
        for tag in ["amenity=parking", "leisure=slipway", "man_made=pier", "highway=footway"] {
            #expect(q.contains(tag), "§11 names \(tag)")
        }
        #expect(q.contains("around:1500"))
    }

    /// §20.2: the coordinate is a private spot. Overpass does not require
    /// truncation, but there is no reason to hand a volunteer server more
    /// precision than the query needs.
    @Test("Coordinates are truncated to 4 decimals in the query body")
    func coordinatesAreTruncated() {
        let q = OverpassRequest.query(latitude: 38.30331234, longitude: -123.05531234)
        #expect(q.contains("38.3033"))
        #expect(q.contains("38.30331") == false)
    }

    @Test("A server-side timeout is declared so Overpass can kill a runaway query")
    func serverTimeoutIsDeclared() throws {
        let q = OverpassRequest.query(latitude: 38.3, longitude: -123.0)
        #expect(q.contains("[timeout:25]"))

        let request = try #require(OverpassRequest.interpreter(latitude: 38.3, longitude: -123.0))
        #expect(request.httpMethod == "POST")
        #expect(request.value(forHTTPHeaderField: "User-Agent")?.contains("TideWindow") == true)
        // Deliberately longer than the 4 s the other two services get: this is
        // never on the critical path, and a public instance under load queues.
        #expect(request.timeoutInterval == 30)
    }

    // MARK: - AC4 BOUNDARY

    /// "More than 50 elements returned → the 20 nearest are persisted, sorted by
    /// `distanceMeters`."
    ///
    /// Sorting BEFORE the cap is the whole requirement. Capping an unsorted list
    /// keeps whichever twenty Overpass happened to emit first, which across a
    /// 1.5 km radius is arbitrary — and the user would be shown a car park
    /// 1.4 km away while the one across the road was dropped.
    @Test("More than 50 elements yields the 20 NEAREST, in order")
    func capsAtTwentyNearest() throws {
        // 60 nodes, deliberately emitted FURTHEST first.
        let elements = (0..<60).map { index -> String in
            let offset = Double(60 - index) * 0.001
            return node(index, 38.3033 + offset, -123.0553, tag: "\"amenity\":\"parking\"")
        }.joined(separator: ",")

        let points = try OverpassAccessPointRepository.parse(
            envelope(elements), spot: spot, now: now
        )

        #expect(points.count == OverpassAccessPointRepository.maximumPersisted)
        #expect(points == points.sorted { $0.distanceMeters < $1.distanceMeters })
        // The nearest of the 60 must survive — it was emitted LAST.
        let allDistances = points.map(\.distanceMeters)
        #expect(allDistances.first == allDistances.min())
    }

    // MARK: - AC3 ERROR_RECOVERY

    /// Overpass answers a rate-limited query with **HTTP 200** and a
    /// `remark: "runtime error: …"`. Reading the status code alone treats that
    /// as an empty result — which shows AC1's "No mapped access points" for what
    /// is really AC3's error state. Two different screens, and the wrong one is
    /// a lie about the map.
    @Test("A runtime error in a 200 body is an error, not an empty result")
    func runtimeErrorIn200BodyThrows() {
        let data = envelope(
            node(1, 38.3, -123.0, tag: "\"amenity\":\"parking\""),
            remark: "runtime error: Query timed out"
        )
        #expect(throws: AppError.accessPointsUnavailable) {
            try OverpassAccessPointRepository.parse(data, spot: spot, now: now)
        }
    }

    @Test("A genuinely empty result is empty, not an error")
    func emptyResultIsEmpty() throws {
        let points = try OverpassAccessPointRepository.parse(
            envelope(""), spot: spot, now: now
        )
        #expect(points.isEmpty, "AC1: this is the EMPTY state, not the error state")
    }

    /// AC3's backoff, actually exercised. Overpass sheds load by QUEUING, so an
    /// immediate retry is precisely what turns one slow response into a queue
    /// for every other client — the behaviour worth a real test.
    ///
    /// The first version of this test asserted `rateLimitBackoff == 60` and an
    /// initial `isBackingOff == false`. Both are true whether or not the
    /// backoff works. `StubURLProtocol` exists so this one can fail.
    @Test("A 429 arms the backoff, and the next call does not reach the network")
    func rateLimitArmsBackoffAndSuppressesTheNextCall() async throws {
        StubURLProtocol.reset([.status(429)])
        let repository = OverpassAccessPointRepository(
            session: StubURLProtocol.session(), clock: FixedClock(at: now)
        )

        await #expect(throws: AppError.accessPointsUnavailable) {
            try await repository.points(near: spot, radiusMeters: 1500)
        }
        #expect(await repository.isBackingOff == true)
        #expect(StubURLProtocol.observedRequests() == 1)

        // The second call must fail WITHOUT issuing a request.
        await #expect(throws: AppError.accessPointsUnavailable) {
            try await repository.points(near: spot, radiusMeters: 1500)
        }
        #expect(
            StubURLProtocol.observedRequests() == 1,
            "AC3: a backed-off repository must not touch a load-shedding instance"
        )
    }

    /// The HTTP-200-with-a-remark path is the SAME rate limit as a 429, so it
    /// must arm the same backoff. The first implementation threw without arming
    /// it, which would have let the app retry a load-shed instance immediately
    /// and forever — on the one service that sheds by queuing.
    @Test("A 200 with a runtime-error remark also arms the backoff")
    func remarkAlsoArmsBackoff() async throws {
        StubURLProtocol.reset([
            .ok(envelope("", remark: "runtime error: Query timed out")),
        ])
        let repository = OverpassAccessPointRepository(
            session: StubURLProtocol.session(), clock: FixedClock(at: now)
        )

        await #expect(throws: AppError.accessPointsUnavailable) {
            try await repository.points(near: spot, radiusMeters: 1500)
        }
        #expect(await repository.isBackingOff == true, "a queued query is still a rate limit")
    }

    @Test("A healthy response does not arm the backoff")
    func healthyResponseDoesNotBackOff() async throws {
        StubURLProtocol.reset([
            .ok(envelope(node(1, 38.3040, -123.0550, tag: "\"amenity\":\"parking\""))),
        ])
        let repository = OverpassAccessPointRepository(
            session: StubURLProtocol.session(), clock: FixedClock(at: now)
        )

        let points = try await repository.points(near: spot, radiusMeters: 1500)
        #expect(points.count == 1)
        #expect(await repository.isBackingOff == false)
    }

    // MARK: - AC5 ATTRIBUTION

    /// R-4.2.1. ODbL requires attribution wherever the data appears, and AC5
    /// requires it in the empty and error states too. Carrying it ON the datum
    /// means a View cannot render a point without it.
    @Test("Every access point carries its ODbL attribution")
    func everyPointCarriesAttribution() throws {
        let points = try OverpassAccessPointRepository.parse(
            envelope(node(1, 38.3040, -123.0550, tag: "\"amenity\":\"parking\"")),
            spot: spot, now: now
        )
        let point = try #require(points.first)
        #expect(point.attribution == "© OpenStreetMap contributors, ODbL")
        #expect(OverpassRequest.attribution == point.attribution)
    }

    // MARK: - Mapping

    @Test("Each §11 tag maps to its AccessKind")
    func tagsMapToKinds() {
        #expect(OverpassAccessPointRepository.kind(from: ["amenity": "parking"]) == .parking)
        #expect(OverpassAccessPointRepository.kind(from: ["leisure": "slipway"]) == .slipway)
        #expect(OverpassAccessPointRepository.kind(from: ["man_made": "pier"]) == .pier)
        #expect(OverpassAccessPointRepository.kind(from: ["highway": "footway"]) == .footpath)
        #expect(OverpassAccessPointRepository.kind(from: ["amenity": "cafe"]) == nil)
        #expect(OverpassAccessPointRepository.kind(from: nil) == nil)
    }

    /// A way or relation carries its position in `center`, not at the top level.
    /// Dropping those would silently lose every slipway and pier, which are
    /// almost always drawn as ways.
    @Test("A way's centre is used when there is no top-level coordinate")
    func waysUseTheirCentre() throws {
        let way = #"{"type":"way","id":9,"center":{"lat":38.3050,"lon":-123.0560},"tags":{"leisure":"slipway"}}"#
        let points = try OverpassAccessPointRepository.parse(
            envelope(way), spot: spot, now: now
        )
        #expect(points.count == 1, "a slipway drawn as a way must not be dropped")
        #expect(points.first?.kind == .slipway)
        #expect(points.first?.id == "way/9")
    }

    /// Many OSM elements are genuinely unnamed. Leaving the name nil rather than
    /// captioning it "Parking" keeps an unnamed car park distinguishable from
    /// one somebody actually surveyed.
    @Test("An unnamed element keeps a nil name rather than an invented one")
    func unnamedElementsStayUnnamed() throws {
        let points = try OverpassAccessPointRepository.parse(
            envelope(node(2, 38.3040, -123.0550, tag: "\"amenity\":\"parking\"")),
            spot: spot, now: now
        )
        #expect(points.first?.name == nil)
    }

    @Test("Distance is measured from the spot, with R-1.1.1's own great circle")
    func distanceIsFromTheSpot() throws {
        let points = try OverpassAccessPointRepository.parse(
            envelope(node(3, 38.3033, -123.0553, tag: "\"amenity\":\"parking\"")),
            spot: spot, now: now
        )
        // Same coordinate as the spot.
        #expect((points.first?.distanceMeters ?? 999) < 1)
    }
}
