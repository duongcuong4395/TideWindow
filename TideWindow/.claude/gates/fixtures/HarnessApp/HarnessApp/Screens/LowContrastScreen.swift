import SwiftUI

/// PLANTED DEFECT — audit type `.contrast`.
///
/// `HarnessPalette.insufficientText` (#818181) on `pageBackground` (#FFFFFF)
/// measures ≈3.90:1. WCAG AA requires 4.5:1 for normal text, so this fails.
///
/// Note which gate this does and does not exercise. `scripts/contrast-check.sh`
/// reads the PRD's Section 0.3 palette, not Swift source, so it cannot see this
/// screen at all — it checks the contract, on paper, before anything renders.
/// This screen covers the other half: the ratio as actually composited, which
/// only a runtime audit can observe. Both halves are needed, and until now the
/// framework had only the paper one.
struct LowContrastScreen: View {
    var body: some View {
        VStack(alignment: .leading, spacing: HarnessMetrics.stackSpacing) {
            Text("Low Contrast Screen")
                .font(.largeTitle.bold())
                .foregroundStyle(HarnessPalette.textPrimary)

            Text("This paragraph is rendered at roughly 3.9:1 against the page background, which is below the WCAG AA minimum of 4.5:1 for normal body text.")
                .font(.body)
                .foregroundStyle(HarnessPalette.insufficientText)
                .accessibilityIdentifier("InsufficientContrastText")

            Text("This paragraph sits at roughly 4.54:1 and clears the same threshold, so an audit that flags both is over-reporting.")
                .font(.body)
                .foregroundStyle(HarnessPalette.textSecondary)
                .accessibilityIdentifier("SufficientContrastText")

            Spacer()
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(HarnessPalette.pageBackground)
        .accessibilityIdentifier("LowContrastScreen")
    }
}
