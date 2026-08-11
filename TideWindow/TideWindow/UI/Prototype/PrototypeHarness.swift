//
//  PrototypeHarness.swift
//  TideWindow
//
//  ⚠️ PHASE 3.5 ONLY. This whole directory is deleted at TASK_3.5.4 once
//  design-vocabulary.md records the decisions. Leaving losing compositions in
//  the tree invites someone to reuse one, and the loser was rejected for a
//  reason that will by then be written down.
//
//  Addressable with the same `-screen <name>` argument ui-visual-capture.sh
//  already passes, resolved BEFORE ScreenIdentifier so prototypes never have to
//  become AppRoute cases. They are not app destinations; they are evidence.
//

#if DEBUG
import SwiftUI

enum PrototypeScreen: String, CaseIterable {
    case windowsA      = "Prototype_Windows_A"
    case windowsB      = "Prototype_Windows_B"
    case spotDetailA   = "Prototype_SpotDetail_A"
    case spotDetailB   = "Prototype_SpotDetail_B"
    case provenanceA   = "Prototype_Provenance_A"
    case provenanceB   = "Prototype_Provenance_B"

    @ViewBuilder
    var view: some View {
        switch self {
        case .windowsA:    WindowsPrototypeA()
        case .windowsB:    WindowsPrototypeB()
        case .spotDetailA: SpotDetailPrototypeA()
        case .spotDetailB: SpotDetailPrototypeB()
        case .provenanceA: ProvenancePrototypeA()
        case .provenanceB: ProvenancePrototypeB()
        }
    }
}

// MARK: - Fixtures

/// Realistic content, not lorem ipsum. Layouts fail on real content, and passing
/// on placeholder content is how a screen looks fine in review and wrong on
/// device. Included deliberately:
///   • an over-long spot name that MUST truncate ("Bodega Head North Jetty…")
///   • a full-length NOAA station name
///   • a 90-character rationale, the PRD's stated ceiling
///   • a tide-only row, a skip row and an armed row — not eight happy paths
struct PrototypeWindow: Identifiable {
    let id = UUID()
    let spot: String
    let station: String
    let score: Int
    let verdict: Verdict
    let confidence: WindowConfidence
    let start: String
    let end: String
    let rationale: String
    let isArmed: Bool

    static let fixtures: [PrototypeWindow] = [
        .init(spot: "Cove B", station: "Point Bonita", score: 82, verdict: .go,
              confidence: .full, start: "4:10 PM", end: "6:40 PM",
              rationale: "Falling tide, gust 9 kt from NW", isArmed: true),
        .init(spot: "Bodega Head North Jetty", station: "Bodega Bay Entrance",
              score: 74, verdict: .go, confidence: .full, start: "5:05 PM", end: "7:20 PM",
              rationale: "Last of the ebb, gust 11 kt from WNW, clear", isArmed: false),
        .init(spot: "Drakes Estero", station: "Point Reyes", score: 61, verdict: .marginal,
              confidence: .stale, start: "6:30 AM", end: "8:15 AM",
              rationale: "Rising to 1.4 m MLLW, gust 16 kt from SSW — data from 05:12",
              isArmed: false),
        .init(spot: "Tomales Bay Flats", station: "Blakes Landing", score: 44,
              verdict: .marginal, confidence: .tideOnly, start: "7:55 AM", end: "9:40 AM",
              rationale: "Tide only — no wind data", isArmed: false),
        .init(spot: "Lawson's Landing", station: "Dillon Beach", score: 18, verdict: .skip,
              confidence: .full, start: "11:20 AM", end: "1:05 PM",
              rationale: "Gust 24 kt from S, above your cutoff", isArmed: false),
    ]
}

/// Wraps a prototype so every composition is rendered under identical
/// conditions — same background tier, same safe areas. A difference in the
/// render must come from the composition, not from the harness.
struct PrototypeContainer<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        content
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(AppColors.background)
    }
}
#endif
