// AppMotion.swift — GENERATED from the PRD Motion Language System.
// DO NOT EDIT MANUALLY (PRD motion rule H-01: AppMotion is the single
// source of truth). Regenerate with:
//     bash scripts/gen-motion-tokens.sh --prd <PRD.md> --out <this file>
//
// Every value below is transcribed from the PRD's token tables. If a value
// here looks wrong, the PRD is wrong — change it there and regenerate.

import SwiftUI

/// Spring tokens — PRD §14.1 Spring Tokens (`AppSpring`).
public enum AppSpring {
    /// NavigationStack push/pop, screen-level transitions
    public static let navigation = Animation.spring(response: 0.32, dampingFraction: 0.82)
    /// Card expand/collapse, context-menu preview, compass arc
    public static let card = Animation.spring(response: 0.28, dampingFraction: 0.78)
    /// Button press scale effect
    public static let button = Animation.spring(response: 0.24, dampingFraction: 0.72)
    /// List item appear stagger, ranked re-sort
    public static let list = Animation.spring(response: 0.34, dampingFraction: 0.80)
    /// Sheet present/dismiss
    public static let modal = Animation.spring(response: 0.42, dampingFraction: 0.84)
    /// Save / arm confirmation — settles with **no visible overshoot**
    public static let success = Animation.spring(response: 0.30, dampingFraction: 0.85)
}

/// Duration tokens — PRD §14.2 Duration Tokens (`AppDuration`).
public enum AppDuration {
    /// Haptic visual echo, stepper increment, toggle state
    public static let instant: TimeInterval = 0.10
    /// Icon swap, colour change, refresh-timestamp crossfade, reduceMotion fallbacks
    public static let fast: TimeInterval = 0.18
    /// Most transitions; the ranked-list re-sort — at 0.30s the re-sort reads as a shuffle rather than an instrument update (0.5.5)
    public static let standard: TimeInterval = 0.26
    /// Onboarding step reveals only
    public static let deliberate: TimeInterval = 0.40
    /// `TideSkeletonView` shimmer cycle — never used for content transitions
    public static let skeleton: TimeInterval = 1.6
}

/// Named presets — PRD §14.3 Named Presets (`AppMotion`).
///
/// PRD motion rule H-04 requires `@Environment(\.accessibilityReduceMotion)`
/// in every View that uses a spring. Use `AppMotion.respecting(_:reduceMotion:)`
/// rather than reading `UIAccessibility.isReduceMotionEnabled`: the UIKit
/// global is not observed by SwiftUI, so a View reading it does not re-render
/// when the user changes the setting.
public enum AppMotion {
    /// PRD: screenEnter: `AppSpring.navigation` / `AppDuration.standard`
    public static let screenEnter = AppSpring.navigation
    /// PRD: screenExit: `AppSpring.navigation` / `AppDuration.standard`
    public static let screenExit = AppSpring.navigation
    /// PRD: listItemAppear: `AppSpring.list` + stagger 0.03s (baseline 0.04s)
    public static let listItemAppear = AppSpring.list
    /// PRD: buttonPress: `AppSpring.button` `scaleEffect(0.98)` (baseline 0.96)
    public static let buttonPress = AppSpring.button
    /// PRD: successBounce: `AppSpring.success` `scaleEffect(1.04 → 1.0)`
    public static let successBounce = AppSpring.success
    /// PRD: verdictReveal: `AppSpring.list`, width interpolation on `ScoreBar`
    public static let verdictReveal = AppSpring.list
    /// PRD: windowBandFill: **Linear**, 1.0s per tick, driven by `TimelineView(.periodic(from:by: 1))`, non-interruptible
    public static let windowBandFill = Animation.linear(duration: 1.0)
    /// PRD: skeletonShimmer: `AppDuration.skeleton` linear loop
    public static let skeletonShimmer = Animation.linear(duration: AppDuration.skeleton).repeatForever(autoreverses: false)
    /// PRD: errorShake: Custom keyframe ±8pt / 0.40s
    public static let errorShake = Animation.easeInOut(duration: 0.40)

    /// PRD H-05 stagger interval (listItemAppear).
    public static let staggerInterval: TimeInterval = 0.03
    /// PRD H-05: items past this index appear instantly, un-staggered.
    public static let staggerCap: Int = 6

    /// H-04. Collapses any preset to a short linear fade when the user has
    /// asked for reduced motion. Pass the value from
    /// `@Environment(\.accessibilityReduceMotion) private var reduceMotion`.
    public static func respecting(_ preferred: Animation, reduceMotion: Bool) -> Animation {
        reduceMotion ? .easeInOut(duration: AppDuration.fast) : preferred
    }
}
