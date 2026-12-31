//
//  RuleEditorTests.swift
//  TideWindowTests
//
//  E04-F01 AC1 · AC2 · AC3 · AC4 · AC5 · AC6. R-2.2.1 · R-2.2.2 · R-4.1.1.
//

import Foundation
import Testing
@testable import TideWindow

@Suite("Custom rule editor — E04-F01")
struct RuleEditorTests {

    private let now = Date(timeIntervalSince1970: 1_786_000_000)

    private func rule(comfort: Double = 12, cutoff: Double = 20) -> WindowRule {
        WindowRule(
            id: UUID(), name: "R", presetKey: "last_of_the_ebb",
            stagePhase: .falling, stageFractionMin: 0.6, stageFractionMax: 1.0,
            heightMinMeters: nil, heightMaxMeters: nil,
            gustComfortKnots: comfort, gustCutoffKnots: cutoff,
            preferredBearingDegrees: 315, bearingArcDegrees: 90,
            cloudMaxPercent: 40, lightPreference: .any, isCustom: false
        )
    }

    // MARK: - AC2 VALIDATION

    /// R-2.2.2 makes the cutoff a hard `.skip` override. If it sits at or below
    /// the comfort limit there is no band left in which a gust is merely
    /// uncomfortable — the ramp is unreachable, so every window at that spot
    /// scores zero and the user is told nothing about why.
    @Test("A cutoff at or below the comfort limit fails validation")
    func cutoffMustExceedComfort() {
        #expect(RuleValidation.failures(for: rule(comfort: 12, cutoff: 20)).isEmpty)

        for cutoff in [12.0, 11.0, 0.0] {
            let failures = RuleValidation.failures(for: rule(comfort: 12, cutoff: cutoff))
            #expect(
                failures.contains(.cutoffNotAboveComfort),
                "cutoff \(cutoff) is not above the comfort limit of 12"
            )
        }
    }

    /// AC2 specifies this copy verbatim.
    @Test("AC2's message is the one the acceptance criterion names")
    func validationCopyMatchesTheAC() {
        #expect(
            RuleValidation.Failure.cutoffNotAboveComfort.reason
                == "Enter a gust cutoff above the comfort limit."
        )
        #expect(RuleValidation.Failure.cutoffNotAboveComfort.field == "gustCutoffKnots")
    }

    /// A form that reveals its problems one at a time makes the user submit
    /// again to discover the next one.
    @Test("Every failure is reported, not just the first")
    func allFailuresAreReported() {
        var broken = rule(comfort: 12, cutoff: 10)
        broken.heightMinMeters = 2.0
        broken.heightMaxMeters = 0.5
        broken.stageFractionMin = 0.9
        broken.stageFractionMax = 0.2

        let failures = RuleValidation.failures(for: broken)
        #expect(failures.count == 3)
        #expect(Set(failures) == [.cutoffNotAboveComfort, .heightBandInverted, .stageFractionInverted])
    }

    // MARK: - AC5 PREVIEW

    private func window(offsetHours: Double, id: UUID = UUID()) -> TideWindow {
        let start = now.addingTimeInterval(offsetHours * 3600)
        return TideWindow(
            id: id, spotId: UUID(), startAt: start,
            endAt: start.addingTimeInterval(7200),
            midHeightMeters: 1.0, score: 0, verdict: .skip, confidence: .full,
            status: .scored, tideFactor: 0, windFactor: 0, conditionFactor: 0,
            rationale: "", scoredAt: start
        )
    }

    /// "the next 20 windows" — and NEXT is load-bearing. Previewing against
    /// windows already in the past lets a user tune a rule against weather that
    /// has already happened.
    @Test("The preview covers at most 20 upcoming windows, never past ones")
    func previewTakesTheNextTwenty() {
        let past = (1...5).map { window(offsetHours: -Double($0) * 3) }
        let future = (1...30).map { window(offsetHours: Double($0)) }

        let preview = RulePreviewUseCase.preview(
            rule: rule(), windows: past + future, samplesByWindow: [:],
            coordinate: Coordinate(latitude: 37.8, longitude: -122.5), now: now
        )

        #expect(preview.total == RulePreviewUseCase.sampleSize)
        #expect(preview.rows.allSatisfy { $0.startAt > now })
        #expect(preview.rows == preview.rows.sorted { $0.startAt < $1.startAt })
    }

    /// AC5's count is `.go` only. A `.marginal` window is precisely one the
    /// rule did NOT clear — counting it would make the compass arc look more
    /// permissive than it is, on the control whose whole job is showing how
    /// permissive it is.
    @Test("The passing count counts .go, not .marginal")
    func passingCountIsGoOnly() {
        let rows = [
            RulePreviewRow(id: UUID(), startAt: now, score: 90, verdict: .go, confidence: .full),
            RulePreviewRow(id: UUID(), startAt: now, score: 60, verdict: .marginal, confidence: .full),
            RulePreviewRow(id: UUID(), startAt: now, score: 10, verdict: .skip, confidence: .full),
        ]
        #expect(RulePreview(rows: rows).passingCount == 1)
        #expect(RulePreview(rows: rows).total == 3)
    }

    /// Fewer than 20 upcoming windows is normal, not an error — a newly added
    /// spot has almost none.
    @Test("A short window list previews what exists")
    func shortListIsFine() {
        let preview = RulePreviewUseCase.preview(
            rule: rule(), windows: [window(offsetHours: 1)], samplesByWindow: [:],
            coordinate: Coordinate(latitude: 37.8, longitude: -122.5), now: now
        )
        #expect(preview.total == 1)
    }

    // MARK: - AC5/AC6 COMPASS

    /// Compass bearings run clockwise from north and wrap. Without
    /// normalisation a drag past north produces a negative bearing, which the
    /// scoring engine's circular mean would read as a different direction.
    @Test("Bearings normalise into 0..<360 across the wrap")
    func bearingsNormalise() {
        #expect(BearingArcControl.normalized(0) == 0)
        #expect(BearingArcControl.normalized(359) == 359)
        #expect(BearingArcControl.normalized(360) == 0)
        #expect(BearingArcControl.normalized(-5) == 355)
        #expect(BearingArcControl.normalized(-365) == 355)
        #expect(BearingArcControl.normalized(725) == 5)
    }

    /// AC5 bans a numeric bearing field from the SCREEN. VoiceOver is not the
    /// screen — a dial with no spoken value is unusable without sight, so the
    /// accessibility value carries the number the sighted user is spared.
    @Test("The compass speaks a direction, not a raw bearing")
    func compassSpeaksItsValue() {
        let spoken = BearingArcControl.spokenValue(315, arc: 90)
        #expect(spoken.contains("northwest"))
        #expect(spoken.contains("90"))
    }

    /// §19.1: the gust steppers have a mandatory value of "[N] knots".
    @Test("A gust limit is spoken in knots")
    func gustLimitIsSpokenInKnots() {
        let stepper = ThresholdStepper(
            title: "Gust cutoff", value: 20,
            format: String(localized: "rule_editor.knots.format"), onChange: { _ in }
        )
        #expect(stepper.spokenValue == "20 knots")
    }

    /// A rule with no direction preference must not announce one. The first
    /// version rendered `nil` as 0 and drew a definite north preference — the
    /// third time this project has shown an unset constraint as a real one,
    /// after "cloud under 100%" and the height band.
    @Test("No direction preference announces 'any direction', not north")
    func noPreferenceIsNotNorth() {
        let spoken = BearingArcControl.spokenValue(nil, arc: 90)
        #expect(spoken.contains("Any direction"))
        #expect(spoken.contains("north") == false)
        #expect(spoken.contains("90") == false, "there is no arc width to report")
    }
}

@Suite("Rule editor view model — E04-F01 AC3 · AC4", .serialized)
@MainActor
struct RuleEditorViewModelTests {

    private let now = Date(timeIntervalSince1970: 1_786_000_000)

    private func makeSpot() -> Spot {
        Spot(
            id: UUID(), name: "Bodega Head", latitude: 38.3033, longitude: -123.0553,
            status: .active, createdAt: Date(timeIntervalSince1970: 1_786_000_000),
            updatedAt: Date(timeIntervalSince1970: 1_786_000_000),
            sortIndex: 0, stationId: "9415625"
        )
    }

    private func makeViewModel(
        entitlement: Entitlement, spot: Spot, rule: WindowRule?
    ) -> (RuleEditorViewModel, MockRuleRepository) {
        let rules = MockRuleRepository(rules: rule.map { [spot.id: $0] } ?? [:])
        let viewModel = RuleEditorViewModel(
            spotId: spot.id,
            spots: MockSpotRepository(spots: [spot]),
            rules: rules,
            windows: MockWindowRepository(),
            forecast: MockForecastRepository(),
            entitlements: EntitlementStore(service: MockEntitlementService(entitlement: entitlement)),
            clock: FixedClock(at: now)
        )
        return (viewModel, rules)
    }

    private func preset() -> WindowRule { RulePresets.lastOfTheEbb() }

    // MARK: - AC4 ENTITLEMENT

    /// "no field is editable and no partial edit is possible."
    ///
    /// The guard is on the single mutation path rather than on each control,
    /// because a per-control check is a per-control chance to forget one — and
    /// the one that gets forgotten is the one that lets a free user write.
    @Test("A free user cannot mutate the draft at all")
    func freeUserCannotEdit() async {
        let spot = makeSpot()
        let (viewModel, rules) = makeViewModel(entitlement: .free, spot: spot, rule: preset())
        await viewModel.load()

        #expect(viewModel.isEditable == false)
        let before = viewModel.draft

        viewModel.update { $0.gustCutoffKnots = 99 }
        #expect(viewModel.draft == before, "AC4: no partial edit is possible")

        // And save must not write either — a disabled button is a UI
        // affordance, not an enforcement point.
        let saved = await viewModel.save()
        #expect(saved == false)
        #expect(await rules.saveCallCount == 0)
    }

    /// AC4 says the preset stays VISIBLE and read-only. A free user who is
    /// shown nothing cannot tell what they would be buying.
    @Test("A free user still sees the spot's preset")
    func freeUserSeesThePreset() async {
        let spot = makeSpot()
        let (viewModel, _) = makeViewModel(entitlement: .free, spot: spot, rule: preset())
        await viewModel.load()

        #expect(viewModel.draft != nil)
        #expect(viewModel.draft?.gustCutoffKnots == preset().gustCutoffKnots)
    }

    @Test("A Pro user can edit and save")
    func proUserCanEdit() async {
        let spot = makeSpot()
        let (viewModel, rules) = makeViewModel(entitlement: .pro, spot: spot, rule: preset())
        await viewModel.load()

        viewModel.update { $0.gustCutoffKnots = 25 }
        #expect(viewModel.draft?.gustCutoffKnots == 25)

        #expect(await viewModel.save())
        #expect(await rules.saveCallCount == 1)
    }

    // MARK: - AC3 UNSAVED_CHANGES

    /// Dirtiness is measured against the ORIGINAL, not tracked as a flag.
    /// Dragging a stepper up and back down leaves nothing to discard, and
    /// prompting anyway trains the user to dismiss the dialog unread — which is
    /// how the one that mattered gets dismissed too.
    @Test("Editing and reverting leaves the draft clean")
    func revertingIsNotDirty() async {
        let spot = makeSpot()
        let (viewModel, _) = makeViewModel(entitlement: .pro, spot: spot, rule: preset())
        await viewModel.load()
        #expect(viewModel.isDirty == false)

        let original = preset().gustComfortKnots
        viewModel.update { $0.gustComfortKnots = original + 3 }
        #expect(viewModel.isDirty)

        viewModel.update { $0.gustComfortKnots = original }
        #expect(viewModel.isDirty == false, "back where it started — nothing to discard")
    }

    @Test("Discard restores the loaded rule")
    func discardRestores() async {
        let spot = makeSpot()
        let (viewModel, _) = makeViewModel(entitlement: .pro, spot: spot, rule: preset())
        await viewModel.load()

        viewModel.update { $0.cloudMaxPercent = 5 }
        #expect(viewModel.isDirty)

        viewModel.discard()
        #expect(viewModel.isDirty == false)
        #expect(viewModel.draft?.cloudMaxPercent == preset().cloudMaxPercent)
    }

    // MARK: - AC2, through the view model

    /// A failed save must not dismiss and must not write. Dismissing on a
    /// failed save discards the user's work while looking like a success.
    @Test("An invalid draft is not saved")
    func invalidDraftIsNotSaved() async {
        let spot = makeSpot()
        let (viewModel, rules) = makeViewModel(entitlement: .pro, spot: spot, rule: preset())
        await viewModel.load()

        viewModel.update { $0.gustCutoffKnots = $0.gustComfortKnots }
        #expect(await viewModel.save() == false)
        #expect(await rules.saveCallCount == 0)
        #expect(viewModel.firstFailure == .cutoffNotAboveComfort)
    }

    // MARK: - G14, limits that can be taken away again

    /// `nil` is "any height" to the scoring. The editor could only ever set a
    /// number, so a limit once touched was there for good.
    @Test("A height limit can be switched off, and saves as none")
    func heightLimitsCanBeRemoved() async {
        let spot = makeSpot()
        let (viewModel, rules) = makeViewModel(entitlement: .pro, spot: spot, rule: RulePresets.deepMinusTide())
        await viewModel.load()
        #expect(viewModel.draft?.heightMaxMeters == 0)

        viewModel.limitHighestHeight(false)
        viewModel.limitLowestHeight(true)
        viewModel.limitLowestHeight(false)

        #expect(await viewModel.save())
        let saved = try? await rules.rule(forSpot: spot.id)
        #expect(saved != nil && saved?.heightMinMeters == nil && saved?.heightMaxMeters == nil)
    }

    @Test("A limit switched on is never the wrong side of the other", arguments: [-1.5, 0, 0.4, 4.2])
    func newLimitIsValid(other: Double) async {
        let spot = makeSpot()
        let (viewModel, _) = makeViewModel(entitlement: .pro, spot: spot, rule: preset())
        await viewModel.load()

        viewModel.update { $0.heightMaxMeters = other }
        viewModel.limitLowestHeight(true)
        #expect(viewModel.draft?.heightMinMeters != nil && viewModel.validationFailures.isEmpty)

        viewModel.update { $0.heightMinMeters = other; $0.heightMaxMeters = nil }
        viewModel.limitHighestHeight(true)
        #expect(viewModel.draft?.heightMaxMeters != nil && viewModel.validationFailures.isEmpty)
    }

    /// 0.1 added three times is 0.30000000000000004, which is above 0.3.
    @Test("Two limits that read the same are the same")
    func stepsAddUp() {
        let up = (0..<3).reduce(0.0) { sum, _ in RuleEditorViewModel.tenths(sum + 0.1) }
        let down = (0..<30).reduce(3.0) { sum, _ in RuleEditorViewModel.tenths(sum - 0.1) }
        #expect(up == 0.3)
        #expect(String(format: "%.1f", down) == "0.0", "not -0.0")
    }

    @Test("A free user cannot switch a limit on or off")
    func freeUserCannotSwitchLimits() async {
        let spot = makeSpot()
        let (viewModel, _) = makeViewModel(entitlement: .free, spot: spot, rule: RulePresets.deepMinusTide())
        await viewModel.load()
        let before = viewModel.draft

        viewModel.limitHighestHeight(false)
        viewModel.limitLowestHeight(true)
        #expect(viewModel.draft == before)
    }

    // MARK: - R-4.1.1

    /// An edited rule stops being a preset. Without this it keeps claiming a
    /// `presetKey` whose numbers the user has changed, and the factor breakdown
    /// would name a preset that no longer describes the rule it is explaining.
    @Test("Saving an edit marks the rule custom and clears its preset key")
    func editedRuleBecomesCustom() async {
        let spot = makeSpot()
        let (viewModel, _) = makeViewModel(entitlement: .pro, spot: spot, rule: preset())
        await viewModel.load()
        #expect(viewModel.draft?.presetKey != nil)

        viewModel.update { $0.cloudMaxPercent = 15 }
        #expect(await viewModel.save())

        #expect(viewModel.draft?.isCustom == true)
        #expect(viewModel.draft?.presetKey == nil)
    }

    /// Saving an UNCHANGED preset must leave it a preset. Otherwise merely
    /// opening the editor and pressing Save would silently convert every
    /// preset into a custom rule — and on downgrade, R-4.1.1 keeps custom rules
    /// read-only, so the user would lose the ability to switch presets.
    @Test("Saving without editing leaves the preset a preset")
    func unchangedPresetStaysAPreset() async {
        let spot = makeSpot()
        let (viewModel, _) = makeViewModel(entitlement: .pro, spot: spot, rule: preset())
        await viewModel.load()

        #expect(await viewModel.save())
        #expect(viewModel.draft?.isCustom == false)
        #expect(viewModel.draft?.presetKey == preset().presetKey)
    }
}

@Suite("Progressive disclosure — E04-F01 §5.4")
@MainActor
struct RuleEditorDisclosureTests {

    /// §5.4: the editor opens with stage and gust ONLY. The capture fixture
    /// opens everything so FW-16 can see the compass, and that override is
    /// keyed to `-screen` — which a unit test run does not pass. If this ever
    /// fails, the fixture's convenience has leaked into the shipping default.
    @Test("The shipping default is collapsed")
    func shipsCollapsed() {
        #expect(
            RuleEditorViewModel.startsExpandedForCapture == false,
            "a unit test is not a -screen capture; the disclosure must be closed"
        )
    }
}
