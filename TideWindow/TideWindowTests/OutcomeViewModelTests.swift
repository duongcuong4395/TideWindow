//
//  OutcomeViewModelTests.swift
//  TideWindowTests
//
//  E02-F02 AC9 UNSAVED_CHANGES.
//
//  The AC is about what must NOT be written, which is the harder half: a prompt
//  that silently records "did not attend" when the user swipes it away would
//  poison the calibration set behind RK-14 with facts the user never stated,
//  and nothing would ever surface it.
//

import Foundation
import Testing
@testable import TideWindow

@MainActor
@Suite("Outcome prompt — AC9")
struct OutcomeViewModelTests {

    private let windowId = UUID(uuid: (0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0x0C))
    private let epoch = Date(timeIntervalSince1970: 1_786_000_000)

    private func makeSUT(
        repository: MockOutcomeRepository = MockOutcomeRepository()
    ) -> (OutcomeViewModel, MockOutcomeRepository) {
        let window = TideWindow(
            id: windowId, spotId: UUID(), startAt: epoch, endAt: epoch.addingTimeInterval(7200),
            midHeightMeters: 1, score: 40, verdict: .go, confidence: .full, status: .completed,
            tideFactor: 1, windFactor: 1, conditionFactor: 1, rationale: "", scoredAt: epoch,
            scoreAtArm: 82
        )
        let sut = OutcomeViewModel(
            windowId: windowId, windows: MockWindowRepository(windows: [window]),
            spots: MockSpotRepository(), stationIndex: MockStationIndex(),
            repository: repository, clock: FixedClock(at: epoch)
        )
        return (sut, repository)
    }

    /// The AC, exactly: an assessment SELECTED but not submitted, then a swipe
    /// down. Nothing is written.
    @Test("Dismissing with a selection made writes no WindowOutcome")
    func dismissWithSelectionWritesNothing() async {
        let (sut, repository) = makeSUT()
        sut.selection = .worseThanScored

        await sut.dismissWithoutSubmitting()

        #expect(await repository.saved.isEmpty, "a selection is not an answer")
    }

    /// The other half of the same AC: "the prompt does not reappear for that
    /// window". Silence answers whether to ask again; it does not answer how the
    /// window went.
    @Test("A dismissal still stops the prompt reappearing")
    func dismissalIsRemembered() async {
        let (sut, repository) = makeSUT()
        sut.selection = .asScored

        await sut.dismissWithoutSubmitting()

        #expect(await repository.hasResponded(windowId: windowId) == true)
        #expect(await repository.saved.isEmpty)
    }

    @Test("Submitting writes the outcome the user actually selected")
    func submitWritesTheSelection() async throws {
        let (sut, repository) = makeSUT()
        sut.selection = .betterThanScored

        let worse = await sut.submit()

        #expect(worse == false)
        let saved = try #require(await repository.saved.first)
        #expect(saved.windowId == windowId)
        #expect(saved.assessment == .betterThanScored)
        #expect(saved.attended == true)
        #expect(saved.scoreAtArm == 82, "the score is snapshotted, not recomputed")
        #expect(saved.respondedAt == epoch, "clock injected — no Date() inside")
    }

    /// §22: "worse than scored" is the ONLY churn intervention in the app. The
    /// caller opens the rule with it, so this return value is load-bearing.
    @Test("A worse-than-scored answer reports back so the rule can be opened")
    func worseThanScoredIsReported() async {
        let (sut, _) = makeSUT()
        sut.selection = .worseThanScored
        #expect(await sut.submit() == true)
    }

    /// "I didn't go" is not an assessment of the window — the user has no
    /// evidence about it. Recording `.asScored` here would be inventing data.
    @Test("Not attending records attendance without an assessment")
    func didNotGoRecordsNoAssessment() async throws {
        let (sut, repository) = makeSUT()
        sut.selection = .didNotGo

        await sut.submit()

        let saved = try #require(await repository.saved.first)
        #expect(saved.attended == false)
        #expect(saved.assessment == nil)
    }

    @Test("Submitting with nothing selected writes nothing")
    func submitWithoutSelectionIsANoOp() async {
        let (sut, repository) = makeSUT()
        #expect(await sut.submit() == false)
        #expect(await repository.saved.isEmpty)
    }

    /// A double-tap on Save must not double-count the window in the North Star
    /// numerator.
    @Test("Submitting twice writes one outcome")
    func doubleSubmitWritesOnce() async {
        let (sut, repository) = makeSUT()
        sut.selection = .asScored

        await sut.submit()
        await sut.submit()

        #expect(await repository.saved.count == 1)
    }

    /// The sheet's `.onDisappear` fires after a successful submit too. It must
    /// not overwrite the answer with a dismissal record.
    @Test("A dismissal after a submit does not erase the answer")
    func dismissAfterSubmitKeepsTheAnswer() async {
        let (sut, repository) = makeSUT()
        sut.selection = .asScored

        await sut.submit()
        await sut.dismissWithoutSubmitting()

        #expect(await repository.saved.count == 1)
        #expect(await repository.saved.first?.assessment == .asScored)
    }

    /// Dismissals are bookkeeping about what was ASKED. They must never reach
    /// the calibration set as `attended: false` rows the user never stated.
    @Test("Dismissals are excluded from the outcomes used for calibration")
    func dismissalsAreNotOutcomes() async throws {
        let (sut, repository) = makeSUT()
        await sut.dismissWithoutSubmitting()

        #expect(try await repository.outcomes().isEmpty)
        #expect(await repository.hasResponded(windowId: windowId) == true)
    }
}
