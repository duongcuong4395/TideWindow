import SwiftUI

/// PLANTED DEFECT — audit type `.sufficientElementDescription`.
///
/// This screen carries TWO controls on purpose, because measuring them proved
/// that FW-6's two halves disagree, and the disagreement is the finding:
///
///  • `UndescribedShapeButton` — a Button whose label is a drawn shape. It has
///    no accessible description at runtime, so the **audit flags it**. The
///    static grep in `ci-checks.sh` cannot see it at all: that check keys off
///    SF Symbol construction, and there is no symbol here.
///
///  • `DerivedLabelIconButton` — a Button whose label is a bare SF Symbol. The
///    **static grep flags it** (a symbol inside an interactive element with no
///    labelling call within eight lines). The audit does *not*, because iOS
///    derives a description from the symbol name. Measured on iOS 26.2:
///    `.sufficientElementDescription` returns no issue for it.
///
/// NOTE — the prose above deliberately avoids writing the SF Symbol
/// initialiser out in full. The static check's window scan reads raw lines and
/// has no comment filter, so a doc comment that merely *names* the pattern is
/// counted as a violation. The token greps in the same script route through
/// `fw11_filter`, which skips comment-only lines; this one does not. That
/// asymmetry is a real defect in `ci-checks.sh`, recorded in this fixture's
/// README, and the wording here keeps the expected counts exact until it is
/// fixed.
///
/// So the grep both under-reports (misses the first) and over-reports (flags
/// the second). That is the concrete case for `improve2.md` F-07 — pattern
/// matching cannot observe the failure mode FW-6 claims to cover — and this
/// screen is the evidence, not the argument.
///
/// The comment blocks separating the controls are load-bearing: the static
/// check window-scans eight lines either side of the symbol, and any
/// `Text(` / `Label(` / `accessibilityLabel` inside that window would suppress
/// the finding. Do not compress them.
struct UnlabelledIconScreen: View {
    @State private var count = 0

    var body: some View {
        VStack(spacing: HarnessMetrics.stackSpacing) {
            Button {
                count += 1
            } label: {
                Circle()
                    .fill(HarnessPalette.textPrimary)
                    .frame(width: HarnessMetrics.minimumTapTarget,
                           height: HarnessMetrics.minimumTapTarget)
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("UndescribedShapeButton")

            //
            // Separation. Everything above is invisible to the static check
            // (no SF Symbol); everything below is invisible to the runtime
            // audit (the symbol supplies a derived description). Keeping them
            // apart is what lets one screen demonstrate both directions of the
            // grep-versus-audit gap without either finding masking the other.
            //
            Button {
                count += 1
            } label: {
                Image(systemName: "star.fill") // DESIGN: fixture for the label grep, not a hero action
                    .imageScale(.large)
                    .frame(minWidth: HarnessMetrics.minimumTapTarget,
                           minHeight: HarnessMetrics.minimumTapTarget)
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("DerivedLabelIconButton")

            //
            // Separation again, for the same reason: the counter readout below
            // is a `Text(`, and the static check would treat it as the missing
            // label for the symbol above if it fell inside the eight-line
            // window. It must not.
            //
            Text("Tapped \(count) time(s)")
                .font(.headline)
                .foregroundStyle(HarnessPalette.textPrimary)

            Spacer()
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(HarnessPalette.pageBackground)
        .accessibilityIdentifier("UnlabelledIconScreen")
    }
}
