//
//  StationChangeTests.swift
//  TideWindowTests
//
//  G7. "Change station" on Spot Detail. The windows on that screen were made
//  from the old station's tide, and drawing them on the new one's chart, or
//  leaving the old chart up, would send someone to the water at the wrong time.
//  The store is the real one: replacing the old windows is its job.
//

import Foundation
import Testing
@testable import TideWindow

@MainActor
@Suite("Changing a spot's station — E01-F01 AC3 · R-2.1.1", .serialized)
struct StationChangeTests {

    /// Old scores, then the change, then the new scores.
    private static let scored = Date(timeIntervalSince1970: 1_786_000_000)
    private static let changed = scored.addingTimeInterval(60)
    private static let rescored = scored.addingTimeInterval(120)

    private static let old = "9415625"
    private static let new = "9415469"

    private let spot = Spot(
        id: UUID(), name: "Bodega", latitude: 38.3033, longitude: -123.0553,
        status: .active, createdAt: scored, updatedAt: scored, sortIndex: 0, stationId: old
    )

    /// Windows per station. A station that is not listed is one NOAA does not
    /// answer for.
    private struct ByStation: WindowDerivationServicing {
        let windows: [String: [TideWindow]]
        func deriveWindows(for spot: Spot, rule: WindowRule, horizonDays: Int) async throws -> [TideWindow] {
            guard let windows = windows[spot.stationId ?? ""] else {
                throw AppError.predictionsUnavailable(stationId: spot.stationId ?? "")
            }
            return windows
        }
    }

    private func window(startsInHours hours: Double) -> TideWindow {
        let start = Self.scored.addingTimeInterval(hours * 3600)
        return TideWindow(
            id: UUID(), spotId: spot.id, startAt: start, endAt: start.addingTimeInterval(7200),
            midHeightMeters: 1, score: 82, verdict: .go, confidence: .full, status: .scored,
            tideFactor: 1, windFactor: 1, conditionFactor: 1, rationale: "", scoredAt: Self.scored
        )
    }

    private struct Screens {
        let store: SwiftDataWindowRepository
        let spots: MockSpotRepository
        let shownId: UUID
        let picker: StationPickerViewModel
        let list: WindowsViewModel
        let detail: SpotDetailViewModel
    }

    private func open(
        showing shown: TideWindow, status: WindowStatus = .scored, deriving: [String: [TideWindow]]
    ) async throws -> Screens {
        let store = SwiftDataWindowRepository(modelContainer: try AppDatabase.makeInMemoryContainer())
        let id = try #require(try await store.upsert([shown], forSpot: spot.id).first).id
        try await store.setStatus(status, forWindow: id)
        let spots = MockSpotRepository(spots: [spot])
        let rules = MockRuleRepository(rules: [spot.id: RulePresets.lastOfTheEbb()])
        let screens = Screens(
            store: store, spots: spots, shownId: id,
            picker: StationPickerViewModel(
                spotId: spot.id, spots: spots, stationIndex: MockStationIndex(),
                clock: FixedClock(at: Self.changed)
            ),
            list: WindowsViewModel(
                spotRepository: spots, ruleRepository: rules, windowRepository: store,
                derivation: ByStation(windows: deriving), forecast: MockForecastRepository(),
                entitlement: MockEntitlementService(entitlement: .pro),
                stationIndex: MockStationIndex(), clock: FixedClock(at: Self.rescored)
            ),
            detail: SpotDetailViewModel(
                spots: spots, windows: store, rules: rules, stationIndex: MockStationIndex(),
                predictions: MockTidePredictionRepository(
                    extremes: MockTidePredictionRepository.oneDay(from: Self.scored)
                ),
                forecast: MockForecastRepository(), clock: FixedClock(at: Self.rescored)
            )
        )
        await screens.detail.load(spotId: spot.id, focusWindow: id)
        #expect(screens.detail.state.value?.station?.id == Self.old)
        return screens
    }

    private func pick(_ stationId: String, on picker: StationPickerViewModel) async throws {
        await picker.load()
        await picker.select(try #require(picker.state.value?.first { $0.station.id == stationId }))
    }

    @Test("The screen waits for the new station's windows, and then shows them")
    func detailFollows() async throws {
        let next = window(startsInHours: 9)
        let screens = try await open(
            showing: window(startsInHours: 6), deriving: [Self.new: [next]]
        )

        try await pick(Self.new, on: screens.picker)
        await screens.detail.refresh(spotId: spot.id, rescoring: true)
        #expect(screens.detail.state == .loading, "neither the old chart nor a mix of the two")

        await screens.list.refresh(manual: false)
        await screens.detail.refresh(spotId: spot.id)
        #expect(screens.detail.state.value?.station?.id == Self.new)
        #expect(screens.detail.state.value?.window.startAt == next.startAt)
    }

    /// Two changes that land together reach the screen as one.
    @Test("Without an answer from NOAA it says so", arguments: [false, true])
    func detailSaysWhenThereIsNoAnswer(refreshedWhileRescoring: Bool) async throws {
        let screens = try await open(showing: window(startsInHours: 6), deriving: [:])

        try await pick(Self.new, on: screens.picker)
        if refreshedWhileRescoring {
            await screens.detail.refresh(spotId: spot.id, rescoring: true)
        }
        await screens.list.refresh(manual: false)
        await screens.detail.refresh(spotId: spot.id)

        #expect(screens.detail.state == .error(.predictionsUnavailable(stationId: Self.new)))
    }

    /// A window under way is kept through a refresh, because the derivation
    /// never makes one that has begun. Another station's is not.
    @Test("An armed window under way ends with its station")
    func armedWindowUnderWayEnds() async throws {
        let screens = try await open(
            showing: window(startsInHours: -1), status: .armed,
            deriving: [Self.new: [window(startsInHours: 9)]]
        )

        try await pick(Self.new, on: screens.picker)
        await screens.list.refresh(manual: false)

        #expect(try await screens.store.window(id: screens.shownId)?.status == .voided)
        #expect(screens.list.armedWindowWasVoided)
    }

    @Test("Tapping the station already chosen changes nothing")
    func sameStationIsNoChange() async throws {
        let screens = try await open(showing: window(startsInHours: 6), deriving: [:])
        var changes = 0
        screens.picker.onSpotsChanged = { changes += 1 }

        try await pick(Self.old, on: screens.picker)

        #expect(changes == 0)
        #expect(try await screens.spots.fetch(id: spot.id).updatedAt == Self.scored)
    }
}
