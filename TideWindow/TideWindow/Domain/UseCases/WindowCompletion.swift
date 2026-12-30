//
//  WindowCompletion.swift
//  TideWindow
//
//  §9.2 "(running) × [windowEnded] → completed", and §12.3 row 10: a completed
//  window is asked about once. The app has no code running when a window ends,
//  so the next refresh or launch makes the transition.
//

import Foundation

enum WindowCompletion {

    /// Before anything re-derives. The derivation only makes windows still to
    /// come, so an ended one would look like one the tide took back.
    static func completeEnded(in windows: any WindowRepository, now: Date) async {
        guard let armed = try? await windows.armedWindow(), armed.endAt <= now else { return }
        try? await windows.setStatus(.completed, forWindow: armed.id)
    }

    /// Only the latest: an older one the user was never asked about is no longer
    /// fresh enough to judge.
    static func toAskAbout(
        in windows: any WindowRepository, outcomes: any OutcomeRepository
    ) async -> TideWindow? {
        guard let window = try? await windows.lastCompletedWindow(),
              await outcomes.hasResponded(windowId: window.id) == false
        else { return nil }
        return window
    }
}
