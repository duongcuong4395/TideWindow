//
//  OutcomeViewModel.swift
//  TideWindow
//
//  E02-F02 AC9 — the post-window "How was it?" prompt. §22 calls this the only
//  churn intervention in the app: a "worse than scored" answer opens the rule
//  so the miss becomes a refinement rather than a broken promise.
//
//  Zero SwiftUI imports.
//

import Foundation
import Observation

@Observable
@MainActor
final class OutcomeViewModel {

    enum Choice: Equatable, CaseIterable {
        case betterThanScored, asScored, worseThanScored, didNotGo

        var assessment: Assessment? {
            switch self {
            case .betterThanScored: return .betterThanScored
            case .asScored:         return .asScored
            case .worseThanScored:  return .worseThanScored
            case .didNotGo:         return nil
            }
        }

        var attended: Bool { self != .didNotGo }
    }

    let windowId: UUID
    let scoreAtArm: Int

    /// Selected but NOT submitted. AC9 turns on this distinction: a selection is
    /// not an answer, and dismissing with one made must write nothing.
    var selection: Choice?

    private(set) var didSubmit = false

    private let repository: any OutcomeRepository
    private let clock: any AppClock

    init(
        windowId: UUID,
        scoreAtArm: Int,
        repository: any OutcomeRepository,
        clock: any AppClock = SystemClock()
    ) {
        self.windowId = windowId
        self.scoreAtArm = scoreAtArm
        self.repository = repository
        self.clock = clock
    }

    /// - Returns: whether the answer was "worse than scored", so the caller can
    ///   open the rule editor. §22: that is the whole point of asking.
    @discardableResult
    func submit() async -> Bool {
        guard let selection, didSubmit == false else { return false }
        didSubmit = true

        let outcome = WindowOutcome(
            id: UUID(), windowId: windowId, respondedAt: clock.now,
            attended: selection.attended, assessment: selection.assessment,
            scoreAtArm: scoreAtArm
        )
        try? await repository.save(outcome)
        return selection == .worseThanScored
    }

    /// AC9 UNSAVED_CHANGES. Swiping the sheet down with a selection made writes
    /// NO `WindowOutcome` — this is a low-stakes optional prompt, and a
    /// "Discard your answer?" dialog here would be user-hostile for a question
    /// the user never asked to be asked.
    ///
    /// What IS recorded is that the window was asked about, so the prompt does
    /// not reappear. Silence is an answer to whether to ask again; it is not an
    /// answer to how the window went.
    func dismissWithoutSubmitting() async {
        guard didSubmit == false else { return }
        try? await repository.markDismissed(windowId: windowId)
    }
}
