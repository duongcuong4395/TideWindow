//
//  OutcomePromptView.swift
//  TideWindow
//
//  E02-F02 AC9 · §13.1 "[Outcome prompt] / `.sheet(.medium)` / 3 options +
//  Skip / `AppSpring.modal` / `impact(.light)`".
//
//  The vocabulary's sheet rule applies: a sheet sizes to its content and stays
//  TOP-ALIGNED. Content does not stretch to fill a detent.
//
//  Deliberately dismissible by drag with no confirmation — AC9 says so, and §22
//  explains why: this is an optional low-stakes question the user never asked to
//  be asked. A "Discard your answer?" dialog on it would be user-hostile.
//

import SwiftUI

struct OutcomePromptView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.dismiss) private var dismiss

    @State var viewModel: OutcomeViewModel
    let onWorseThanScored: (UUID) -> Void

    var body: some View {
        // A ScrollView, not a bare VStack. At AX5 the fixed layout pushed the
        // title "How was it?" — the screen's entire question — off the top of a
        // medium detent, and clipped "Skip" off the bottom. Content that cannot
        // be reached is worse than content that is small.
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.l) {
                header
                choices
                actions
            }
            .padding(Spacing.l)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        // §13.1 specifies a medium detent; the vocabulary says a sheet sizes to
        // its content. `.large` is offered ALONGSIDE it so an accessibility-size
        // user can drag the sheet up rather than scroll a taller question inside
        // a half-height box.
        //
        // It is offered, not auto-selected. A previous revision here set the
        // detent to `.large` from `.onAppear` when the type size was an
        // accessibility size — and the AX5 render showed it plainly still at
        // medium. Rather than keep a comment describing behaviour the pixels
        // contradict, the auto-selection is gone: the ScrollView above is what
        // actually guarantees nothing is unreachable, and that IS visible in the
        // render.
        .adaptiveDetents([.medium, .large], dynamicTypeSize: dynamicTypeSize)
        .background(AppColors.background)
        .presentationDragIndicator(.visible)
        // NOT .interactiveDismissDisabled. AC9 requires the drag to dismiss
        // WITHOUT writing, and the ViewModel records only that the window was
        // asked about so the prompt does not reappear.
        .task { await viewModel.load() }
        .onDisappear {
            Task { await viewModel.dismissWithoutSubmitting() }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            HStack(alignment: .firstTextBaseline) {
                Text(String(localized: "outcome.title"))
                    .font(AppFonts.headline)
                    .foregroundStyle(AppColors.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                Spacer(minLength: Spacing.s)
                // Up here because below Save the medium sheet cuts it off.
                Button(String(localized: "outcome.skip")) { dismiss() }
                    .font(AppFonts.footnote)
                    .foregroundStyle(AppColors.textPrimary)
                    .frame(minWidth: AppTheme.minimumTapTarget, minHeight: AppTheme.minimumTapTarget)
                    .contentShape(.rect)
                    .buttonStyle(.plain)
            }
            details
        }
    }

    private var details: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            if let timeSpan = viewModel.timeSpan {
                Text(verbatim: [viewModel.spotName, timeSpan].compactMap(\.self).joined(separator: " · "))
                    .font(AppFonts.subheadline)
                    .foregroundStyle(AppColors.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if let score = viewModel.scoreAtArm {
                Text(String(format: String(localized: "outcome.scored"), score))
                    .font(AppFonts.subheadline)
                    .foregroundStyle(AppColors.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Text(String(localized: "outcome.subtitle"))
                .font(AppFonts.footnote)
                .foregroundStyle(AppColors.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .combine)
    }

    private var choices: some View {
        VStack(spacing: 0) {
            ForEach(OutcomeViewModel.Choice.allCases, id: \.self) { choice in
                Button {
                    HapticFeedback.selection()
                    viewModel.selection = choice
                } label: {
                    HStack(alignment: .firstTextBaseline) {
                        Text(title(for: choice))
                            .font(AppFonts.body)
                            .foregroundStyle(AppColors.textPrimary)
                            .multilineTextAlignment(.leading)
                            // WRAPS. At AX5 these truncated to "Better than
                            // sc…", "About as scor…", "Worse than s…" — the
                            // user could not read what they were choosing
                            // between, on a four-option question.
                            .fixedSize(horizontal: false, vertical: true)
                        Spacer(minLength: Spacing.s)
                        // A checkmark, not a colour: selection must survive
                        // Increase Contrast and colour-blind vision (AP-01).
                        Image(systemName: viewModel.selection == choice
                              ? "checkmark.circle.fill" : "circle")
                            .foregroundStyle(viewModel.selection == choice
                                             ? AppColors.accent : AppColors.border)
                    }
                    .frame(minHeight: AppTheme.minimumTapTarget)
                    .padding(.vertical, Spacing.xs)
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(
                    viewModel.selection == choice ? [.isButton, .isSelected] : .isButton
                )
            }
        }
        .animation(
            AppMotion.respecting(AppMotion.buttonPress, reduceMotion: reduceMotion),
            value: viewModel.selection
        )
    }

    private var actions: some View {
        Button(String(localized: "outcome.submit")) {
            Task {
                let worse = await viewModel.submit()
                HapticFeedback.notification(.success)
                // The rule takes this sheet's place: dismissing it as well
                // would close the one that is about to open.
                if worse, let spotId = viewModel.spotId {
                    onWorseThanScored(spotId)
                } else {
                    dismiss()
                }
            }
        }
        .buttonStyle(PrimaryButtonStyle(reduceMotion: reduceMotion))
        .disabled(viewModel.selection == nil)
    }

    private func title(for choice: OutcomeViewModel.Choice) -> String {
        switch choice {
        case .betterThanScored: return String(localized: "outcome.better")
        case .asScored:         return String(localized: "outcome.as_scored")
        case .worseThanScored:  return String(localized: "outcome.worse")
        case .didNotGo:         return String(localized: "outcome.did_not_go")
        }
    }
}
