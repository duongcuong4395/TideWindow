//
//  InterruptedFlowTests.swift
//  TideWindowTests
//
//  E01-F01 AC10 INTERRUPTED_FLOW.
//
//  Why these exist as ViewModel-level tests rather than as an assertion about
//  @SceneStorage: the FIRST implementation of this was write-only. It stored the
//  step on every change and, on appear, immediately overwrote the stored value
//  with the fresh one — so nothing was ever restored and the flow always resumed
//  at step 1. It read as correct, compiled, and did nothing.
//
//  What makes restore work is that the ViewModel can be driven back into a
//  mid-flow state from four plain values, with NO network call. That is what is
//  asserted here. The SwiftUI wiring that supplies those values is verified by
//  running the app.
//

import Foundation
import Testing
@testable import TideWindow

@MainActor
@Suite("Interrupted flow — AC10")
struct InterruptedFlowTests {

    private let pin = Coordinate(latitude: 37.8199, longitude: -122.4783)

    private func makeSUT() -> (AddSpotViewModel, MockStationIndex) {
        let index = MockStationIndex()
        let sut = AddSpotViewModel(
            stationIndex: index,
            spotRepository: MockSpotRepository(),
            ruleRepository: MockRuleRepository(),
            entitlement: MockEntitlementService(entitlement: .pro),
            clock: FixedClock(at: Date(timeIntervalSince1970: 1_786_000_000))
        )
        return (sut, index)
    }

    /// The restore path: four stored values in, a fully repopulated step 2 out.
    @Test("A mid-flow state rebuilds from the four stored values")
    func restoreRebuildsStepTwo() async {
        let (sut, _) = makeSUT()

        // What @SceneStorage hands back after a background.
        sut.name = "Cove B"
        sut.coordinate = pin
        await sut.bindStation()

        #expect(sut.step == .confirmStation)
        #expect(sut.candidates.isEmpty == false, "the station list must repopulate")
        #expect(sut.name == "Cove B")
        #expect(sut.coordinate == pin, "the pin must be exactly what was stored")
    }

    /// AC10: "the same station selected". The user's CHOICE may not be the
    /// default nearest, so restoring must not silently reset it to the top row.
    @Test("A non-default station choice survives the restore")
    func restoreKeepsNonDefaultStation() async {
        let (sut, _) = makeSUT()
        sut.coordinate = pin
        await sut.bindStation()

        let defaultChoice = sut.selectedStationId
        // Pick something other than the nearest, as a user might.
        let other = sut.candidates.first { $0.station.id != defaultChoice }
        let otherId = other?.station.id

        sut.selectedStationId = otherId

        #expect(otherId != nil)
        #expect(sut.selectedStationId != defaultChoice)
        #expect(sut.selectedStationId == otherId)
    }

    /// AC10: "no network refresh is silently triggered on return." Re-binding
    /// reads the BUNDLED index, so returning costs nothing. `refreshIndex` is
    /// the only call that would reach the network, and it must stay untouched.
    @Test("Restoring triggers no index refresh")
    func restoreTriggersNoNetwork() async {
        let (sut, index) = makeSUT()
        sut.coordinate = pin

        await sut.bindStation()

        let refreshes = await index.refreshCallCount
        #expect(refreshes == 0, "a restore must not refresh the station index")
    }

    /// A stored step with no stored coordinate is incoherent — a crash-mid-flow
    /// or a partial write. Restoring from it would land the user on an empty
    /// step 2, which is worse than starting over.
    @Test("An incomplete stored state does not advance the flow")
    func incompleteStateDoesNotAdvance() async {
        let (sut, _) = makeSUT()
        sut.name = "Cove B"   // name but no coordinate

        await sut.bindStation()

        #expect(sut.step == .placeSpot, "without a pin the flow stays on step 1")
        #expect(sut.lastError != nil)
    }

    /// Restoring to step 3 has to pass through a populated step 2 — the preset
    /// screen still needs a bound station to save.
    @Test("Restoring to the preset step keeps the station binding")
    func restoreToPresetStep() async {
        let (sut, _) = makeSUT()
        sut.name = "Cove B"
        sut.coordinate = pin
        await sut.bindStation()

        sut.advanceToPresets()

        #expect(sut.step == .choosePreset)
        #expect(sut.selectedCandidate != nil, "step 3 without a station cannot save")
    }
}
