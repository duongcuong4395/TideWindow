//
//  AppRoute.swift
//  TideWindow
//
//  Every navigation destination in the app. PRD §12.1, verbatim.
//
//  G-09: every screen MUST have a case here, and there is NO string-based
//  NavigationLink anywhere in the codebase. Deep links from the widget and the
//  Live Activity have to resolve to a route on COLD LAUNCH, and string routes
//  cannot be exhaustively tested.
//

import Foundation

enum AppRoute: Hashable, Identifiable {
    /// Stable identity so `.sheet(item:)` / `.fullScreenCover(item:)` can
    /// present a route directly. Derived from the case itself, so two routes to
    /// the same destination with different payloads are distinct presentations.
    var id: String { String(describing: self) }

    case windows                                        // Tab 1 root
    case spotDetail(spotId: UUID, focusWindow: UUID?)    // list, widget, Live Activity
    case factorBreakdown(windowId: UUID)                 // sheet
    case provenance(stationId: String)                   // sheet — station, datum, fetch times
    case spots                                           // Tab 2 root
    case addSpot(prefill: SpotPrefill?)                   // sheet, 3 steps
    case stationPicker(spotId: UUID)                      // push within addSpot or from detail
    case accessPoints(spotId: UUID)                       // push from spotDetail
    case ruleEditor(spotId: UUID)                         // sheet
    case outcomePrompt(windowId: UUID)                    // sheet, medium detent
    case settings                                         // Tab 3 root
    case dataSources                                      // push from settings — R-4.2.1
    case paywall(context: PaywallContext)                 // sheet, large detent
    case onboarding(step: OnboardingStep)                 // fullScreenCover, first launch only
}

extension AppRoute {
    /// Every route the app declares, with a representative payload.
    ///
    /// Exists so a test can assert that each one RESOLVES to a real screen.
    /// `AppRoute` carries associated values, so it cannot be `CaseIterable`,
    /// and without this list "is every route reachable?" is a question nothing
    /// can ask — which is how `.windows`, `.factorBreakdown`, `.ruleEditor` and
    /// `.paywall` each shipped pointing at the Phase 3 scaffold, three of them
    /// with live call sites already routing to them.
    ///
    /// Adding a case to `AppRoute` without adding it here fails
    /// `AppRouteCoverageTests.everyDeclaredRouteIsListed`.
    static var allDeclaredRoutes: [AppRoute] {
        let uuid = UUID(uuid: (0xF1, 0, 0, 0, 0, 0, 0x40, 0, 0x80, 0, 0, 0, 0, 0, 0, 0))
        return [
            .windows,
            .spotDetail(spotId: uuid, focusWindow: nil),
            .factorBreakdown(windowId: uuid),
            .provenance(stationId: "9414290"),
            .spots,
            .addSpot(prefill: nil),
            .stationPicker(spotId: uuid),
            .accessPoints(spotId: uuid),
            .ruleEditor(spotId: uuid),
            .outcomePrompt(windowId: uuid),
            .settings,
            .dataSources,
            .paywall(context: .customRule),
            .onboarding(step: .placeSpot),
        ]
    }

    /// The case name alone, without associated values.
    var caseName: String {
        String(describing: self).split(separator: "(").first.map(String.init)
            ?? String(describing: self)
    }
}

struct SpotPrefill: Hashable {
    let latitude: Double
    let longitude: Double
    let name: String?
}

enum PaywallContext: Hashable {
    case spotCap, customRule, horizon, liveActivity, settings
}

enum OnboardingStep: Int, Hashable {
    case placeSpot = 1, confirmStation = 2, choosePreset = 3
}

// MARK: - Presentation style

extension AppRoute {
    /// How this destination is presented. PRD §12.3 Navigation Flow.
    enum Presentation: Equatable {
        case push
        case sheet(detent: Detent)
        case fullScreenCover

        enum Detent: Equatable { case medium, large }
    }

    /// The three tab roots. Navigating "to" one means showing that tab, never
    /// stacking another copy of it on the tab it already is.
    var isTabRoot: Bool {
        switch self {
        case .windows, .spots, .settings: return true
        default: return false
        }
    }

    var presentation: Presentation {
        switch self {
        case .windows, .spots, .settings:
            return .push                      // tab roots; never actually presented
        case .spotDetail, .stationPicker, .accessPoints, .dataSources:
            return .push
        case .factorBreakdown, .provenance, .outcomePrompt:
            return .sheet(detent: .medium)
        case .addSpot, .ruleEditor, .paywall:
            return .sheet(detent: .large)
        case .onboarding:
            return .fullScreenCover
        }
    }
}

// MARK: - Screen addressing for visual gates (DEBUG only)

#if DEBUG
/// A flat, string-addressable name for each screen, so a gate running OUTSIDE
/// the process can ask for one specific screen.
///
/// **Why this exists separately from `AppRoute`.** FW-GATE-16's
/// `scripts/ui-visual-capture.sh` passes `-screen <value>` via
/// `xcrun simctl launch`, which requires `AppRoute(rawValue:)`. `AppRoute`
/// carries associated values (`spotDetail(spotId:focusWindow:)`) and therefore
/// cannot be `RawRepresentable` — a raw-value enum may not have associated
/// values at all. Flattening `AppRoute` to make it string-backed would destroy
/// the type-safe navigation contract G-09 exists to protect.
///
/// So the addressing layer is a separate DEBUG-only enum that maps each name to
/// a representative route populated with fixture identifiers. Release builds do
/// not contain this type.
enum ScreenIdentifier: String, CaseIterable {
    case windows
    case spotDetail
    case factorBreakdown
    case provenance
    case spots
    case addSpot
    case stationPicker
    case accessPoints
    case ruleEditor
    case outcomePrompt
    case settings
    case dataSources
    case paywall
    case onboarding

    /// Stable fixture identifiers, so a captured screenshot is byte-comparable
    /// across runs (`ui-visual-capture.sh --baseline` / `--diff` depend on it).
    ///
    /// Built from raw bytes rather than `UUID(uuidString:)!` — the string
    /// initialiser is failable, and a force-unwrap here would be a real one
    /// (FW-4), not a stylistic preference. `UUID(uuid:)` cannot fail.
    /// These spell 0000…00A1 and 0000…00B2.
    /// MUST match `FixtureData.spots(from:)`'s first spot, byte for byte.
    ///
    /// It did not, and `-screen spotDetail` rendered an error state: the fetch
    /// threw, and the screen showed a generic failure. A fixture id that names
    /// nothing produces a screen that cannot be judged — the same defect class
    /// as the Windows fixture that gave every spot the same rule.
    private static let fixtureSpotId = UUID(
        uuid: (
            0xF1, 0x00, 0x00, 0x00, 0x00, 0x00, 0x40, 0x00,
            0x80, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
        )
    )
    /// MUST match a window `FixtureData.windows(for:from:)` actually produces.
    /// A fixture id that names nothing renders the "this window is gone" state,
    /// which is a real screen but not the one being captured — the same trap
    /// `fixtureSpotId` fell into.
    private static let fixtureWindowId = UUID(
        uuid: (
            0xF2, 0x00, 0x00, 0x00, 0x00, 0x00, 0x40, 0x00,
            0x80, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
        )
    )
    private static let fixtureStationId = "9414290"   // SAN FRANCISCO (Golden Gate) — real, and the nearest to the PRD AC2 pin

    var representativeRoute: AppRoute {
        switch self {
        case .windows:          return .windows
        case .spotDetail:       return .spotDetail(spotId: Self.fixtureSpotId, focusWindow: nil)
        case .factorBreakdown:  return .factorBreakdown(windowId: Self.fixtureWindowId)
        case .provenance:       return .provenance(stationId: Self.fixtureStationId)
        case .spots:            return .spots
        case .addSpot:          return .addSpot(prefill: nil)
        case .stationPicker:    return .stationPicker(spotId: Self.fixtureSpotId)
        case .accessPoints:     return .accessPoints(spotId: Self.fixtureSpotId)
        case .ruleEditor:       return .ruleEditor(spotId: Self.fixtureSpotId)
        case .outcomePrompt:    return .outcomePrompt(windowId: Self.fixtureWindowId)
        case .settings:         return .settings
        case .dataSources:      return .dataSources
        case .paywall:          return .paywall(context: .customRule)
        case .onboarding:       return .onboarding(step: .placeSpot)
        }
    }
}

extension AppRoute {
    /// The screen requested via `-screen <name>`, or `nil` when the argument is
    /// absent. A *present but unrecognised* value is NOT nil — see
    /// `LaunchScreenRequest` — because falling through to the default screen is
    /// indistinguishable from success to a gate that only reads pixels.
    static var launchScreenRequest: LaunchScreenRequest {
        let args = CommandLine.arguments
        guard let i = args.firstIndex(of: "-screen"), i + 1 < args.count else {
            return .none
        }
        let raw = args[i + 1]
        // E03-F02. The widget is not an AppRoute and must not become one — it
        // is a separate process rendering into someone else's host. It gets its
        // own request case rather than a fake route, so `AppRoute` keeps
        // meaning "somewhere the app can navigate to".
        if raw == "widget" { return .widgetGallery }
        guard let identifier = ScreenIdentifier(rawValue: raw) else {
            return .unrecognised(raw)
        }
        return .screen(identifier.representativeRoute, name: raw)
    }

    enum LaunchScreenRequest {
        case none
        case screen(AppRoute, name: String)
        /// Every widget family and state on one canvas — the only way to get
        /// pixels of the widget on an unsigned build, where the App Group is
        /// absent and a real Home Screen widget can only render its empty state.
        case widgetGallery
        case unrecognised(String)
    }
}
#endif
