//
//  AccessPointsViewModelTests.swift
//  TideWindowTests
//
//  E01-F02 AC1 · AC2 · AC3 · AC4 at the section level.
//
//  The AC that matters most here is ERR-OSM-001's premise: a failure degrades
//  ONE SECTION. That is a claim about ISOLATION, which is why this view model
//  exists separately at all.
//

import Foundation
import Testing
@testable import TideWindow

@MainActor
@Suite("Access point section — E01-F02")
struct AccessPointsViewModelTests {

    private static let epoch = Date(timeIntervalSince1970: 1_786_000_000)

    private var spot: Spot {
        Spot(
            id: UUID(), name: "Bodega Head", latitude: 38.3033, longitude: -123.0553,
            status: .active, createdAt: Self.epoch, updatedAt: Self.epoch,
            sortIndex: 0, stationId: "9415625"
        )
    }

    private func point(_ distance: Double, name: String? = nil) -> AccessPoint {
        AccessPoint(
            id: "node/\(Int(distance))", kind: .parking, name: name,
            latitude: 38.3, longitude: -123.0, distanceMeters: distance,
            attribution: OverpassRequest.attribution, fetchedAt: Self.epoch
        )
    }

    private func makeSUT(
        _ repository: MockAccessPointRepository
    ) -> AccessPointsViewModel {
        AccessPointsViewModel(repository: repository, clock: FixedClock(at: Self.epoch))
    }

    @Test("Points load into .loaded")
    func pointsLoad() async throws {
        let sut = makeSUT(MockAccessPointRepository(points: [point(120, name: "Lot")]))
        await sut.load(for: spot)
        #expect(sut.state.value?.count == 1)
    }

    /// AC1: nothing tagged nearby is EMPTY, which is a different screen from
    /// AC3's error — "OpenStreetMap has nothing here" and "we could not ask"
    /// are different facts about the world.
    @Test("No elements is .empty, never .error")
    func noElementsIsEmpty() async {
        let sut = makeSUT(MockAccessPointRepository(points: []))
        await sut.load(for: spot)
        #expect(sut.state == .empty)
    }

    @Test("A failure is .error, never .empty")
    func failureIsError() async {
        let repository = MockAccessPointRepository()
        await repository.setError(.accessPointsUnavailable)
        let sut = makeSUT(repository)

        await sut.load(for: spot)

        #expect(sut.state == .error(.accessPointsUnavailable))
    }

    /// AC4's footnote appears only when the cap ACTUALLY applied. Shown
    /// unconditionally it would imply a limit the user never hit.
    @Test("The 20-nearest footnote appears only at the cap")
    func cappedFlagOnlyAtTheCap() async {
        let capped = (0..<OverpassAccessPointRepository.maximumPersisted)
            .map { point(Double($0) * 10) }
        let sutCapped = makeSUT(MockAccessPointRepository(points: capped))
        await sutCapped.load(for: spot)
        #expect(sutCapped.wasCapped == true)

        let sutFew = makeSUT(MockAccessPointRepository(points: [point(50)]))
        await sutFew.load(for: spot)
        #expect(sutFew.wasCapped == false)
    }

    /// AC3's Retry. `load` guards on `.idle`, so a retry that did not reset
    /// would silently do nothing — the button would look alive and be inert.
    @Test("Retry re-runs the fetch after a failure")
    func retryReRunsAfterFailure() async throws {
        let repository = MockAccessPointRepository()
        await repository.setError(.accessPointsUnavailable)
        let sut = makeSUT(repository)
        await sut.load(for: spot)
        #expect(await repository.callCount == 1)

        await repository.setError(nil)
        await repository.setPoints([point(90, name: "Lot")])
        await sut.retry(for: spot)

        #expect(await repository.callCount == 2, "a Retry that cannot re-fetch is a dead button")
        #expect(sut.state.value?.count == 1)
    }

    /// A second `load` on an already-loaded section must not re-hit a
    /// volunteer-run service. R-4.2.2 refreshes on a 90-day cadence, not on
    /// every appearance of the view.
    @Test("Loading twice does not issue a second request")
    func loadIsIdempotent() async {
        let repository = MockAccessPointRepository(points: [point(75)])
        let sut = makeSUT(repository)

        await sut.load(for: spot)
        await sut.load(for: spot)

        #expect(await repository.callCount == 1, "Overpass is volunteer-run; do not re-ask on every render")
    }

    /// AC5 at the data level: every point carries its attribution, so the
    /// section cannot render one without it.
    @Test("Loaded points carry their ODbL attribution")
    func loadedPointsCarryAttribution() async throws {
        let sut = makeSUT(MockAccessPointRepository(points: [point(60)]))
        await sut.load(for: spot)
        let first = try #require(sut.state.value?.first)
        #expect(first.attribution == OverpassRequest.attribution)
    }
}
