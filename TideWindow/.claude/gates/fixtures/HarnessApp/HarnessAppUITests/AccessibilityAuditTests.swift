import XCTest

/// FW-6, executed rather than grepped.
///
/// `XCUIApplication.performAccessibilityAudit(for:_:)` runs the same audit the
/// Accessibility Inspector runs, headless, from `xcodebuild test`. It is
/// available from iOS 17.0.
///
/// ── ONE CORRECTION WORTH RECORDING ──────────────────────────────────────────
/// The method is declared on `XCUIApplication` **only**. It is not available on
/// `XCUIElement`, so an audit cannot be scoped to a single component — verified
/// against `XCUIAutomation.framework` in the iPhoneSimulator SDK, where
/// `performAccessibilityAudit` appears in `XCUIApplication.h` and nowhere else.
///
/// Per-screen scoping therefore comes from *navigating to the screen first*,
/// using the same `-screen <name>` launch argument `ui-visual-capture.sh` uses
/// for FW-16. One app contract, two gates.
///
/// ── WHY THE HANDLER RETURNS TRUE ────────────────────────────────────────────
/// Left to itself, the audit records each issue as a test failure. These tests
/// need the opposite polarity: a planted defect that is *found* is a pass. The
/// issue handler collects the issues and returns `true` to suppress the
/// automatic failure, and each test then asserts on the collection itself.
///
/// Every test below fails if the gate stops detecting what it is supposed to
/// detect. That is the point — IF IT CANNOT FAIL, IT IS NOT A MECHANISM.
final class AccessibilityAuditTests: XCTestCase {

    override func setUp() {
        super.setUp()
        continueAfterFailure = false
    }

    // MARK: - Helper

    /// Launches at `screen` and returns every issue the named audit types find.
    @MainActor
    private func auditIssues(
        screen: String,
        types: XCUIAccessibilityAuditType
    ) throws -> [XCUIAccessibilityAuditIssue] {
        let app = XCUIApplication()
        app.launchArguments = ["-screen", screen]
        app.launch()

        // Assert we are actually on the screen we asked for. Without this the
        // whole suite could pass against the wrong view — the F-02 bug class
        // that made FW-16 photograph Apple's Settings app for three releases.
        XCTAssertTrue(
            app.otherElements[screen].waitForExistence(timeout: 10)
                || app.descendants(matching: .any)[screen].waitForExistence(timeout: 1),
            "Did not land on \(screen). The -screen launch argument contract is broken."
        )

        var issues: [XCUIAccessibilityAuditIssue] = []
        try app.performAccessibilityAudit(for: types) { issue in
            issues.append(issue)
            return true // handled here; do not auto-fail the test
        }

        // Print every issue with its element. A gate that says only "an issue
        // exists" is not actionable, and diagnosing this fixture's own first
        // draft needed exactly this output.
        for issue in issues {
            print("[AUDIT] \(screen) :: \(issue.compactDescription) "
                  + "| element=\(issue.element?.debugDescription ?? "nil") "
                  + "| detail=\(issue.detailedDescription)")
        }
        return issues
    }

    // MARK: - The control

    /// The clean screen must survive the full audit. If this fails, the finding
    /// is about the gate or the SDK, not about the screen.
    @MainActor
    func testCleanScreenPassesFullAudit() throws {
        let issues = try auditIssues(screen: "CleanScreen", types: .all)
        XCTAssertTrue(
            issues.isEmpty,
            "CleanScreen is the control and must pass .all. Found: "
                + issues.map(\.compactDescription).joined(separator: " | ")
        )
    }

    /// The default accent does not merely look generated — it fails Apple's
    /// own contrast audit.
    ///
    /// `DefaultsScreen` is a `.borderedProminent` button tinted `.blue`: the
    /// SwiftUI default, and what every generator emits. Measured on iOS 26.2,
    /// white-on-system-blue is reported as `Contrast failed` — not the softer
    /// "Contrast nearly passed" band that v26.3 found at 4.54:1, but an outright
    /// failure.
    ///
    /// This is the evidence under FW-18's "Default accent as the app's colour"
    /// detector. The tell is not a matter of taste: the value nobody chose is
    /// also not shippable.
    ///
    /// Everything else on that screen — labels, 44pt targets, Dynamic Type,
    /// tokenised colours — is correct, which is the point. It passes FW-4, FW-6,
    /// FW-11 and FW-12 and still fails here and in `--section tells`.
    @MainActor
    func testDefaultBlueTintFailsAppleContrastAudit() throws {
        let issues = try auditIssues(screen: "DefaultsScreen", types: .contrast)
        XCTAssertTrue(
            issues.contains { $0.element?.label == "Do the thing" },
            "Expected the .tint(.blue) prominent button to fail the contrast audit. Found: "
                + issues.map { "\($0.compactDescription) [\($0.element?.label ?? "?")]" }
                        .joined(separator: " | ")
        )
    }

    // MARK: - Planted defects

    @MainActor
    func testUnlabelledIconIsDetected() throws {
        let issues = try auditIssues(
            screen: "UnlabelledIconScreen",
            types: .sufficientElementDescription
        )
        XCTAssertFalse(
            issues.isEmpty,
            "The icon-only button has no accessible description and the audit did not flag it."
        )
    }

    @MainActor
    func testInsufficientContrastIsDetected() throws {
        let issues = try auditIssues(screen: "LowContrastScreen", types: .contrast)
        XCTAssertFalse(
            issues.isEmpty,
            "#818181 on #FFFFFF measures ~3.90:1, below WCAG AA 4.5:1, and was not flagged."
        )
    }

    /// The 12pt control must be flagged. This is the audit doing its job.
    @MainActor
    func testTinyTapTargetIsDetectedByAudit() throws {
        let issues = try auditIssues(screen: "SmallTargetScreen", types: .hitRegion)
        XCTAssertFalse(
            issues.isEmpty,
            "A 12x12pt control was not flagged by the .hitRegion audit."
        )
    }

    /// Pins the measured boundary between the two mechanisms.
    ///
    /// `SmallTargetScreen` carries a 30x30pt control alongside the 12x12pt one.
    /// 30pt violates the 44pt HIG minimum, and on iOS 26.2 the `.hitRegion`
    /// audit does **not** flag it — verified by rendering it and reading the
    /// element frame back as exactly 30.0 x 30.0.
    ///
    /// So `.hitRegion` is not a superset of FW-12's static 44pt scan, and
    /// replacing that scan with the audit would lose coverage of the most
    /// common tap-target defect there is.
    ///
    /// This test passes today. If Apple tightens the threshold to the HIG
    /// minimum it starts failing, which is the notification we want: at that
    /// point the static check becomes redundant and can be retired on evidence.
    @MainActor
    func testAuditDoesNotEnforceTheFortyFourPointMinimum() throws {
        let issues = try auditIssues(screen: "SmallTargetScreen", types: .hitRegion)
        XCTAssertEqual(
            issues.count, 1,
            "Expected exactly one .hitRegion issue (the 12pt control). "
                + "Two would mean the audit now flags the 30pt control too — "
                + "re-evaluate whether ci-checks.sh's 44pt scan is still needed. "
                + "Found: " + issues.map(\.compactDescription).joined(separator: " | ")
        )
    }

    @MainActor
    func testFixedFontSizeIsDetected() throws {
        let issues = try auditIssues(screen: "FixedFontScreen", types: .dynamicType)
        XCTAssertFalse(
            issues.isEmpty,
            "A hardcoded 34pt label cannot scale with Dynamic Type and was not flagged."
        )
    }

    // MARK: - The routing contract itself

    /// PHASE_3 TASK_3.3 requires an unrecognised `-screen` value to be
    /// unmistakable, never a silent fall-through to the default screen. A
    /// fall-through is indistinguishable from success to every gate downstream.
    @MainActor
    func testUnknownRouteDoesNotFallThroughToDefault() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-screen", "NoSuchScreen"]
        app.launch()

        XCTAssertTrue(
            app.descendants(matching: .any)["UnknownRouteScreen"].waitForExistence(timeout: 10),
            "An unknown route must render the error screen."
        )
        XCTAssertFalse(
            app.descendants(matching: .any)["IndexScreen"].exists,
            "An unknown route fell through to the default screen. FW-16 cannot tell that from success."
        )
    }
}
