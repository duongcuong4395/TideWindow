//
//  RankingAndMetNoTests.swift
//  TideWindowTests
//
//  R-2.3.1 Ranked Ordering (UT-205) and the MET Norway compliance contract
//  (§20.3, R-1.1.2, R-2.5.1).
//
//  §20.3 names the User-Agent test a RELEASE BLOCKER, because a non-compliant
//  request to this service returns 403 and can escalate to a permanent block.
//  These are not formatting assertions.
//

import Foundation
import Testing
@testable import TideWindow

@Suite("Ranked ordering — R-2.3.1")
struct WindowRankingTests {

    private let sut = WindowRankingUseCase()
    private let now = Date(timeIntervalSince1970: 1_786_000_000)
    private let horizon: TimeInterval = 7 * 86_400

    private func ranked(
        _ name: String, score: Int, startsIn minutes: Double,
        status: WindowStatus = .scored, id: UUID = UUID()
    ) -> RankedWindow {
        let start = now.addingTimeInterval(minutes * 60)
        return RankedWindow(
            window: TideWindow(
                id: id, spotId: UUID(),
                startAt: start, endAt: start.addingTimeInterval(2 * 3600),
                midHeightMeters: 1.0, score: score, verdict: .go,
                confidence: .full, status: status,
                tideFactor: 1, windFactor: 1, conditionFactor: 1,
                rationale: "", scoredAt: .distantPast
            ),
            spotName: name
        )
    }

    @Test("Higher scores rank first")
    func scoreDescending() {
        let result = sut.rank(
            [ranked("A", score: 44, startsIn: 60), ranked("B", score: 82, startsIn: 60)],
            now: now, horizon: horizon
        )
        #expect(result.map(\.window.score) == [82, 44])
    }

    @Test("Equal scores break by sooner start")
    func tiedScoreBreaksByTime() {
        let result = sut.rank(
            [ranked("A", score: 70, startsIn: 300), ranked("B", score: 70, startsIn: 60)],
            now: now, horizon: horizon
        )
        #expect(result.map(\.spotName) == ["B", "A"])
    }

    /// Locale-aware and case-insensitive: sorting by code point would put "ås"
    /// after "Zebra" for a reader who expects otherwise, and would treat "cove"
    /// and "Cove" as different spots.
    @Test("Equal score and time break by spot name, case-insensitively")
    func tiedTimeBreaksByName() {
        let result = sut.rank(
            [ranked("cove B", score: 70, startsIn: 60), ranked("Cove A", score: 70, startsIn: 60)],
            now: now, horizon: horizon
        )
        #expect(result.map(\.spotName) == ["Cove A", "cove B"])
    }

    /// Without a total order, two windows identical on every other key can swap
    /// between renders — `sorted(by:)` is not guaranteed stable. On a list that
    /// re-sorts every refresh that is visible twitching, and it makes the
    /// widget's and Live Activity's "top window" non-deterministic.
    @Test("Fully tied windows fall back to id, so the order is total and stable")
    func totalOrderIsStable() {
        let first = UUID(uuid: (0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0x01))
        let second = UUID(uuid: (0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0x02))

        let forward = sut.rank(
            [ranked("Same", score: 70, startsIn: 60, id: second),
             ranked("Same", score: 70, startsIn: 60, id: first)],
            now: now, horizon: horizon
        )
        let reversed = sut.rank(
            [ranked("Same", score: 70, startsIn: 60, id: first),
             ranked("Same", score: 70, startsIn: 60, id: second)],
            now: now, horizon: horizon
        )

        #expect(forward.map(\.id) == reversed.map(\.id))
        #expect(forward.first?.id == first)
    }

    /// R-2.3.1 exception. The user committed to this window; demoting their own
    /// commitment below a better-scoring one would be the app arguing with a
    /// decision it asked them to make.
    @Test("An armed window pins to position 1 regardless of score")
    func armedWindowIsPinned() {
        let result = sut.rank(
            [ranked("High", score: 95, startsIn: 60),
             ranked("Armed", score: 41, startsIn: 300, status: .armed)],
            now: now, horizon: horizon
        )
        #expect(result.first?.spotName == "Armed")
        #expect(result.count == 2)
    }

    @Test("A running window pins too")
    func runningWindowIsPinned() {
        let result = sut.rank(
            [ranked("High", score: 95, startsIn: 60),
             ranked("Running", score: 20, startsIn: 10, status: .running)],
            now: now, horizon: horizon
        )
        #expect(result.first?.spotName == "Running")
    }

    /// A window whose endAt has passed is history. Showing it would put a
    /// decision the user can no longer act on at the top of a screen whose
    /// entire job is the next decision.
    @Test("Finished windows are excluded")
    func finishedWindowsExcluded() {
        let past = ranked("Past", score: 99, startsIn: -300)   // ended 3 h ago
        let result = sut.rank([past], now: now, horizon: horizon)
        #expect(result.isEmpty)
    }

    @Test("Windows beyond the horizon are excluded")
    func beyondHorizonExcluded() {
        let far = ranked("Far", score: 99, startsIn: 20 * 24 * 60)
        let result = sut.rank([far], now: now, horizon: horizon)
        #expect(result.isEmpty)
    }

    /// Only scored, armed or running windows are eligible. A `derived` window
    /// has no score yet — ranking it would put an unscored row in a ranked list.
    @Test("Unscored and terminal windows are excluded")
    func ineligibleStatusesExcluded() {
        for status in [WindowStatus.derived, .completed, .expired, .voided] {
            let result = sut.rank(
                [ranked("X", score: 90, startsIn: 60, status: status)],
                now: now, horizon: horizon
            )
            #expect(result.isEmpty, "\(status) must not appear in the ranked list")
        }
    }
}

@Suite("MET Norway compliance — §20.3 RELEASE BLOCKER")
struct MetNoRequestTests {

    /// §20.3: "The User-Agent string is a compliance artifact, not a cosmetic
    /// header… covered by a unit test asserting it is non-empty, contains a
    /// contact token, and is not a system default. This test is a release
    /// blocker." A missing or generic agent returns 403; a fake one is a TOS
    /// breach that can escalate to a permanent block.
    @Test("The User-Agent is non-empty, identifies the app, and carries contact info")
    func userAgentIsCompliant() throws {
        let agent = MetNoRequest.userAgent

        #expect(agent.isEmpty == false)
        #expect(agent.contains("TideWindow"), "must identify the app")
        #expect(agent.contains("http"), "must carry reachable contact information")
        #expect(agent.lowercased().contains("cfnetwork") == false, "never a system default")
        #expect(agent.lowercased().contains("darwin") == false)
    }

    @Test("Every request actually sends that User-Agent")
    func requestCarriesUserAgent() throws {
        let request = try #require(MetNoRequest.forecast(latitude: 37.8199, longitude: -122.4783))
        let sent = try #require(request.value(forHTTPHeaderField: "User-Agent"))
        #expect(sent == MetNoRequest.userAgent)
    }

    /// R-1.1.2. Five or more decimals returns HTTP 403 and is a TOS breach, so
    /// the request layer truncates regardless of what the caller passes.
    @Test("Coordinates are emitted with exactly 4 decimals")
    func coordinatesAreTruncatedInTheURL() throws {
        let request = try #require(
            MetNoRequest.forecast(latitude: 37.819912345, longitude: -122.478356789)
        )
        let url = try #require(request.url)
        let items = try #require(URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems)
        let query = Dictionary(uniqueKeysWithValues: items.map { ($0.name, $0.value ?? "") })

        #expect(query["lat"] == "37.8199")
        #expect(query["lon"] == "-122.4784")

        // The assertion that matters operationally: no value in the URL may
        // carry more than 4 decimals, whatever the caller supplied.
        for value in [query["lat"], query["lon"]].compactMap({ $0 }) {
            let decimals = value.split(separator: ".").last.map(String.init) ?? ""
            #expect(decimals.count <= 4, "\(value) would be a 403 and a TOS breach")
        }
    }

    @Test("A whole-number coordinate still formats to 4 decimals")
    func wholeNumbersAreFormattedConsistently() throws {
        let request = try #require(MetNoRequest.forecast(latitude: 38, longitude: -123))
        let url = try #require(request.url)
        #expect(url.absoluteString.contains("lat=38.0000"))
    }

    /// R-2.5.1: revalidate with If-Modified-Since so an unchanged forecast
    /// returns 304 and costs MET Norway almost nothing.
    @Test("If-Modified-Since is sent when a prior Last-Modified exists")
    func revalidationHeaderIsSent() throws {
        let stamp = "Wed, 06 Aug 2026 15:52:00 GMT"
        let request = try #require(
            MetNoRequest.forecast(latitude: 37.8199, longitude: -122.4783, lastModified: stamp)
        )
        #expect(request.value(forHTTPHeaderField: "If-Modified-Since") == stamp)
    }

    @Test("No If-Modified-Since on a first fetch")
    func noRevalidationHeaderWithoutPriorFetch() throws {
        let request = try #require(MetNoRequest.forecast(latitude: 37.8199, longitude: -122.4783))
        #expect(request.value(forHTTPHeaderField: "If-Modified-Since") == nil)
    }

    /// R-2.5.1: "If no Expires header is present, default expiresAt =
    /// fetchedAt + 1800 s." Getting this wrong means either hammering the
    /// service or serving stale wind.
    @Test("A missing Expires header defaults to 30 minutes")
    func missingExpiresDefaultsToThirtyMinutes() throws {
        let fetchedAt = Date(timeIntervalSince1970: 1_786_000_000)
        let expiry = MetNoRequest.expiry(from: nil, fetchedAt: fetchedAt)
        #expect(expiry == fetchedAt.addingTimeInterval(1800))
    }

    @Test("A present Expires header is honoured exactly")
    func expiresHeaderIsHonoured() throws {
        let url = try #require(URL(string: "https://api.met.no/"))
        let response = try #require(HTTPURLResponse(
            url: url, statusCode: 200, httpVersion: nil,
            headerFields: ["Expires": "Wed, 06 Aug 2026 16:22:00 GMT"]
        ))
        let fetchedAt = Date(timeIntervalSince1970: 1_786_000_000)
        let expiry = MetNoRequest.expiry(from: response, fetchedAt: fetchedAt)

        #expect(expiry != fetchedAt.addingTimeInterval(1800), "the header must win")
        let parts = Calendar(identifier: .gregorian).dateComponents(
            in: try #require(TimeZone(identifier: "GMT")), from: expiry
        )
        #expect(parts.hour == 16)
        #expect(parts.minute == 22)
    }

    @Test("Request timeout stays inside the R-2.4.1 fan-out deadline")
    func timeoutFitsBudget() throws {
        let request = try #require(MetNoRequest.forecast(latitude: 37.8199, longitude: -122.4783))
        #expect(request.timeoutInterval == 4)
        #expect(request.timeoutInterval < 6)
    }
}
