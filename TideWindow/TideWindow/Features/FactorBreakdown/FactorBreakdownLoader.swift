//
//  FactorBreakdownLoader.swift
//  TideWindow
//
//  Resolves `.factorBreakdown(windowId:)` into the sheet.
//
//  It exists because the ROUTE carries only a window id, while the sheet needs
//  the window AND the rule it was scored against — and that lookup is async, so
//  it cannot happen inside `destination(for:)`.
//
//  Without it, §12's `.factorBreakdown` route resolved to the Phase 3 scaffold
//  placeholder: the sheet was reachable by tapping the score on Spot Detail and
//  by no other path. Exactly the defect `.windows` had, found the same way — by
//  capturing the screen and reading the render.
//

import SwiftUI

struct FactorBreakdownLoader: View {
    let windowId: UUID
    let onEditRule: (UUID) -> Void

    @Environment(AppDependencies.self) private var deps
    @State private var resolved: (window: TideWindow, rule: WindowRule)?
    @State private var failed = false

    var body: some View {
        Group {
            if let resolved {
                FactorBreakdownView(
                    window: resolved.window,
                    rule: resolved.rule,
                    onEditRule: { onEditRule(resolved.window.spotId) }
                )
            } else if failed {
                // A stale widget or deep link naming a window that has been
                // purged (R-4.2.2). Says so rather than showing an empty sheet.
                ErrorStateView(
                    headline: String(localized: "spot_detail.empty.headline"),
                    message: String(localized: "spot_detail.empty.body"),
                    retryTitle: String(localized: "common.retry.button")
                ) {
                    failed = false
                    Task { await load() }
                }
            } else {
                TideSkeletonView()
                    .frame(height: AppTheme.curveHeight)
                    .padding(Spacing.l)
            }
        }
        .task { await load() }
    }

    private func load() async {
        guard resolved == nil else { return }
        guard let window = try? await deps.windows.window(id: windowId) else {
            failed = true
            return
        }
        let rule = (try? await deps.ruleRepository.rule(forSpot: window.spotId))
            ?? RulePresets.fallback
        resolved = (window, rule)
    }
}
