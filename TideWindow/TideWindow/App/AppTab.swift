//
//  AppTab.swift
//  TideWindow
//
//  §12.2's three tabs. Separate from `AppRoute` on purpose: a tab is a
//  PERSISTENT LOCATION and a route is a destination. Conflating them is what
//  produced `go(to: .windows)` appending a second Windows screen to a stack
//  already rooted at Windows.
//

import Foundation

enum AppTab: Hashable, CaseIterable {
    case windows, spots, settings

    /// The tab a tab-root route belongs to, or nil for anything else.
    init?(_ route: AppRoute) {
        switch route {
        case .windows:  self = .windows
        case .spots:    self = .spots
        case .settings: self = .settings
        default:        return nil
        }
    }
}
