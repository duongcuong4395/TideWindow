import SwiftUI

/// PLANTED DEFECT — audit type `.dynamicType`, and FW-6's Dynamic Type grep.
///
/// A hardcoded point size cannot scale, so the text stays put at AX5 while
/// everything around it grows. This is also the screen that makes
/// `ui-visual-capture.sh`'s four-render matrix meaningful: the `light-ax5` and
/// `dark-ax5` captures should visibly differ from their `-default` siblings
/// everywhere except this label.
///
/// The `.font(.system(size:))` call below carries no `// DESIGN:` sanction, so
/// `fw11_filter` lets it through as a real violation rather than an approved
/// exception. That is the intended state — do not annotate it.
struct FixedFontScreen: View {
    var body: some View {
        VStack(alignment: .leading, spacing: HarnessMetrics.stackSpacing) {
            Text("Fixed Font Screen")
                .font(.largeTitle.bold())
                .foregroundStyle(HarnessPalette.textPrimary)

            Text("This label is pinned to 34pt and will not scale.")
                .font(.system(size: 34))
                .foregroundStyle(HarnessPalette.textPrimary)
                .accessibilityIdentifier("FixedSizeText")

            Text("This label uses a semantic style and scales with Dynamic Type.")
                .font(.body)
                .foregroundStyle(HarnessPalette.textSecondary)
                .accessibilityIdentifier("ScalableText")

            Spacer()
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(HarnessPalette.pageBackground)
        .accessibilityIdentifier("FixedFontScreen")
    }
}
