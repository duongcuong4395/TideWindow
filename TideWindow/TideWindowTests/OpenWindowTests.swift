//
//  OpenWindowTests.swift
//  TideWindowTests
//
//  The other half of G3. A window the user had not armed left the list, and the
//  store, with the first refresh after it began: someone opening the app while
//  the tide was right was not told so. Real store and real derivation, because
//  the two together did it.
//

import Foundation
import Testing
@testable import TideWindow

@MainActor
@Suite("A window that is open now — R-2.3.1", .serialized)
struct OpenWindowTests {

    /// 07:06:40 GMT.
    private static let epoch = Date(timeIntervalSince1970: 1_786_000_000)

    private let spot = Spot(
        id: UUID(), name: "Bodega", latitude: 38.3, longitude: -123.05,
        status: .active, createdAt: epoch.addingTimeInterval(-86_400), updatedAt: epoch.addingTimeInterval(-86_400),
        sortIndex: 0, stationId: "9415625"
    )

    private static func at(_ hours: Double) -> Date { epoch.addingTimeInterval(hours * 3600) }

    /// High at +2 h, low at +8 h: the last 40% of the ebb is +5.6 h to +8 h.
    private static let tides = [-4.0, 2, 8, 14, 20].enumerated().map { index, hours in
        TideExtreme(
            id: UUID(), timestamp: at(hours), heightMeters: index % 2 == 0 ? 0.2 : 1.8,
            kind: index % 2 == 0 ? .low : .high, datum: "MLLW", fetchedAt: epoch
        )
    }

    private var ebb: WindowRule {
        WindowRule(
            id: UUID(), name: "Ebb", presetKey: nil, stagePhase: .falling,
            stageFractionMin: 0.6, stageFractionMax: 1, heightMinMeters: nil, heightMaxMeters: nil,
            gustComfortKnots: 12, gustCutoffKnots: 20, preferredBearingDegrees: nil, bearingArcDegrees: 45,
            cloudMaxPercent: 100, lightPreference: .any, isCustom: false
        )
    }

    private func refresh(_ store: any WindowRepository, at hours: Double, rule: WindowRule? = nil) async -> [RankedWindow] {
        let clock = FixedClock(at: Self.at(hours))
        let list = WindowsViewModel(
            spotRepository: MockSpotRepository(spots: [spot]),
            ruleRepository: MockRuleRepository(rules: [spot.id: rule ?? ebb]),
            windowRepository: store,
            derivation: WindowDerivationService(
                predictions: MockTidePredictionRepository(extremes: Self.tides), clock: clock
            ),
            forecast: MockForecastRepository(), entitlement: MockEntitlementService(entitlement: .pro),
            stationIndex: MockStationIndex(), clock: clock
        )
        await list.load()
        return list.state.value ?? []
    }

    private func store() throws -> SwiftDataWindowRepository {
        SwiftDataWindowRepository(modelContainer: try AppDatabase.makeInMemoryContainer())
    }

    private func ids(_ list: [RankedWindow], startingAt hours: Double) -> [UUID] {
        list.filter { abs($0.window.startAt.timeIntervalSince(Self.at(hours))) < 1 }.map(\.id)
    }

    // MARK: - The list

    @Test("It stays in the list until it ends, under the same id")
    func staysUntilItEnds() async throws {
        let store = try store()
        let before = ids(await refresh(store, at: 5), startingAt: 5.6)
        #expect(before.count == 1)

        #expect(ids(await refresh(store, at: 6), startingAt: 5.6) == before)
        #expect(ids(await refresh(store, at: 7.9), startingAt: 5.6) == before)

        #expect(ids(await refresh(store, at: 8), startingAt: 5.6).isEmpty)
        #expect(try await store.window(id: before[0]) == nil)
    }

    @Test("It is found by a first refresh that comes after it began")
    func foundLate() async throws {
        #expect(ids(await refresh(try store(), at: 7), startingAt: 5.6).count == 1)
    }

    /// The refresh makes it, and the armed one is held on to as well.
    @Test("Armed, it is listed once and stays armed")
    func armedIsListedOnce() async throws {
        let store = try store()
        let id = try #require(ids(await refresh(store, at: 5), startingAt: 5.6).first)
        try await store.setStatus(.armed, forWindow: id)

        let list = await refresh(store, at: 6)

        #expect(ids(list, startingAt: 5.6) == [id])
        #expect(list.first?.window.status == .armed)
    }

    @Test("A rule that no longer makes it takes it off the list")
    func newRuleRemovesIt() async throws {
        let store = try store()
        _ = await refresh(store, at: 5)
        var flood = ebb
        flood.stagePhase = .rising

        #expect(ids(await refresh(store, at: 6, rule: flood), startingAt: 5.6).isEmpty)
    }

    // MARK: - What the row says

    private func ranked(from start: Double, to end: Double) -> RankedWindow {
        RankedWindow(window: TideWindow(
            id: UUID(), spotId: spot.id, startAt: Self.at(start), endAt: Self.at(end),
            midHeightMeters: 1, score: 82, verdict: .go, confidence: .full, status: .scored,
            tideFactor: 1, windFactor: 1, conditionFactor: 1, rationale: "", scoredAt: Self.epoch
        ), spotName: "Bodega")
    }

    @Test("The row says so from the minute it opens to the minute it ends", arguments: [
        (0.99, false), (1, true), (2.99, true), (3, false),
    ])
    func rowSaysOpen(hours: Double, isOpen: Bool) {
        let row = WindowRow(ranked: ranked(from: 1, to: 3), isFirst: true)
        let now = Self.at(hours)

        #expect(row.when(now: now).hasPrefix("Open now") == isOpen)
        #expect(row.when(now: now).hasSuffix(row.when(now: Self.at(-1))), "both ends stay on the row")
        #expect(row.accessibilityValue(now: now).contains("Open now") == isOpen)
    }

    /// 23:06 yesterday to 09:06 today, GMT.
    @Test("One that began last night is listed under today")
    func overnightIsToday() {
        let list = [ranked(from: -8, to: 2), ranked(from: 5, to: 7)]

        #expect(WindowsView.startsNewDay(at: 1, in: list, now: Self.epoch) == false)
        #expect(WindowsView.startsNewDay(at: 1, in: list, now: Self.at(-9)), "before it opens it is yesterday's")
    }
}
