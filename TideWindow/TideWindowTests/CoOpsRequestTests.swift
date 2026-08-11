//
//  CoOpsRequestTests.swift
//  TideWindowTests
//
//  §20.3 · R-1.2.1 · R-1.2.2 · ERR-TID-001.
//
//  These assert TERMS-OF-SERVICE behaviour, not formatting. CO-OPS can throttle
//  a heavy or unidentified client with no prior notice, and §24.2 lists their
//  availability as a project dependency — so a missing `application=` or an
//  unspaced burst is an operational risk, not a style question.
//

import Foundation
import Testing
@testable import TideWindow

@Suite("CO-OPS request — §20.3 TOS")
struct CoOpsRequestTests {

    private let epoch = Date(timeIntervalSince1970: 1_786_000_000)

    private func components(datum: String = "MLLW",
                            interval: CoOpsRequest.Interval = .highLow) throws -> [String: String] {
        let request = try #require(CoOpsRequest.predictions(
            stationId: "9414290", from: epoch, to: epoch.addingTimeInterval(86_400),
            interval: interval, datum: datum
        ))
        let url = try #require(request.url)
        let items = try #require(URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems)
        return Dictionary(uniqueKeysWithValues: items.map { ($0.name, $0.value ?? "") })
    }

    /// CO-OPS expects this identifier on every request. Without it we are an
    /// anonymous heavy client, which is what gets throttled silently.
    @Test("Every request carries application=TideWindow_iOS")
    func applicationIdentifierIsAlwaysSent() throws {
        #expect(try components()["application"] == "TideWindow_iOS")
        #expect(try components(interval: .sixMinute)["application"] == "TideWindow_iOS")
    }

    /// R-1.2.2: datum is mandatory on every water-level product, and it comes
    /// from the STATION. A hardcoded MLLW would request a datum Great Lakes
    /// stations do not publish.
    @Test("The datum is passed through, not hardcoded")
    func datumComesFromTheStation() throws {
        #expect(try components(datum: "MLLW")["datum"] == "MLLW")
        #expect(try components(datum: "LWD")["datum"] == "LWD", "Great Lakes use LWD")
    }

    /// Canonical storage is metres and GMT (§20.6): conversion happens once at
    /// display time, never in the data layer. If these drift, every stored
    /// height silently changes meaning.
    @Test("Units are metric and the time zone is GMT")
    func canonicalUnitsAreFixed() throws {
        let query = try components()
        #expect(query["units"] == "metric")
        #expect(query["time_zone"] == "gmt")
        #expect(query["format"] == "json")
        #expect(query["product"] == "predictions")
    }

    @Test("Dates are yyyyMMdd in GMT")
    func dateFormat() throws {
        let query = try components()
        #expect(query["begin_date"]?.count == 8)
        #expect(query["end_date"]?.count == 8)
        // Formatted in GMT, so the value cannot shift with the device zone.
        #expect(query["begin_date"] == "20260806")
    }

    @Test("Interval is hilo for extremes and 6 for continuous")
    func intervalMapping() throws {
        #expect(try components(interval: .highLow)["interval"] == "hilo")
        #expect(try components(interval: .sixMinute)["interval"] == "6")
    }

    /// §20.3: request timeout 4 s. R-2.4.1's whole fan-out deadline is 6 s, so
    /// one request may not be allowed to consume it.
    @Test("Request timeout leaves room inside the 6 s fan-out deadline")
    func timeoutFitsTheFanOutBudget() throws {
        let request = try #require(CoOpsRequest.predictions(
            stationId: "9414290", from: epoch, to: epoch,
            interval: .highLow, datum: "MLLW"
        ))
        #expect(request.timeoutInterval == 4)
        #expect(request.timeoutInterval < 6, "must not consume the whole R-2.4.1 deadline")
    }
}

@Suite("CO-OPS request spacing — §20.3")
struct CoOpsRequestSpacerTests {

    /// R-2.4.1 fans out one task per spot. Without spacing, a 9-spot refresh
    /// issues nine simultaneous requests — the exact burst CO-OPS User Services
    /// warns about. Concurrent callers must each get a DISTINCT slot, which is
    /// why the spacer reserves before it suspends.
    @Test("Concurrent callers are serialised into distinct slots")
    func concurrentCallersAreSpaced() async {
        let spacer = CoOpsRequestSpacer()
        let started = Date()

        await withTaskGroup(of: Void.self) { group in
            for _ in 0..<4 {
                group.addTask { await spacer.waitForSlot() }
            }
        }

        let elapsed = Date().timeIntervalSince(started)
        // Four slots at 250 ms: the first is immediate, so at least 3 × 250 ms.
        #expect(elapsed >= 0.70, "four concurrent callers must not all fire at once")
    }

    @Test("The first caller is not delayed")
    func firstCallerIsImmediate() async {
        let spacer = CoOpsRequestSpacer()
        let started = Date()
        await spacer.waitForSlot()
        #expect(Date().timeIntervalSince(started) < 0.1)
    }

    @Test("The spacing constant matches §20.3")
    func spacingConstant() {
        #expect(CoOpsRequestSpacer.minimumSpacing == 0.250)
    }
}

@Suite("CO-OPS response parsing — ERR-TID-001")
struct CoOpsParsingTests {

    /// THE trap. CO-OPS returns HTTP 200 with an error BODY for an unknown
    /// station, an unsupported interval, or a span past the documented cap.
    /// Checking the status code alone parses an empty prediction list and shows
    /// the user "no windows" instead of an error they could retry or act on.
    @Test("An error body is an error, even on HTTP 200")
    func errorBodyIsDetected() {
        let json = Data(#"{"error":{"message":"Wrong Datum: The supported datums are..."}}"#.utf8)

        #expect(throws: AppError.predictionsUnavailable(stationId: "9414290")) {
            _ = try CoOpsTidePredictionRepository.parse(
                json, stationId: "9414290", datum: "MLLW"
            )
        }
    }

    @Test("A well-formed hilo response maps to extremes")
    func parsesExtremes() throws {
        let json = Data("""
        {"predictions":[
          {"t":"2026-08-06 03:14","v":"0.213","type":"L"},
          {"t":"2026-08-06 09:32","v":"1.812","type":"H"}
        ]}
        """.utf8)

        let extremes = try CoOpsTidePredictionRepository.parse(
            json, stationId: "9414290", datum: "MLLW"
        )

        #expect(extremes.count == 2)
        #expect(extremes[0].kind == .low)
        #expect(extremes[0].heightMeters == 0.213)
        #expect(extremes[1].kind == .high)
        // The datum travels with every row — AP-05 needs it available wherever
        // the height is displayed.
        #expect(extremes.allSatisfy { $0.datum == "MLLW" })
    }

    /// Timestamps are parsed as GMT because every request asks for GMT. If this
    /// used the device zone, every stored extreme would shift by the offset and
    /// the whole derivation would be wrong by hours — silently.
    @Test("Timestamps are interpreted as GMT, not device-local")
    func timestampsAreGMT() throws {
        let json = Data(#"{"predictions":[{"t":"2026-08-06 00:00","v":"1.0","type":"H"}]}"#.utf8)
        let extremes = try CoOpsTidePredictionRepository.parse(
            json, stationId: "9414290", datum: "MLLW"
        )

        var gmt = Calendar(identifier: .gregorian)
        gmt.timeZone = try #require(TimeZone(identifier: "GMT"))
        let parts = gmt.dateComponents([.year, .month, .day, .hour], from: extremes[0].timestamp)

        #expect(parts.year == 2026)
        #expect(parts.month == 8)
        #expect(parts.day == 6)
        #expect(parts.hour == 0)
    }

    /// A row whose type is neither H nor L is malformed. Dropping it beats
    /// guessing: the phase decides segment direction in R-2.1.1, so a guess
    /// produces windows at the opposite tide.
    @Test("Rows with an unknown type are dropped, not guessed")
    func malformedRowsAreDropped() throws {
        let json = Data("""
        {"predictions":[
          {"t":"2026-08-06 03:14","v":"0.2","type":"L"},
          {"t":"2026-08-06 06:00","v":"1.0","type":"X"},
          {"t":"2026-08-06 09:32","v":"1.8"}
        ]}
        """.utf8)

        let extremes = try CoOpsTidePredictionRepository.parse(
            json, stationId: "9414290", datum: "MLLW"
        )
        #expect(extremes.count == 1)
    }

    @Test("An empty prediction list parses to no extremes rather than throwing")
    func emptyListIsNotAnError() throws {
        let json = Data(#"{"predictions":[]}"#.utf8)
        let extremes = try CoOpsTidePredictionRepository.parse(
            json, stationId: "9414290", datum: "MLLW"
        )
        #expect(extremes.isEmpty)
    }
}
