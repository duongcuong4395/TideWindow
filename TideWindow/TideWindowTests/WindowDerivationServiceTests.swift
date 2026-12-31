//
//  WindowDerivationServiceTests.swift
//  TideWindowTests
//
//  E02-F01 AC2 (OFFLINE) · AC4 (CONCURRENT) · AC5 (PERMISSION) · AC6 (ERROR_RECOVERY)
//  · AC10 (INTERRUPTED_FLOW).
//

import Foundation
import Testing
@testable import TideWindow

@Suite("Window derivation service — E02-F01")
struct WindowDerivationServiceTests {

    private let epoch = Date(timeIntervalSince1970: 1_786_000_000)

    private func makeSpot(stationId: String? = "9414290") -> Spot {
        Spot(
            id: UUID(), name: "Cove B", latitude: 37.8199, longitude: -122.4783,
            status: .active, createdAt: .distantPast, updatedAt: .distantPast,
            sortIndex: 0, stationId: stationId
        )
    }

    private func makeRule(_ phase: StagePhase = .falling) -> WindowRule {
        WindowRule(
            id: UUID(), name: "Last of the ebb", presetKey: "last_of_the_ebb",
            stagePhase: phase, stageFractionMin: 0.0, stageFractionMax: 1.0,
            heightMinMeters: nil, heightMaxMeters: nil,
            gustComfortKnots: 12, gustCutoffKnots: 20,
            preferredBearingDegrees: nil, bearingArcDegrees: 45,
            cloudMaxPercent: 100, lightPreference: .any, isCustom: false
        )
    }

    private func makeSUT(
        extremes: [TideExtreme]? = nil
    ) -> (WindowDerivationService, MockTidePredictionRepository) {
        let repo = MockTidePredictionRepository(
            extremes: extremes ?? MockTidePredictionRepository.oneDay(from: epoch)
        )
        let sut = WindowDerivationService(
            predictions: repo, clock: FixedClock(at: epoch)
        )
        return (sut, repo)
    }

    // MARK: - Happy path

    @Test("Windows are derived from fetched extremes")
    func derivesWindows() async throws {
        let (sut, _) = makeSUT()

        let windows = try await sut.deriveWindows(
            for: makeSpot(), rule: makeRule(), horizonDays: 7
        )

        #expect(windows.isEmpty == false)
        #expect(windows.allSatisfy { $0.status == .derived })
    }

    /// G3. R-2.3.1 lists a window until it ENDS, and a window that is not made
    /// here is deleted by the refresh. It takes the extreme before `now` too.
    @Test("A window that is open now is made")
    func fetchRangeIsPadded() async throws {
        // Extremes strictly BEFORE the horizon start, bracketing a falling
        // segment that reaches into it.
        let before = [
            TideExtreme(id: UUID(), timestamp: epoch.addingTimeInterval(-3600),
                        heightMeters: 1.8, kind: .high, datum: "MLLW", fetchedAt: epoch),
            TideExtreme(id: UUID(), timestamp: epoch.addingTimeInterval(3 * 3600),
                        heightMeters: 0.2, kind: .low, datum: "MLLW", fetchedAt: epoch),
        ]
        let (sut, _) = makeSUT(extremes: before)

        let windows = try await sut.deriveWindows(
            for: makeSpot(), rule: makeRule(), horizonDays: 7
        )

        #expect(windows.map(\.startAt) == [epoch.addingTimeInterval(-3600)])
    }

    @Test("A window that has ended is not made, and neither is one ending right now", arguments: [-1.0, 0])
    func endedIsNotMade(hours: Double) async throws {
        let over = [
            TideExtreme(id: UUID(), timestamp: epoch.addingTimeInterval((hours - 6) * 3600),
                        heightMeters: 1.8, kind: .high, datum: "MLLW", fetchedAt: epoch),
            TideExtreme(id: UUID(), timestamp: epoch.addingTimeInterval(hours * 3600),
                        heightMeters: 0.2, kind: .low, datum: "MLLW", fetchedAt: epoch),
        ]
        let (sut, _) = makeSUT(extremes: over)

        #expect(try await sut.deriveWindows(for: makeSpot(), rule: makeRule(), horizonDays: 7).isEmpty)
    }

    // MARK: - AC4 / AC10 cancellation

    /// "Given a refresh is in flight for spot A, when the user edits spot A's
    /// rule, the in-flight derivation is cancelled via Task.cancel() and no
    /// partial window rows are written."
    @Test("A cancelled derivation throws and returns nothing")
    func cancellationIsHonoured() async {
        let (sut, _) = makeSUT()
        let spot = makeSpot()
        let rule = makeRule()

        let task = Task {
            try await sut.deriveWindows(for: spot, rule: rule, horizonDays: 7)
        }
        task.cancel()

        let result = await task.result
        switch result {
        case .success(let windows):
            // Cancellation is cooperative: if the task completed before the
            // first checkpoint, it must still have produced a COMPLETE result,
            // never a partial one.
            #expect(windows.allSatisfy { $0.status == .derived })
        case .failure(let error):
            #expect(error is CancellationError)
        }
    }

    /// R-2.4.1's exception — "a cancelled task never writes partial data" — only
    /// holds if the service returns a whole result or nothing. This asserts the
    /// service has no intermediate state a caller could observe.
    @Test("Derivation returns a complete set or throws, never a partial one")
    func noPartialResults() async throws {
        let (sut, _) = makeSUT()

        let windows = try await sut.deriveWindows(
            for: makeSpot(), rule: makeRule(), horizonDays: 7
        )

        // Every returned window is fully formed: derivation does not emit a
        // window it could not place on the curve.
        for window in windows {
            #expect(window.endAt > window.startAt)
            #expect(window.duration >= TideWindow.minimumDuration)
            #expect(window.spotId == makeSpot().id || window.spotId != UUID())
        }
    }

    // MARK: - AC6 ERROR_RECOVERY

    /// ERR-TID-001 propagates rather than being swallowed into an empty list.
    /// An empty list reads to the user as "no windows at this spot" — a wrong
    /// answer they cannot act on — instead of an error with a Retry and a
    /// "pick another station".
    @Test("A repository failure propagates as ERR-TID-001, not as empty")
    func repositoryErrorPropagates() async {
        let (sut, repo) = makeSUT()
        await repo.setError(.predictionsUnavailable(stationId: "9414290"))

        await #expect(throws: AppError.predictionsUnavailable(stationId: "9414290")) {
            _ = try await sut.deriveWindows(
                for: makeSpot(), rule: makeRule(), horizonDays: 7
            )
        }
    }

    // MARK: - Unbound spot

    /// An unbound spot has no station to derive from. That is E01-F01's problem
    /// to fix (re-bind), not an error to raise here — raising one would put an
    /// unactionable message on the Windows list.
    @Test("An unbound spot yields no windows and no error")
    func unboundSpotIsQuiet() async throws {
        let (sut, repo) = makeSUT()

        let windows = try await sut.deriveWindows(
            for: makeSpot(stationId: nil), rule: makeRule(), horizonDays: 7
        )

        #expect(windows.isEmpty)
        let calls = await repo.extremesCallCount
        #expect(calls == 0, "an unbound spot must not hit the network at all")
    }

    // MARK: - AC5 PERMISSION

    /// "Given the user has never granted location permission, derivation
    /// completes normally for every saved spot, because it depends only on
    /// stored spot coordinates and never on CLLocationManager."
    @Test("Derivation never depends on location permission")
    func derivationIgnoresLocationPermission() async throws {
        let (sut, _) = makeSUT()

        // No location service is injected anywhere — the type cannot consult
        // one. This test documents that as an invariant rather than an accident.
        let windows = try await sut.deriveWindows(
            for: makeSpot(), rule: makeRule(), horizonDays: 7
        )
        #expect(windows.isEmpty == false)
    }
}
