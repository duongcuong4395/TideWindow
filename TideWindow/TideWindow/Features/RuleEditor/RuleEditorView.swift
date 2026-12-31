//
//  RuleEditorView.swift
//  TideWindow
//
//  E04-F01 AC1–AC6.
//
//  §5.4 progressive disclosure, in SCORING-WEIGHT order: stage (0.50) and gust
//  (0.30) are always visible; height, direction and cloud/light are revealed.
//  The order is not an aesthetic choice — showing the 0.20-weight cloud ceiling
//  above the 0.50-weight stage would teach the user the wrong model of what
//  moves their score.
//

import SwiftUI

struct RuleEditorView: View {
    @Environment(AppDependencies.self) private var deps
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let spotId: UUID
    let onPaywall: () -> Void
    /// TASK_5.2 — tells the app that scores computed against the OLD thresholds
    /// are now stale. Every screen showing a score is affected.
    var onSaved: () -> Void = {}

    @State private var viewModel: RuleEditorViewModel?
    @State private var showsDiscardDialog = false
    @State private var shakeToken = 0

    var body: some View {
        NavigationStack {
            content
                .seaChrome()
                .navigationTitle(Text("rule_editor.title"))
                .navigationBarTitleDisplayMode(.inline)
                .toolbar { toolbar }
                // AC3 UNSAVED_CHANGES.
                .confirmationDialog(
                    Text("rule_editor.discard.title"),
                    isPresented: $showsDiscardDialog,
                    titleVisibility: .visible
                ) {
                    Button(String(localized: "rule_editor.discard.confirm"), role: .destructive) {
                        viewModel?.discard()
                        dismiss()
                    }
                    Button(String(localized: "rule_editor.discard.keep"), role: .cancel) {}
                }
        }
        // PRD §16.5. Dragged down, the sheet threw the changes away unasked.
        // Cancel is the way out that asks.
        .interactiveDismissDisabled(viewModel?.isDirty == true)
        .task { await start() }
    }

    @ViewBuilder
    private var content: some View {
        switch viewModel?.state ?? .idle {
        case .idle, .loading:
            skeleton
        case .loaded:
            form
        case .empty:
            EmptyStateView(
                symbol: "slider.horizontal.3",
                headline: String(localized: "rule_editor.title"),
                message: nil
            )
        case .error(let error):
            ErrorStateView(
                headline: error.errorDescription ?? String(localized: "windows.error.headline"),
                message: nil,
                retryTitle: String(localized: "common.retry.button")
            ) {
                Task { await start(force: true) }
            }
        }
    }

    private var skeleton: some View {
        VStack(alignment: .leading, spacing: Spacing.l) {
            ForEach(0..<4, id: \.self) { _ in
                TideSkeletonView().frame(height: AppFontMetrics.bodyHeight)
            }
            Spacer(minLength: 0)
        }
        .padding(Spacing.l)
    }

    // MARK: - Form

    @ViewBuilder
    private var form: some View {
        if let viewModel, let draft = viewModel.draft {
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: Spacing.l) {
                        if viewModel.isEditable == false { lockedNotice }

                        preview(viewModel)
                        stageSection(viewModel, draft)
                        gustSection(viewModel, draft).id(RuleValidation.Failure.cutoffNotAboveComfort)

                        if viewModel.showsAllConditions {
                            heightSection(viewModel, draft).id(RuleValidation.Failure.heightBandInverted)
                            directionSection(viewModel, draft)
                            conditionSection(viewModel, draft)
                        } else {
                            // A DISCLOSURE, not a primary action. As a full-width
                            // SecondaryButtonStyle box it was the largest mass on
                            // the screen — the least important control dominating
                            // it, which is exactly what FW-13 asks about. Seen in
                            // the first capture.
                            Button {
                                withAnimation(
                                    AppMotion.respecting(AppSpring.card, reduceMotion: reduceMotion)
                                ) {
                                    viewModel.showsAllConditions = true
                                }
                            } label: {
                                HStack(spacing: Spacing.xs) {
                                    Text("rule_editor.reveal.more")
                                    Image(systemName: "chevron.down")
                                        .font(AppFonts.footnote)
                                }
                                .font(AppFonts.body)
                                .foregroundStyle(AppColors.accent)
                            }
                            .accessibilityHint(Text("rule_editor.reveal.hint"))
                        }

                        Spacer(minLength: 0)
                    }
                    .padding(Spacing.l)
                }
                .onChange(of: shakeToken) { showFailure(viewModel.firstFailure, with: proxy) }
            }
        }
    }

    /// Save is in the bar at the top, so what is wrong may be off the screen:
    /// a refused save looked like a dead button.
    private func showFailure(_ failure: RuleValidation.Failure?, with proxy: ScrollViewProxy) {
        guard let failure else { return }
        withAnimation(AppMotion.respecting(AppSpring.card, reduceMotion: reduceMotion)) {
            proxy.scrollTo(failure, anchor: .center)
        }
        AccessibilityNotification.Announcement(failure.reason).post()
    }

    /// AC4. The preset stays VISIBLE and read-only — a `.free` user is shown
    /// what they have, not a wall. One CTA, per the acceptance criterion.
    private var lockedNotice: some View {
        VStack(alignment: .leading, spacing: Spacing.s) {
            Text("rule_editor.locked.headline")
                .font(AppFonts.headline)
                .foregroundStyle(AppColors.textPrimary)
            Text("rule_editor.locked.body")
                .font(AppFonts.footnote)
                .foregroundStyle(AppColors.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            Button(String(localized: "rule_editor.locked.cta"), action: onPaywall)
                .buttonStyle(PrimaryButtonStyle(reduceMotion: reduceMotion))
        }
        .accessibilityElement(children: .combine)
        .accessibilityHint(Text("rule_editor.locked.a11y"))
    }

    /// AC1/AC5's live count.
    @ViewBuilder
    private func preview(_ viewModel: RuleEditorViewModel) -> some View {
        if viewModel.preview.total == 0 {
            Text("rule_editor.preview.none")
                .font(AppFonts.footnote)
                .foregroundStyle(AppColors.textSecondary)
        } else {
            VStack(alignment: .leading, spacing: Spacing.xs) {
                Text(
                    String(
                        format: String(localized: "rule_editor.preview.format"),
                        viewModel.preview.passingCount, viewModel.preview.total
                    )
                )
                .font(AppFonts.headline)
                .foregroundStyle(AppColors.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
                .contentTransition(.numericText())
                .animation(
                    AppMotion.respecting(AppMotion.verdictReveal, reduceMotion: reduceMotion),
                    value: viewModel.preview.passingCount
                )

                previewBars(viewModel.preview)
            }
        }
    }

    private func previewBars(_ preview: RulePreview) -> some View {
        HStack(spacing: 2) {
            ForEach(preview.rows) { row in
                Capsule()
                    // DV-02 restricts the accent to THE answer — `WindowRow`
                    // tints only the top-ranked `.go` row. Twenty accent bars
                    // here would spend that reservation on a preview, and the
                    // first capture showed it as a solid amber slab across the
                    // top of the screen. `primary` is the score-track colour
                    // this project already uses for "passes".
                    .fill(row.verdict == .go ? AppColors.primary : AppColors.border)
                    .frame(height: AppTheme.scoreTrackHeight * 3)
            }
        }
        .accessibilityHidden(true)   // the count above already says this
    }

    // MARK: - Sections, in scoring-weight order

    private func stageSection(_ viewModel: RuleEditorViewModel, _ draft: WindowRule) -> some View {
        section("rule_editor.section.stage") {
            Picker(
                String(localized: "rule_editor.section.stage"),
                selection: Binding(
                    get: { draft.stagePhase },
                    set: { phase in viewModel.update { $0.stagePhase = phase } }
                )
            ) {
                ForEach(StagePhase.allCases, id: \.self) { phase in
                    Text(phase.localizedDescription).tag(phase)
                }
            }
            .pickerStyle(.segmented)
            .disabled(viewModel.isEditable == false)
        }
    }

    private func gustSection(_ viewModel: RuleEditorViewModel, _ draft: WindowRule) -> some View {
        section("rule_editor.section.gust", failure: .cutoffNotAboveComfort) {
            ThresholdStepper(
                title: String(localized: "rule_editor.gust.comfort"),
                value: draft.gustComfortKnots,
                format: String(localized: "rule_editor.knots.format"),
                range: 0...60, isEnabled: viewModel.isEditable
            ) { value in viewModel.update { $0.gustComfortKnots = value } }

            ThresholdStepper(
                title: String(localized: "rule_editor.gust.cutoff"),
                value: draft.gustCutoffKnots,
                format: String(localized: "rule_editor.knots.format"),
                range: 0...80, isEnabled: viewModel.isEditable
            ) { value in viewModel.update { $0.gustCutoffKnots = value } }
        }
    }

    private func heightSection(_ viewModel: RuleEditorViewModel, _ draft: WindowRule) -> some View {
        section("rule_editor.section.height", failure: .heightBandInverted) {
            heightLimit(
                "rule_editor.height.lowest", stepper: String(localized: "rule_editor.height.min"),
                value: draft.heightMinMeters, isEnabled: viewModel.isEditable,
                onToggle: { viewModel.limitLowestHeight($0) },
                onChange: { value in viewModel.update { $0.heightMinMeters = value } }
            )
            heightLimit(
                "rule_editor.height.highest", stepper: String(localized: "rule_editor.height.max"),
                value: draft.heightMaxMeters, isEnabled: viewModel.isEditable,
                onToggle: { viewModel.limitHighestHeight($0) },
                onChange: { value in viewModel.update { $0.heightMaxMeters = value } }
            )
        }
    }

    /// The stepper is there only while there is a limit. It used to show 0 and
    /// 3 m for a rule that had none.
    @ViewBuilder
    private func heightLimit(
        _ titleKey: LocalizedStringKey, stepper title: String, value: Double?, isEnabled: Bool,
        onToggle: @escaping (Bool) -> Void, onChange: @escaping (Double) -> Void
    ) -> some View {
        Toggle(titleKey, isOn: Binding(get: { value != nil }, set: { onToggle($0) }))
            .font(AppFonts.body)
            .foregroundStyle(isEnabled ? AppColors.textPrimary : AppColors.textSecondary)
            .tint(AppColors.primary)
            .disabled(isEnabled == false)
        if let value {
            ThresholdStepper(
                title: title, value: value,
                format: String(localized: "rule_editor.metres.format"),
                step: 0.1, range: -2...6, isEnabled: isEnabled
            ) { onChange(RuleEditorViewModel.tenths($0)) }
        }
    }

    private func directionSection(_ viewModel: RuleEditorViewModel, _ draft: WindowRule) -> some View {
        section("rule_editor.section.direction") {
            BearingArcControl(
                bearingDegrees: Binding(
                    get: { draft.preferredBearingDegrees },
                    set: { value in viewModel.update { $0.preferredBearingDegrees = value } }
                ),
                arcWidthDegrees: Binding(
                    get: { draft.bearingArcDegrees },
                    set: { value in viewModel.update { $0.bearingArcDegrees = value } }
                ),
                isEnabled: viewModel.isEditable
            )
            .frame(maxWidth: .infinity)

            // With no preference set, the dial is a faint ring with no needle —
            // correct, but it reads as decoration rather than a control. AC5
            // makes this the primary way to express direction, so it has to
            // say it can be touched.
            if draft.preferredBearingDegrees == nil {
                Text("rule_editor.arc.hint")
                    .font(AppFonts.footnote)
                    .foregroundStyle(AppColors.textSecondary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                // A width means nothing until there is a direction.
                ThresholdStepper(
                    title: String(localized: "rule_editor.arc.width"),
                    value: draft.bearingArcDegrees,
                    format: String(localized: "rule_editor.degrees.format"),
                    step: 5, range: 15...360, isEnabled: viewModel.isEditable
                ) { value in viewModel.update { $0.bearingArcDegrees = value } }

                // The dial can only choose, so there has to be a way back.
                Button("rule_editor.arc.clear") {
                    viewModel.update { $0.preferredBearingDegrees = nil }
                }
                .font(AppFonts.body)
                .foregroundStyle(viewModel.isEditable ? AppColors.accent : AppColors.textSecondary)
                .frame(maxWidth: .infinity, minHeight: AppTheme.minimumTapTarget)
                .disabled(viewModel.isEditable == false)
            }
        }
    }

    private func conditionSection(_ viewModel: RuleEditorViewModel, _ draft: WindowRule) -> some View {
        section("rule_editor.section.condition") {
            ThresholdStepper(
                title: String(localized: "rule_editor.cloud.max"),
                value: draft.cloudMaxPercent,
                format: String(localized: "rule_editor.percent.format"),
                step: 5, range: 0...100, isEnabled: viewModel.isEditable
            ) { value in viewModel.update { $0.cloudMaxPercent = value } }

            Picker(
                String(localized: "rule_editor.light.label"),
                selection: Binding(
                    get: { draft.lightPreference },
                    set: { light in viewModel.update { $0.lightPreference = light } }
                )
            ) {
                ForEach(LightPreference.allCases, id: \.self) { light in
                    Text(light.localizedDescription).tag(light)
                }
            }
            .pickerStyle(.segmented)
            .disabled(viewModel.isEditable == false)
        }
    }

    /// - Parameter failure: what can be wrong in this section, if anything.
    private func section(
        _ titleKey: LocalizedStringKey, failure: RuleValidation.Failure? = nil,
        @ViewBuilder content: () -> some View
    ) -> some View {
        // Looked for among all the failures. By the first alone, a wrong gust
        // limit hid that the heights were wrong too.
        let failing = viewModel?.validationFailures.first { $0 == failure }
        return VStack(alignment: .leading, spacing: Spacing.s) {
            Text(titleKey)
                .font(AppFonts.footnote.weight(.semibold))
                .foregroundStyle(AppColors.primary)
                .textCase(nil)
            content()

            // AC2. Inline and beside the field it names — a validation message
            // in a toast is gone before the user has read which field it meant.
            if let failing {
                Text(verbatim: failing.reason)
                    .font(AppFonts.footnote)
                    .foregroundStyle(AppColors.warning)
                    .fixedSize(horizontal: false, vertical: true)
                    .shakeOnError(token: shakeToken, reduceMotion: reduceMotion)
            }
        }
        .padding(Spacing.l)
        .frame(maxWidth: .infinity, alignment: .leading)
        .surfaceTier(.raised)
        .overlay {
            // ERR-VAL-001's border, over the tier's own hairline.
            if failing != nil {
                RoundedRectangle(cornerRadius: AppTheme.Radius.card)
                    .strokeBorder(AppColors.warning, lineWidth: AppTheme.hairline)
            }
        }
    }

    // MARK: - Toolbar

    @ToolbarContentBuilder
    private var toolbar: some ToolbarContent {
        ToolbarItem(placement: .cancellationAction) {
            Button(String(localized: "rule_editor.cancel")) { attemptDismiss() }
                .tint(AppColors.glass)
        }
        ToolbarItem(placement: .confirmationAction) {
            Button(String(localized: "rule_editor.save")) {
                Task { await attemptSave() }
            }
            .tint(AppColors.glass)
            .disabled(viewModel?.isEditable != true)
        }
    }

    /// AC3: only a DIRTY draft prompts. Asking "discard changes?" of a user who
    /// changed nothing trains them to dismiss the dialog without reading it,
    /// which is how the one that mattered gets dismissed too.
    private func attemptDismiss() {
        if viewModel?.isDirty == true {
            showsDiscardDialog = true
        } else {
            dismiss()
        }
    }

    private func attemptSave() async {
        guard let viewModel else { return }
        if await viewModel.save() {
            HapticFeedback.notification(.success)
            onSaved()
            dismiss()
        } else {
            // AC2: shake + error haptic, and stay put. Dismissing on a failed
            // save would discard the user's work while looking like a success.
            HapticFeedback.notification(.error)
            shakeToken += 1
        }
    }

    private func start(force: Bool = false) async {
        if force || viewModel == nil {
            viewModel = deps.makeRuleEditorViewModel(spotId: spotId)
        }
        await viewModel?.load()
    }
}
