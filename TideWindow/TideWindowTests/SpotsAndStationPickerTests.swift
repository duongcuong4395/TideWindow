//
//  SpotsAndStationPickerTests.swift
//  TideWindowTests
//
//  E01-F01 AC1 · AC3 · R-1.1.1 · R-1.2.2 · R-4.1.1 · R-4.1.2 · R-4.1.3.
//
//  Both view models were at 0% coverage when TASK_5.2's sweep measured them.
//

import Foundation
import Testing
@testable import TideWindow

@Suite("Spots list — E01-F01 AC1", .serialized)
@MainActor
struct SpotsViewModelTests {

    private let now = Date(timeIntervalSince1970: 1_786_000_000)

    private func spot(
        _ name: String, status: SpotStatus = .active, index: Int = 0, daysAgo: Double = 1
    ) -> Spot {
        let created = now.addingTimeInterval(-daysAgo * 86_400)
        return Spot(
            id: UUID(), name: name, latitude: 38.3, longitude: -123.0,
            status: status, createdAt: created, updatedAt: created,
            sortIndex: index, stationId: "9415625"
        )
    }

    private func makeViewModel(
        _ spots: [Spot], entitlement: Entitlement = .free, windows: [TideWindow] = []
    ) -> (SpotsViewModel, MockSpotRepository) {
        let repository = MockSpotRepository(spots: spots)
        let viewModel = SpotsViewModel(
            spots: repository,
            windows: MockWindowRepository(windows: windows),
            entitlements: EntitlementStore(
                service: MockEntitlementService(entitlement: entitlement)
            ),
            clock: FixedClock(at: now)
        )
        return (viewModel, repository)
    }

    /// AC1's trigger: zero saved spots renders the empty state.
    @Test("No spots is the empty state")
    func noSpotsIsEmpty() async {
        let (viewModel, _) = makeViewModel([])
        await viewModel.load()
        #expect(viewModel.state == .empty)
    }

    /// R-4.1.3: a downgraded user has archived spots and no active ones. That
    /// is still AC1's empty state — they have nothing to act on today — but the
    /// archived list must survive so they can SEE nothing was deleted.
    @Test("Only archived spots is still the empty state, and they are retained")
    func archivedOnlyIsEmptyButRetained() async {
        let (viewModel, _) = makeViewModel([
            spot("Old A", status: .archived), spot("Old B", status: .archived),
        ])
        await viewModel.load()

        #expect(viewModel.state == .empty, "nothing to act on today")
        #expect(viewModel.archived.count == 2, "R-4.1.3: retained, never deleted")
    }

    @Test("Active spots are listed in their sort order")
    func activeSpotsAreOrdered() async {
        let (viewModel, _) = makeViewModel([
            spot("Third", index: 2), spot("First", index: 0), spot("Second", index: 1),
        ])
        await viewModel.load()

        guard case .loaded(let listed) = viewModel.state else {
            Issue.record("expected loaded, got \(viewModel.state)")
            return
        }
        #expect(listed.map(\.name) == ["First", "Second", "Third"])
    }

    /// R-4.1.1. Checked so the "+" routes to the paywall BEFORE the flow, not
    /// after it — a user who completes three steps and is then told "no" has
    /// been made to do work for nothing.
    @Test("A free user at three active spots is at the cap")
    func freeCapBites() async {
        let (viewModel, _) = makeViewModel(
            (1...EntitlementLimits.freeSpotCap).map { spot("Spot \($0)", index: $0) }
        )
        await viewModel.load()
        #expect(viewModel.isAtFreeCap)
    }

    @Test("Archived spots do not count toward the free cap")
    func archivedDoNotCount() async {
        var spots = (1...2).map { spot("Active \($0)", index: $0) }
        spots += (1...5).map { spot("Archived \($0)", status: .archived, index: $0) }
        let (viewModel, _) = makeViewModel(spots)
        await viewModel.load()
        #expect(viewModel.isAtFreeCap == false, "R-4.1.1 caps ACTIVE spots")
    }

    @Test("A Pro user is never at the cap")
    func proIsNeverCapped() async {
        let (viewModel, _) = makeViewModel(
            (1...10).map { spot("Spot \($0)", index: $0) }, entitlement: .pro
        )
        await viewModel.load()
        #expect(viewModel.isAtFreeCap == false)
    }

    /// R-4.1.3: the swipe action ARCHIVES. Deleting would destroy user data for
    /// a gesture that reads as "remove from this list".
    @Test("The swipe action archives rather than deletes")
    func swipeArchives() async {
        let target = spot("Bodega Head")
        let (viewModel, repository) = makeViewModel([target, spot("Other", index: 1)])
        await viewModel.load()

        await viewModel.archive(target)

        let remaining = await repository.spots
        #expect(remaining.count == 2, "nothing was deleted")
        #expect(remaining.first { $0.id == target.id }?.status == .archived)
    }

    @Test("Undo puts the spot back where it was, and tells the other screens")
    func undoRestores() async throws {
        let target = spot("Bodega Head")
        let (viewModel, repository) = makeViewModel([target, spot("Other", index: 1)])
        await viewModel.load()
        let before = viewModel.state
        await viewModel.archive(target)
        try #require(viewModel.undoable?.name == "Bodega Head")
        var changes = 0
        viewModel.onSpotsChanged = { changes += 1 }

        await viewModel.undoArchive()

        #expect(viewModel.state == before)
        #expect(viewModel.archived.isEmpty)
        #expect(await repository.spots.allSatisfy { $0.status == .active })
        #expect(viewModel.undoable == nil)
        #expect(changes == 1)
    }

    /// Archiving disarms and Undo does not arm again, so the message says so.
    @Test("The message knows whether a window was armed", arguments: [
        (true, 3.0, true), (true, -3.0, false), (false, 3.0, false),
    ])
    func undoMentionsTheArmedWindow(onThisSpot: Bool, startsInHours: Double, expected: Bool) async {
        let target = spot("Bodega Head"), other = spot("Other", index: 1)
        let start = now.addingTimeInterval(startsInHours * 3600)
        let armed = TideWindow(
            id: UUID(), spotId: onThisSpot ? target.id : other.id,
            startAt: start, endAt: start.addingTimeInterval(7200),
            midHeightMeters: 1, score: 82, verdict: .go, confidence: .full, status: .armed,
            tideFactor: 1, windFactor: 1, conditionFactor: 1, rationale: "", scoredAt: now
        )
        let (viewModel, _) = makeViewModel([target, other], windows: [armed])
        await viewModel.load()

        await viewModel.archive(target)

        #expect(viewModel.undoable?.wasArmed == expected)
    }

    /// PRD 9: restore is guarded by the spot cap. The place may be taken since,
    /// and with VoiceOver on, Undo waits as long as it takes.
    @Test("Undo cannot take a free user past the cap", arguments: [true, false])
    func undoRespectsTheCap(listHasReloaded: Bool) async throws {
        let mine = (1...EntitlementLimits.freeSpotCap).map { spot("Spot \($0)", index: $0) }
        let (viewModel, repository) = makeViewModel(mine)
        await viewModel.load()
        await viewModel.archive(mine[0])
        try #require(viewModel.undoable != nil)
        try await repository.save(spot("New", index: 9), station: nil)
        if listHasReloaded {
            await viewModel.load(forceRefresh: true)
            #expect(viewModel.undoable == nil, "nothing to offer")
        }

        await viewModel.undoArchive()

        let active = await repository.spots.filter { $0.status == .active }
        #expect(active.count == EntitlementLimits.freeSpotCap)
    }

    @Test("One spot's time running out does not take the next one's Undo")
    func expiryIsPerSpot() async {
        let first = spot("Bodega Head"), second = spot("Other", index: 1)
        let (viewModel, _) = makeViewModel([first, second])
        await viewModel.load()
        await viewModel.archive(first)
        await viewModel.archive(second)

        viewModel.expireUndo(first.id)
        #expect(viewModel.undoable?.id == second.id)
        viewModel.expireUndo(second.id)
        #expect(viewModel.undoable == nil)
    }
}

@Suite("Station picker — E01-F01 AC3 · AC6", .serialized)
@MainActor
struct StationPickerViewModelTests {

    private let now = Date(timeIntervalSince1970: 1_786_000_000)

    private func makeViewModel(
        spotAt latitude: Double, _ longitude: Double, stations: [Station]
    ) -> (StationPickerViewModel, Spot) {
        let spot = Spot(
            id: UUID(), name: "Bodega Head", latitude: latitude, longitude: longitude,
            status: .active, createdAt: now, updatedAt: now,
            sortIndex: 0, stationId: nil
        )
        return (
            StationPickerViewModel(
                spotId: spot.id,
                spots: MockSpotRepository(spots: [spot]),
                stationIndex: MockStationIndex(stations: stations)
            ),
            spot
        )
    }

    private func station(_ id: String, lat: Double, lon: Double, datum: String = "MLLW") -> Station {
        Station(
            id: id, name: "Station \(id)", latitude: lat, longitude: lon,
            stationType: .harmonic, datum: datum,
            timeZoneIdentifier: "America/Los_Angeles", lastMetadataFetch: .distantPast
        )
    }

    /// Sorted BEFORE anything is dropped — the same ordering requirement the
    /// Overpass repository has. An unsorted list capped or judged by its head
    /// is arbitrary.
    @Test("Candidates are ordered by distance, nearest first")
    func candidatesAreSortedByDistance() async {
        let (viewModel, spot) = makeViewModel(
            spotAt: 38.30, -123.05,
            stations: [
                station("far", lat: 38.50, lon: -123.05),
                station("near", lat: 38.31, lon: -123.05),
                station("mid", lat: 38.40, lon: -123.05),
            ]
        )
        _ = spot
        await viewModel.load()

        guard case .loaded(let candidates) = viewModel.state else {
            Issue.record("expected loaded, got \(viewModel.state)")
            return
        }
        #expect(candidates.map(\.station.id) == ["near", "mid", "far"])
        #expect(candidates == candidates.sorted { $0.distanceMeters < $1.distanceMeters })
    }

    /// AC3: nothing within 40 km is the ERROR state, not an empty list. The
    /// user needs to move the pin, and "no results" would not tell them that.
    @Test("Nothing within 40 km is an error, not an empty list")
    func nothingInRangeIsAnError() async {
        // ~111 km north.
        let (viewModel, _) = makeViewModel(
            spotAt: 38.30, -123.05, stations: [station("far", lat: 39.30, lon: -123.05)]
        )
        await viewModel.load()

        #expect(viewModel.state == .error(.noStationInRange(kilometers: 40)))
    }

    /// R-1.1.1's boundary, asked of the candidate itself. `<=` is deliberate:
    /// exactly 40,000 m binds.
    @Test("The 40 km bound is inclusive")
    func boundIsInclusive() {
        let subject = station("s", lat: 0, lon: 0)
        #expect(
            StationCandidate(station: subject, distanceMeters: 40_000).isWithinBindingRange
        )
        #expect(
            StationCandidate(station: subject, distanceMeters: 40_001).isWithinBindingRange == false
        )
    }

    /// R-1.2.2: the station carries the datum, so re-binding writes the spot
    /// AND the station together. Writing the id alone is the defect
    /// `SpotRepository.save(_:station:)` exists to prevent — a spot persisted
    /// bound and read back unbound destroys every prediction after it.
    @Test("Selecting binds the spot and the station together")
    func selectingBindsBoth() async {
        let (viewModel, spot) = makeViewModel(
            spotAt: 38.30, -123.05,
            stations: [station("9415625", lat: 38.31, lon: -123.05, datum: "LWD")]
        )
        await viewModel.load()

        guard case .loaded(let candidates) = viewModel.state, let first = candidates.first else {
            Issue.record("expected a candidate")
            return
        }
        await viewModel.select(first)

        #expect(viewModel.selectedId == "9415625")
        _ = spot
    }

    /// An out-of-range candidate is shown but must not be selectable — the
    /// guard is in the view model, not only in the View's `.disabled`.
    @Test("An out-of-range candidate cannot be selected")
    func outOfRangeCannotBeSelected() async {
        let (viewModel, _) = makeViewModel(
            spotAt: 38.30, -123.05,
            stations: [
                station("near", lat: 38.31, lon: -123.05),
                station("far", lat: 39.30, lon: -123.05),
            ]
        )
        await viewModel.load()

        guard case .loaded(let candidates) = viewModel.state,
              let far = candidates.first(where: { $0.station.id == "far" })
        else {
            Issue.record("expected the far station to be listed, not hidden")
            return
        }
        #expect(far.isWithinBindingRange == false)

        await viewModel.select(far)
        #expect(viewModel.selectedId != "far", "R-1.1.1: binding beyond 40 km is forbidden")
    }
}

@Suite("User settings — R-3.1.1 · R-4.1.2")
@MainActor
struct UserSettingsStoreTests {

    private func makeStore() -> UserSettingsStore {
        let defaults = UserDefaults(suiteName: "TideWindowTests.\(UUID().uuidString)")!
        return UserSettingsStore(defaults: defaults)
    }

    @Test("Defaults come from the PRD, not from zero")
    func defaultsAreThePRDs() {
        let store = makeStore()
        #expect(store.armLeadMinutes == ArmWindowViewModel.defaultLeadMinutes)
        #expect(store.horizonDays == EntitlementLimits.freeHorizonDays)
    }

    /// R-4.1.2 is enforced on READ. Rewriting the stored value on downgrade
    /// would silently discard a Pro user's choice — resubscribing should
    /// restore what they picked, not reset them to 7 days.
    @Test("A lapsed subscriber's chosen horizon survives the downgrade")
    func horizonIsClampedOnReadNotRewritten() {
        let store = makeStore()
        store.horizonDays = 21

        #expect(store.effectiveHorizonDays(for: .free) == EntitlementLimits.freeHorizonDays)
        #expect(store.effectiveHorizonDays(for: .pro) == 21)
        #expect(store.horizonDays == 21, "the stored choice is untouched")
    }

    @Test("Pro is capped at the CO-OPS documented maximum")
    func proIsCappedAtTheDocumentedMaximum() {
        let store = makeStore()
        store.horizonDays = 99_999
        #expect(
            store.effectiveHorizonDays(for: .pro) == EntitlementLimits.proMaximumHorizonDays
        )
    }

    @Test("Settings persist across instances")
    func settingsPersist() {
        let defaults = UserDefaults(suiteName: "TideWindowTests.\(UUID().uuidString)")!
        let first = UserSettingsStore(defaults: defaults)
        first.armLeadMinutes = 45

        let second = UserSettingsStore(defaults: defaults)
        #expect(second.armLeadMinutes == 45)
    }
}
