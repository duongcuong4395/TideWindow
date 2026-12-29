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
import SwiftUI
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

    /// App Store Connect refuses a build whose icon is missing, is not 1024
    /// square, or has an alpha channel. The set was empty until 2026-12-29 and
    /// nothing said so.
    @Test("The app icon can be submitted")
    func appIconIsComplete() throws {
        let folder = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()
            .appending(path: "TideWindow/Resources/Assets.xcassets/AppIcon.appiconset")
        for name in ["AppIcon", "AppIcon-Dark", "AppIcon-Tinted"] {
            let data = try Data(contentsOf: folder.appending(path: "\(name).png"))
            let icon = try #require(UIImage(data: data)?.cgImage, "\(name)")
            #expect(icon.width == 1024 && icon.height == 1024, "\(name)")
            #expect([.none, .noneSkipFirst, .noneSkipLast].contains(icon.alphaInfo), "\(name) has alpha")
        }
        #expect(Bundle.main.object(forInfoDictionaryKey: "CFBundleIcons") != nil, "not built into the app")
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

    /// AP-05: "No numeral reaches the screen except through `MeasurementText`."
    ///
    /// Asserted on the SIGNATURE screen, where the height lives. Before
    /// TASK_6.1 the component did not exist at all and the binding was done by
    /// hand in a local function — which worked, and which nothing stopped the
    /// next numeral from skipping.
    @Test("The signature screen's height goes through MeasurementText")
    func heightGoesThroughMeasurementText() throws {
        let sources = try Self.appSources()
        guard let detail = sources.first(where: {
            $0.path == "Features/SpotDetail/SpotDetailView.swift"
        }) else {
            Issue.record("SpotDetailView.swift not found — did it move?")
            return
        }

        #expect(
            detail.text.contains("MeasurementText("),
            "AP-05: a height without its datum is not a NOAA number, it is a number"
        )
    }

    /// §19.1: a window row is a button. A tap gesture alone does not say so
    /// (G37). The map takes a tap at a location, which is not a button.
    @Test("Everything that opens on a tap is announced as a button")
    func tappableRowsAreButtons() throws {
        var found = 0
        for source in try Self.appSources() {
            for tail in source.text.components(separatedBy: ".onTapGesture {").dropFirst()
            where tail.hasPrefix(" point in") == false {
                found += 1
                #expect(tail.prefix(300).contains(".accessibilityAddTraits(.isButton)"), "\(source.path)")
            }
        }
        #expect(found > 0, "the scan found no tap gestures")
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

@Suite("MeasurementText — AP-05")
struct MeasurementTextTests {

    private let now = Date(timeIntervalSince1970: 1_786_000_000)

    /// R-1.2.2 / AP-05: "a height without MLLW attached is not a NOAA number,
    /// it is a number". The datum rides with the unit VISUALLY because they are
    /// one fact, and appears in the spoken label because that is where a
    /// VoiceOver user learns it.
    @Test("A height carries its datum in both channels")
    func heightCarriesItsDatum() {
        let subject = MeasurementText(
            value: "1.2", unit: "m", datum: "MLLW",
            predictedFor: now, timeZoneIdentifier: "America/Los_Angeles"
        )
        #expect(subject.unitAndDatumForTesting == "m MLLW")

        let spoken = subject.accessibilityDescriptionForTesting
        #expect(spoken.contains("1.2"))
        #expect(spoken.contains("metres"), "VoiceOver reads 'm' as the letter")
        #expect(spoken.contains("MLLW"))
    }

    /// A Great Lakes station reads LWD. The datum FOLLOWS the station and is
    /// never hardcoded — the whole reason it is a parameter.
    @Test("The datum is whatever the station says")
    func datumFollowsTheStation() {
        let greatLakes = MeasurementText(value: "0.4", unit: "m", datum: "LWD")
        #expect(greatLakes.unitAndDatumForTesting == "m LWD")
        #expect(greatLakes.accessibilityDescriptionForTesting.contains("LWD"))
    }

    /// A gust has no vertical reference. Inventing a datum would be worse than
    /// omitting one, so an absent datum must produce no "above …" clause.
    @Test("A measurement with no datum says nothing about one")
    func noDatumSaysNothing() {
        let gust = MeasurementText(value: "9", unit: "kt")
        #expect(gust.unitAndDatumForTesting == "kt")

        let spoken = gust.accessibilityDescriptionForTesting
        #expect(spoken.contains("knots"))
        #expect(spoken.contains("above") == false)
        #expect(spoken.contains("predicted") == false)
    }

    /// The wind on Spot Detail was handed over as "13 kt S" (G36).
    @Test("Wind is spoken in words, with its time")
    func windIsSpokenInWords() throws {
        let gust = MeasurementText(
            value: "13", unit: "kt", from: "S", predictedFor: now,
            timeZoneIdentifier: "America/Los_Angeles", showsTime: false
        )
        let time = try #require(gust.timeCaptionForTesting)
        #expect(gust.unitAndDatumForTesting == "kt S", "the screen keeps the short form")
        #expect(gust.accessibilityDescriptionForTesting == "13 knots from south, predicted, at \(time)")
    }

    /// §19.1 gives the exact sentence. It said "observed", which claims a tide
    /// gauge reading for a number that is a prediction (G35).
    @Test("A height is spoken as a prediction, with its time")
    func predictionIsSpoken() throws {
        let subject = MeasurementText(
            value: "1.2", unit: "m", datum: "MLLW",
            predictedFor: now, timeZoneIdentifier: "America/Los_Angeles"
        )
        let time = try #require(subject.timeCaptionForTesting)
        #expect(subject.accessibilityDescriptionForTesting == "1.2 metres above MLLW, predicted, at \(time)")
    }

    /// R-2.3.1: times render in the SPOT'S STATION zone, not the device's. A
    /// user in California reading a Maine spot must see the Maine time, or the
    /// number describes a moment they cannot act on.
    @Test("The prediction time uses the station's zone, not the device's")
    func predictionTimeUsesTheStationZone() {
        let pacific = MeasurementText(
            value: "1.2", unit: "m", predictedFor: now,
            timeZoneIdentifier: "America/Los_Angeles"
        ).timeCaptionForTesting
        let eastern = MeasurementText(
            value: "1.2", unit: "m", predictedFor: now,
            timeZoneIdentifier: "America/New_York"
        ).timeCaptionForTesting

        #expect(pacific != eastern, "the same instant reads differently in two zones")
    }
}

@Suite("Dark mode — TASK_6.2")
struct DarkModeTests {

    private static func colorsets() throws -> [(name: String, json: [String: Any])] {
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()
            .appending(path: "TideWindow/Resources/Assets.xcassets")

        let urls = FileManager.default
            .enumerator(at: root, includingPropertiesForKeys: nil)?
            .compactMap { $0 as? URL }
            .filter { $0.pathExtension == "colorset" } ?? []

        return try urls.map { url in
            let data = try Data(contentsOf: url.appending(path: "Contents.json"))
            let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] ?? [:]
            return (url.deletingPathExtension().lastPathComponent, json)
        }
    }

    private static func hasDarkVariant(_ json: [String: Any]) -> Bool {
        let colors = json["colors"] as? [[String: Any]] ?? []
        return colors.contains { entry in
            let appearances = entry["appearances"] as? [[String: Any]] ?? []
            return appearances.contains { ($0["value"] as? String) == "dark" }
        }
    }

    /// A colorset with only a universal entry renders IDENTICALLY in both
    /// appearances. Nothing crashes and nothing looks obviously wrong — it just
    /// quietly is not dark mode, which is why this is checked against the
    /// catalog rather than by looking at a screenshot.
    @Test("Every colour token has a dark variant")
    func everyColourHasADarkVariant() throws {
        for (name, json) in try Self.colorsets() {
            #expect(
                Self.hasDarkVariant(json),
                "\(name) has no dark appearance — it will render identically in both"
            )
        }
    }

    /// §19.3: 3.0:1 for a headline. The Arm button was 2.46:1 in light mode
    /// (G34), because it took the primary fill and kept the accent's ink.
    @Test("Every primary button can be read", arguments: PrimaryButtonStyle.Fill.allCases, [ColorScheme.light, .dark])
    func buttonInkIsReadable(fill: PrimaryButtonStyle.Fill, scheme: ColorScheme) {
        let ratio = Self.contrast(fill.color, fill.ink, scheme)
        #expect(ratio >= 3.0, "\(fill) in \(scheme): \(ratio)")
    }

    /// §19.3, 4.5:1 for text. The app is no longer white: each ink has to be
    /// readable on every water, and on land.
    @Test("Text can be read on every surface it sits on", arguments: [ColorScheme.light, .dark])
    func textIsReadableOnWaterAndLand(scheme: ColorScheme) {
        let surfaces: [(String, Color)] = [
            ("background", AppColors.background), ("surface", AppColors.surface),
            ("sand", AppColors.sand), ("shallow", AppColors.shallow),
        ]
        let inks: [(String, Color)] = [
            ("textPrimary", AppColors.textPrimary), ("textSecondary", AppColors.textSecondary),
            ("primary", AppColors.primary),
        ]
        for (surfaceName, surface) in surfaces {
            for (inkName, ink) in inks {
                let ratio = Self.contrast(ink, surface, scheme)
                #expect(ratio >= 4.5, "\(inkName) on \(surfaceName) in \(scheme): \(ratio)")
            }
        }
        for warningSurface in [AppColors.background, AppColors.surface] {
            #expect(Self.contrast(AppColors.warning, warningSurface, scheme) >= 4.5)
        }
        // A gauge's number crosses the waterline.
        #expect(Self.contrast(AppColors.textPrimary, AppColors.mid, scheme) >= 4.5)
        #expect(Self.contrast(AppColors.onAccent, AppColors.glass, scheme) >= 4.5)
    }

    /// Deep water is dark in both appearances and uses the dark inks in both.
    @Test("Text can be read on deep water", arguments: [ColorScheme.light, .dark])
    func textIsReadableOnDeepWater(scheme: ColorScheme) {
        for ink in [AppColors.textPrimary, AppColors.textSecondary, AppColors.accent] {
            let ratio = Self.contrast(ink, AppColors.deep, .dark, on: scheme)
            #expect(ratio >= 4.5, "\(ink) in \(scheme): \(ratio)")
        }
    }

    private static func contrast(
        _ ink: Color, _ surface: Color, _ scheme: ColorScheme, on surfaceScheme: ColorScheme? = nil
    ) -> Double {
        let pair = [
            luminance(ink, scheme), luminance(surface, surfaceScheme ?? scheme),
        ].sorted()
        return (pair[1] + 0.05) / (pair[0] + 0.05)
    }

    private static func luminance(_ color: Color, _ scheme: ColorScheme) -> Double {
        var environment = EnvironmentValues()
        environment.colorScheme = scheme
        let c = color.resolve(in: environment)
        return 0.2126 * Double(c.linearRed) + 0.7152 * Double(c.linearGreen) + 0.0722 * Double(c.linearBlue)
    }

    /// `AccentColor` is the SYSTEM tint: tab-bar selection, links, the back
    /// chevron, the `+`. It shipped EMPTY, so every one of those rendered in
    /// iOS blue — a colour that appears nowhere in this app's palette — while
    /// `design-system.md` assigns "NavigationBar tint, links" to `colorPrimary`.
    ///
    /// Found by auditing the catalog, not the renders: system blue on system
    /// chrome looks like a decision until you check what the decision was.
    @Test("AccentColor is populated with the palette's primary")
    func accentColorMatchesThePalette() throws {
        guard let accent = try Self.colorsets().first(where: { $0.name == "AccentColor" }) else {
            Issue.record("AccentColor.colorset not found")
            return
        }

        let colors = accent.json["colors"] as? [[String: Any]] ?? []
        let populated = colors.filter { $0["color"] != nil }
        #expect(
            populated.count >= 2,
            "AccentColor must define BOTH appearances, or the system falls back to iOS blue"
        )
        #expect(Self.hasDarkVariant(accent.json))
    }
}

@Suite("Interface writing — TASK_6.4")
struct InterfaceWritingTests {

    private static func catalogue() throws -> [String: String] {
        let url = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()
            .appending(path: "TideWindow/Resources/Localizable.xcstrings")
        let json = try JSONSerialization.jsonObject(with: Data(contentsOf: url))
        let strings = (json as? [String: Any])?["strings"] as? [String: Any] ?? [:]

        return strings.compactMapValues { entry in
            ((entry as? [String: Any])?["localizations"] as? [String: Any])
                .flatMap { ($0["en"] as? [String: Any]) }
                .flatMap { ($0["stringUnit"] as? [String: Any]) }
                .flatMap { $0["value"] as? String }
        }
    }

    /// Every key in the catalogue is referenced by some source file.
    ///
    /// An orphan is not merely dead weight — it is what an UNBUILT affordance
    /// looks like from the catalogue's side. This sweep found `spot_detail.disarm`
    /// orphaned, and that turned out to mean `ArmWindowViewModel.disarm()` was
    /// implemented, tested, and unreachable: a user could commit to a window
    /// and had no way to take it back.
    @Test("No orphaned strings")
    func noOrphanedStrings() throws {
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()

        var source = ""
        for target in ["TideWindow", "TideWindowWidget"] {
            let urls = FileManager.default
                .enumerator(at: root.appending(path: target), includingPropertiesForKeys: nil)?
                .compactMap { $0 as? URL }
                .filter { $0.pathExtension == "swift" } ?? []
            for url in urls {
                source += (try? String(contentsOf: url, encoding: .utf8)) ?? ""
            }
        }

        let orphans = try Self.catalogue().keys.filter { source.contains("\"\($0)\"") == false }
        #expect(orphans.isEmpty, "orphaned keys: \(orphans.sorted())")
    }

    /// UX-5: "Errors: actionable + cause". A message that names a failure
    /// without a next step leaves the user with nothing to do.
    @Test("Error copy is actionable, not a status report")
    func errorCopyIsActionable() throws {
        let catalogue = try Self.catalogue()
        let banned = ["Error", "Failed", "Something went wrong", "Unknown error", "null", "nil"]

        for (key, value) in catalogue where key.contains("error") || key.contains("offline") {
            for phrase in banned {
                #expect(
                    value != phrase,
                    "\(key) is a status report, not an instruction: \(value)"
                )
            }
        }
    }

    /// The two spellings of one action that this audit found — "Add a Spot" on
    /// the Spots empty state (E01-F01 AC1's verbatim copy) and "Add a spot" on
    /// the Windows one. The same button in two places must read the same.
    @Test("One action, one spelling")
    func oneActionOneSpelling() throws {
        let catalogue = try Self.catalogue()
        let ctas = catalogue
            .filter { $0.key.hasSuffix(".cta") && $0.value.lowercased().contains("add a spot") }
            .map(\.value)

        #expect(Set(ctas).count <= 1, "the add-spot CTA is spelled \(Set(ctas).sorted())")
    }
}

@Suite("Motion & feedback — TASK_6.5")
struct MotionPolishTests {

    /// AP-04's specific case, in the feedback channel rather than the motion
    /// one: "Arming a window records a preference; it does not achieve
    /// anything."
    ///
    /// A `.success` notification haptic is the system's "you completed
    /// something" signal. Arming completes nothing — the window has not
    /// happened yet, and the app is forecasting. It gets a plain impact.
    @Test("Arming is acknowledged, not congratulated")
    func armingIsNotCelebrated() throws {
        let url = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()
            .appending(path: "TideWindow/Features/SpotDetail/SpotDetailView.swift")
        let source = try String(contentsOf: url, encoding: .utf8)

        guard let armButton = source.range(of: "private func armButton") else {
            Issue.record("armButton not found — did it move?")
            return
        }
        // The function body, up to the next `private func`.
        let rest = source[armButton.upperBound...]
        let body = rest.range(of: "\n    private ").map { String(rest[..<$0.lowerBound]) }
            ?? String(rest)

        #expect(
            body.contains("notification(.success)") == false,
            "AP-04: arming records a preference; it does not achieve anything"
        )
        #expect(body.contains("HapticFeedback.impact"), "it is still acknowledged")
    }

    /// PRD §14 specifies the error shake as ±8pt over 3 cycles. The token
    /// (`AppMotion.errorShake`) carries the DURATION; these carry the
    /// displacement, and nothing checked them until now.
    @Test("The error shake matches the specified amplitude and cycles")
    func errorShakeMatchesTheSpec() throws {
        let url = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()
            .appending(path: "TideWindow/UI/Components/Feedback/ShakeOnError.swift")
        let source = try String(contentsOf: url, encoding: .utf8)

        #expect(source.contains("amplitude: CGFloat = 8"), "PRD §14: ±8pt")
        #expect(source.contains("shakes: CGFloat = 3"), "PRD §14: 3 cycles")
    }

    /// UX-4: "Sheet presentation: default iOS spring (never custom
    /// `.move(edge:)` on sheet)" and "Navigation push: use default
    /// NavigationStack transition". Custom presentation animation is a
    /// violation, not a polish opportunity — which is what makes this a check
    /// for the ABSENCE of something.
    @Test("Presentation uses the system transitions")
    func presentationIsSystemStandard() throws {
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()
            .appending(path: "TideWindow")

        let urls = FileManager.default
            .enumerator(at: root, includingPropertiesForKeys: nil)?
            .compactMap { $0 as? URL }
            .filter { $0.pathExtension == "swift" } ?? []

        for url in urls {
            let source = (try? String(contentsOf: url, encoding: .utf8)) ?? ""
            #expect(
                source.contains(".transition(.move(") == false,
                "UX-4: sheets and pushes use the system transition — \(url.lastPathComponent)"
            )
        }
    }
}

@Suite("String catalogue — TASK_6.6")
struct StringCatalogueTests {

    private static func sources() -> [String] {
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()
        return ["TideWindow", "TideWindowWidget"].flatMap { target -> [String] in
            let urls = FileManager.default
                .enumerator(at: root.appending(path: target), includingPropertiesForKeys: nil)?
                .compactMap { $0 as? URL }
                .filter { $0.pathExtension == "swift" } ?? []
            return urls.compactMap { try? String(contentsOf: $0, encoding: .utf8) }
        }
    }

    private static func catalogueKeys() throws -> Set<String> {
        let url = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()
            .appending(path: "TideWindow/Resources/Localizable.xcstrings")
        let json = try JSONSerialization.jsonObject(with: Data(contentsOf: url))
        let strings = (json as? [String: Any])?["strings"] as? [String: Any] ?? [:]
        return Set(strings.keys)
    }

    /// A key with no catalogue entry renders as ITSELF — the user sees
    /// "windows.empty.headline" where the sentence should be. It is the one
    /// localisation failure that is invisible in code review and unmissable on
    /// screen, and it is exactly what `-screen factorBreakdown` showed once
    /// when a route pointed at a scaffold.
    @Test("Every key referenced in code exists in the catalogue")
    func noMissingKeys() throws {
        let catalogue = try Self.catalogueKeys()
        var used: Set<String> = []

        for source in Self.sources() {
            for pattern in [
                #"String\(localized:\s*"([^"]+)""#,
                #"LocalizedStringKey\("([^"]+)"\)"#,
                #"Text\("([a-z][a-z0-9_]*(?:\.[a-z0-9_]+)+)""#,
            ] {
                let regex = try NSRegularExpression(pattern: pattern)
                let range = NSRange(source.startIndex..., in: source)
                for match in regex.matches(in: source, range: range) {
                    if let r = Range(match.range(at: 1), in: source) {
                        used.insert(String(source[r]))
                    }
                }
            }
        }

        let missing = used.subtracting(catalogue).sorted()
        #expect(missing.isEmpty, "keys with no catalogue entry render as themselves: \(missing)")
        #expect(used.isEmpty == false, "the scan found no keys at all — the patterns are broken")
    }

    /// `NSLocalizedString` is the pre-Xcode-15 pattern. Mixing it with a String
    /// Catalogue means two extraction mechanisms and one of them silently wins.
    @Test("No NSLocalizedString anywhere")
    func noLegacyLocalization() {
        for source in Self.sources() {
            #expect(source.contains("NSLocalizedString") == false)
        }
    }

    /// UX-5: destructive confirmations name the CONSEQUENCE. "OK" on a
    /// discard dialog tells the user nothing about what they are agreeing to.
    @Test("Destructive confirmations name the consequence")
    func destructiveConfirmationsAreSpecific() throws {
        let url = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()
            .appending(path: "TideWindow/Resources/Localizable.xcstrings")
        let json = try JSONSerialization.jsonObject(with: Data(contentsOf: url))
        let strings = (json as? [String: Any])?["strings"] as? [String: Any] ?? [:]

        for (key, entry) in strings where key.contains("discard") || key.contains("confirm") {
            let value = ((entry as? [String: Any])?["localizations"] as? [String: Any])
                .flatMap { $0["en"] as? [String: Any] }
                .flatMap { $0["stringUnit"] as? [String: Any] }
                .flatMap { $0["value"] as? String } ?? ""

            #expect(["OK", "Yes", "Confirm"].contains(value) == false,
                    "\(key) = \(value) — name what happens, not that it happens")
        }
    }
}
