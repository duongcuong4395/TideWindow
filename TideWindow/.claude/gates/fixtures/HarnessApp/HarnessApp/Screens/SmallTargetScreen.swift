import SwiftUI

/// PLANTED DEFECTS — audit type `.hitRegion`, and FW-12 statically.
///
/// ── THE MEASURED BOUNDARY (iOS 26.2, Xcode 26.3) ────────────────────────────
/// This screen carries two undersized controls because measuring them showed
/// that the runtime audit and the 44pt HIG rule are **not the same check**:
///
/// | Control        | Rendered frame | `.hitRegion` audit | `ci-checks.sh` FW-12 |
/// |----------------|----------------|--------------------|----------------------|
/// | 30 × 30        | 30.0 × 30.0    | **no issue**       | **flags it**         |
/// | 12 × 12        | 14.0 × 14.0    | "Hit area is too small" | **flags it**    |
///
/// Apple's `.hitRegion` audit has a threshold well below 44pt. A 30pt control
/// — an ordinary, shippable HIG violation — passes it cleanly.
///
/// This matters for how FW-6 gets rebuilt. Both v27 proposals argue that
/// `performAccessibilityAudit` should replace the grep because pattern matching
/// "cannot detect a hit region too small". For tap targets specifically, the
/// opposite is true: the static 44pt scan catches what the audit misses, and
/// dropping it would lose coverage. The audit is additive here, not a
/// replacement.
///
/// Dimensions are written as **literals**, not named constants:
/// `ci-checks.sh --section tap-targets` scans `.frame(` lines for a numeric
/// `width:`/`height:` below 44 and checks a six-line window for a compensating
/// `minWidth:`/`minHeight:`/`contentShape(`. A named constant is invisible to
/// it, so the literal is what makes the static half provably able to fail.
struct SmallTargetScreen: View {
    @State private var taps = 0

    var body: some View {
        VStack(spacing: HarnessMetrics.stackSpacing) {
            Text("Small Target Screen")
                .font(.largeTitle.bold())
                .foregroundStyle(HarnessPalette.textPrimary)

            // Below the 44pt HIG minimum, above Apple's audit threshold.
            // Caught by the static gate only. `.plain` matters: a `.bordered`
            // style adds its own padding, so the shipped hit region would be
            // larger than the frame declares.
            Button {
                taps += 1
            } label: {
                Image(systemName: "plus")
                    .foregroundStyle(HarnessPalette.textPrimary)
                    .frame(width: 30, height: 30)
                    .background(HarnessPalette.pageBackground)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Increment the counter")

            // Below both thresholds. Caught by the static gate and the audit.
            Button {
                taps += 1
            } label: {
                Image(systemName: "minus")
                    .foregroundStyle(HarnessPalette.textPrimary)
                    .frame(width: 12, height: 12)
                    .background(HarnessPalette.pageBackground)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Decrement the counter")

            Text("Tapped \(taps) time(s)")
                .font(.headline)
                .foregroundStyle(HarnessPalette.textPrimary)

            Spacer()
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(HarnessPalette.pageBackground)
        .accessibilityIdentifier("SmallTargetScreen")
    }
}
