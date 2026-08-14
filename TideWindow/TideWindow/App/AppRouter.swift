//
//  AppRouter.swift
//  TideWindow
//
//  Owns navigation state for one tab stack plus the app's modal layer.
//  PRD §12.3 governs which destination is a push, a sheet, or a cover.
//
//  Phase 3 builds the container; Phase 5 (Integration & State Wiring) connects
//  deep links and the tab-reselection behaviour in §17.2.
//

import Observation

@Observable
@MainActor
final class AppRouter {
    /// The push stack for the active tab.
    var path: [AppRoute] = []

    /// At most one sheet and one cover at a time — the app presents no stacked
    /// modals anywhere in §12.3.
    var presentedSheet: AppRoute?
    var presentedCover: AppRoute?

    /// Which tab is showing. On the router because a tab-root route must be
    /// able to SELECT a tab — before the TabView existed, `go(to: .spots)`
    /// silently popped to the Windows root and the Spots screen was
    /// unreachable by any route at all.
    var selectedTab: AppTab = .windows

    init() {}

    // MARK: - Navigation

    /// Routes by the destination's own declared presentation, so a caller never
    /// has to decide whether something is a push or a sheet. That decision lives
    /// in one place (`AppRoute.presentation`) and matches §12.3.
    func go(to route: AppRoute) {
        // A tab ROOT is a destination, not a push. Appending `.windows` to a
        // stack already rooted at Windows stacks a second copy of the screen
        // with a "Windows" back button pointing at Windows — which is what a
        // deep link to the tab produced until FW-16 rendered it.
        if route.isTabRoot {
            // SELECT the tab, then pop it to root. Popping alone was correct
            // only while every tab root was Windows; with three tabs it made
            // `.spots` and `.settings` unreachable — `-screen spots` rendered
            // the Windows list, which is how this was caught.
            selectedTab = AppTab(route) ?? selectedTab
            popToRoot()
            return
        }

        switch route.presentation {
        case .push:
            path.append(route)
        case .sheet:
            presentedSheet = route
        case .fullScreenCover:
            presentedCover = route
        }
    }

    func pop() {
        guard path.isEmpty == false else { return }
        path.removeLast()
    }

    /// Tab re-tap at depth pops to root (§17.2).
    func popToRoot() {
        path.removeAll()
    }

    func dismissSheet() {
        presentedSheet = nil
    }

    func dismissCover() {
        presentedCover = nil
    }

    /// Deep links must land on CONTENT, never on a tab root that still needs
    /// navigating (HIG-03, §12.3 row 11): reset to root, then push.
    func resetAndPush(_ route: AppRoute) {
        path.removeAll()
        presentedSheet = nil
        presentedCover = nil
        go(to: route)
    }
}
