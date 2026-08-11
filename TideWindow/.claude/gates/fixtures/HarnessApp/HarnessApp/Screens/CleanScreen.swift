import SwiftUI

/// The control. Must pass `performAccessibilityAudit(for: .all)` with zero
/// issues, and must pass every grep section of `ci-checks.sh`.
///
/// If this screen ever starts failing, the finding is about the gate, not
/// about the screen — which is the only reason a control is worth shipping.
struct CleanScreen: View {
    @State private var isOn = false

    var body: some View {
        VStack(alignment: .leading, spacing: HarnessMetrics.stackSpacing) {
            Text("Clean Screen")
                .font(.largeTitle.bold())
                .foregroundStyle(HarnessPalette.adaptiveText)

            // `.adaptiveSecondaryText` (UIKit's own `.secondaryLabel`) is
            // NOT used here, and that is a finding rather than a preference:
            // on iOS 26.2 it returns "Contrast nearly passed" against
            // `.systemBackground`. `ux-hig-enforcement.md` UX-3 tells authors to
            // use semantic system colours, and one of the two most common ones
            // does not survive the audit this framework is about to adopt.
            Text("Labelled, sized and contrasted — in both appearances.")
                .font(.body)
                .foregroundStyle(HarnessPalette.adaptiveText)

            Button {
                isOn.toggle()
            } label: {
                Label("Toggle the state", systemImage: "power")
                    .frame(minWidth: HarnessMetrics.minimumTapTarget,
                           minHeight: HarnessMetrics.minimumTapTarget)
            }
            // The tint is explicit because the *system* accent colour did not
            // survive the audit: white label on the default blue reported
            // "Contrast nearly passed" on iOS 26.2. A control screen cannot
            // inherit a value the gate rejects.
            .buttonStyle(.borderedProminent) // DESIGN: accessibility control fixture, stock chrome is deliberate here
            .tint(HarnessPalette.textPrimary)

            Text(isOn ? "State: on" : "State: off")
                .font(.headline)
                .foregroundStyle(HarnessPalette.adaptiveText)

            Spacer()
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(HarnessPalette.adaptiveBackground)
        .accessibilityIdentifier("CleanScreen")
    }
}
