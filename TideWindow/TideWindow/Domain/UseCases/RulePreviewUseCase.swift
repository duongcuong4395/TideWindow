//
//  RulePreviewUseCase.swift
//  TideWindow
//
//  E04-F01 AC1 · AC5 — the live preview.
//
//  §5.6's bridge: the user changes a threshold and immediately sees which of
//  their real windows it admits. That is the feature's entire argument — a rule
//  you cannot see the effect of is a settings screen, and §0.5.2 rejects those.
//
//  Pure and synchronous. AC1 gives it 100 ms on an iPhone 12 for 20 windows,
//  which is only defensible if it never touches a store or the network: the
//  windows are passed in, already fetched.
//

import Foundation

/// One previewed window. Deliberately not a `TideWindow` — the preview must
/// never be mistaken for, or written back as, a persisted score.
struct RulePreviewRow: Equatable, Sendable, Identifiable {
    let id: UUID
    let startAt: Date
    let score: Int
    let verdict: Verdict
    let confidence: WindowConfidence
}

struct RulePreview: Equatable, Sendable {
    let rows: [RulePreviewRow]

    /// AC5: "[N] of the next 20 windows pass". `.go` only — a `.marginal`
    /// window is precisely one the rule did NOT clear, and counting it would
    /// make the compass arc look more permissive than it is.
    var passingCount: Int { rows.filter { $0.verdict == .go }.count }
    var total: Int { rows.count }
}

enum RulePreviewUseCase {

    /// AC1 and AC5 both say "the next 20 windows".
    static let sampleSize = 20

    static func preview(
        rule: WindowRule,
        windows: [TideWindow],
        samplesByWindow: [UUID: [ForecastSample]],
        coordinate: Coordinate,
        now: Date,
        scoring: any ScoringUseCase = ScoringUseCaseImpl()
    ) -> RulePreview {
        // "The NEXT 20" — ordered by start, and only ones that have not ended.
        // Previewing against windows already in the past would let a user tune
        // a rule against weather that has already happened.
        let upcoming = windows
            .filter { $0.endAt > now }
            .sorted { $0.startAt < $1.startAt }
            .prefix(sampleSize)

        let rows = upcoming.map { window -> RulePreviewRow in
            let scored = scoring.score(
                window: window, rule: rule,
                samples: samplesByWindow[window.id] ?? [],
                coordinate: coordinate, now: now
            )
            return RulePreviewRow(
                id: window.id, startAt: window.startAt,
                score: scored.score, verdict: scored.verdict,
                confidence: scored.confidence
            )
        }
        return RulePreview(rows: rows)
    }
}
