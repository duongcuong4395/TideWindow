//
//  ViewState.swift
//  TideWindow
//
//  The four-plus-one async states every screen models explicitly.
//
//  PRD §8 is specific about why this is a type and not an optional: partial-data
//  states are FIRST-CLASS in this app. A window can be fully scored, tide-only
//  (no wind data), or stale — and an implicit `nil` would surface as a blank
//  verdict, which is the one thing a decision instrument must never show.
//

import Foundation

enum ViewState<T: Equatable>: Equatable {
    case idle
    case loading
    case loaded(T)
    /// Loaded successfully, and the result is legitimately empty. Distinct from
    /// `.loaded([])` so a screen can show its §14.6 empty state with the right
    /// copy instead of an empty list.
    case empty
    case error(AppError)

    var value: T? {
        if case .loaded(let value) = self { return value }
        return nil
    }

    var isLoading: Bool {
        self == .loading
    }

    /// True while the screen has nothing to show yet — the only condition under
    /// which `TideSkeletonView` may appear (H-07 forbids a spinner for content).
    var showsSkeleton: Bool {
        switch self {
        case .idle, .loading: return true
        case .loaded, .empty, .error: return false
        }
    }
}
