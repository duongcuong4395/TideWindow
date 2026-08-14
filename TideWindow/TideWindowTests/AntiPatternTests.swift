//
//  AntiPatternTests.swift
//  TideWindowTests
//
//  TASK_6.0 — the anti-patterns, made enforceable.
//
//  `design-direction.md` lists seven anti-patterns and calls a violation of
//  AP-05 "a P0 defect, not a polish item". Until now every one of them was
//  enforced by review — which is to say, by nobody, on the phase whose own
//  header warns that "this is where direction gets quietly sanded off by
//  consistency sweeps".
//
//  These read the source. That is crude, and it is the only thing that can
//  fail: an anti-pattern is a rule about what must NOT appear, and no runtime
//  assertion can observe the absence of a gradient.
//

import Foundation
import Testing
@testable import TideWindow

@Suite("Anti-patterns — design-direction.md")
struct AntiPatternTests {

    /// Every Swift file in the app target, as source.
    private static func appSources() throws -> [(path: String, text: String)] {
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()
            .appending(path: "TideWindow")

        let urls = FileManager.default
            .enumerator(at: root, includingPropertiesForKeys: nil)?
            .compactMap { $0 as? URL }
            .filter { $0.pathExtension == "swift" } ?? []

        return try urls.map { url in
            (url.path.replacingOccurrences(of: root.path + "/", with: ""),
             try String(contentsOf: url, encoding: .utf8))
        }
    }

    /// AP-04: "No celebratory motion, ever. No confetti, no bouncing checkmark,
    /// no streak, no milestone counter. `AppMotion.confettiBurst` is deleted and
    /// must not return."
    ///
    /// `successBounce` is a harder case: `AppMotion.swift` is GENERATED from the
    /// PRD's §14 motion table by `gen-motion-tokens.sh`, so the token exists and
    /// deleting it by hand would fail that generator's `--check`. The
    /// enforceable state is therefore not "the token is absent" but "nothing
    /// uses it" — which is what this asserts.
    @Test("No celebratory motion is used anywhere")
    func noCelebratoryMotion() throws {
        for (path, text) in try Self.appSources() {
            // The generated token file is allowed to DEFINE them.
            guard path.hasSuffix("AppMotion.swift") == false else { continue }

            #expect(
                text.contains("confettiBurst") == false,
                "AP-04: `confettiBurst` is deleted and must not return — \(path)"
            )
            #expect(
                text.contains("successBounce") == false,
                "AP-04: arming a window records a preference, it does not achieve anything — \(path)"
            )
        }
    }

    /// AP-03: "No photographic, gradient or illustrated background behind any
    /// data surface, and no gradient fill under the tide curve."
    ///
    /// The skeleton shimmer is the one sanctioned gradient — it is a loading
    /// affordance, not a background behind data.
    @Test("No gradient is used behind a data surface")
    func noGradientBackgrounds() throws {
        for (path, text) in try Self.appSources() {
            guard path.contains("Skeleton") == false else { continue }
            #expect(
                text.contains("LinearGradient") == false
                    && text.contains("RadialGradient") == false
                    && text.contains("AngularGradient") == false,
                "AP-03: a gradient under a tide curve implies water VOLUME; the curve measures height above a datum — \(path)"
            )
        }
    }

    /// AP-01: "GO / MARGINAL / SKIP is never carried by red/amber/green fills
    /// or chips." ~8% of the male shore-fishing population has red-green CVD,
    /// and bar length also says HOW FAR from GO a window is, which a chip
    /// cannot.
    ///
    /// `colorSuccess` is the token a traffic light would reach for. It exists
    /// in the palette; using it on a verdict is the violation.
    @Test("No verdict is rendered with a success/failure colour")
    func verdictIsNotATrafficLight() throws {
        for (path, text) in try Self.appSources() {
            guard path.contains("AppColors.swift") == false else { continue }
            #expect(
                text.contains("AppColors.success") == false,
                "AP-01: verdict rides bar length, weight, rank and one symbol — never a green fill — \(path)"
            )
        }
    }

    /// AP-02: "No surface carries both a border and a shadow." The direction
    /// says this is "enforced by `SurfaceTierModifier`, not by review" — so the
    /// check is that the modifier is what screens actually use.
    @Test("Surfaces go through SurfaceTier rather than hand-rolled chrome")
    func surfacesUseTheTierModifier() throws {
        for (path, text) in try Self.appSources() {
            guard path.contains("AppTheme.swift") == false else { continue }
            // A shadow applied by hand is the way around the modifier.
            #expect(
                text.contains(".shadow(") == false,
                "AP-02: doubling the separation cue makes every card read as a modal — use `.surfaceTier(_:)` — \(path)"
            )
        }
    }

    /// AP-07 / the Type decision: "No proportional digits on any value that
    /// ticks or sits in a column." `AppFonts.numeric(_:)` exists so the styled
    /// form is the path of least resistance.
    ///
    /// Asserted on the SIGNATURE screen and the row that ranks, where a digit
    /// shifting sideways between refreshes is most visible.
    @Test("Ticking values use monospaced digits")
    func tickingValuesAreMonospaced() throws {
        let sources = try Self.appSources()
        for name in ["Features/SpotDetail/SpotDetailView.swift",
                     "Features/Windows/WindowRow.swift"] {
            guard let file = sources.first(where: { $0.path == name }) else {
                Issue.record("\(name) not found — did it move?")
                continue
            }
            #expect(
                file.text.contains("monospacedDigit") || file.text.contains("AppFonts.numeric"),
                "AP-07: a column of proportional digits shifts sideways on every refresh — \(name)"
            )
        }
    }
}
