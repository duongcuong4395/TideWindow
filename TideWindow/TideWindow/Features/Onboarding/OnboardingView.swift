//
//  OnboardingView.swift
//  TideWindow
//
//  E01-F01 AC11 · §12.3 flow 1 · §22.
//
//  "`.fullScreenCover`. Cannot swipe to dismiss; the only exit is completing
//  step 3 or 'Skip for now' on step 1, which lands on an empty Windows tab."
//
//  It WRAPS `AddSpotView` rather than reimplementing it. Onboarding's three
//  steps are literally the add-spot flow — place the pin, confirm the station,
//  choose a preset — and §22's own note says the progress indicator exists
//  "because the user needs to know the setup is short, not to create momentum".
//  A parallel three-step flow would be a second place for R-1.1.1, R-1.2.1 and
//  the AC4 double-tap guard to drift.
//

import SwiftUI

struct OnboardingView: View {
    @Environment(AppDependencies.self) private var deps
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    /// Called when the user finishes step 3 OR skips. The caller sets
    /// `hasCompletedOnboarding`, which is also what releases any deep link
    /// queued during onboarding (AC11).
    let onFinish: () -> Void

    @State private var hasStarted = false

    var body: some View {
        Group {
            if hasStarted {
                AddSpotView(
                    viewModel: deps.makeAddSpotViewModel(),
                    initialCoordinate: nil,
                    onSaved: { _ in onFinish() },
                    // A free user cannot hit the spot cap on their FIRST spot,
                    // so this is unreachable here — but wiring it to `onFinish`
                    // rather than leaving it empty means a future change cannot
                    // strand the user inside a cover with no exit.
                    onPaywall: { _ in onFinish() }
                )
            } else {
                welcome
            }
        }
        // §12.3 flow 1: "Cannot swipe to dismiss." The only exits are the two
        // the flow provides.
        .interactiveDismissDisabled(true)
    }

    /// One screen before the map, and deliberately short.
    ///
    /// §22 measures onboarding completion at >80%, and every extra screen costs
    /// some of that. This one exists only because dropping a user straight onto
    /// a map with a pin and no explanation does not say what the app will DO
    /// with the place they pick.
    private var welcome: some View {
        // ScrollView with the two exits PINNED. §12.3 makes this cover
        // undismissable by swipe, so the exits are the only way out — and the
        // first AX5 capture had the headline overlapping the status bar, the
        // CTA truncated AND clipped at the bottom, and "Skip for now" entirely
        // off-screen. A first-launch cover that cannot be dismissed and whose
        // only exits are unreachable is a trap, not a layout bug.
        ScrollView {
            // Not amber, though a sun might be: the CTA is the one amber thing.
            horizon
            VStack(alignment: .leading, spacing: Spacing.l) {
                Text("onboarding.welcome.headline")
                    .font(AppFonts.title2)
                    .foregroundStyle(AppColors.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)

                Text("onboarding.welcome.body")
                    .font(AppFonts.body)
                    .foregroundStyle(AppColors.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(Spacing.l)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            VStack(spacing: Spacing.s) {
                Button(String(localized: "onboarding.start")) {
                    HapticFeedback.impact(.light)
                    withAnimation(
                        AppMotion.respecting(AppMotion.screenEnter, reduceMotion: reduceMotion)
                    ) {
                        hasStarted = true
                    }
                }
                .buttonStyle(PrimaryButtonStyle(reduceMotion: reduceMotion))

                // §12.3: "Skip for now" is available on step 1 and lands on an
                // empty Windows tab. Not hidden and not styled as a mistake — a
                // user who wants to look around first is not doing it wrong,
                // and the Spots tab's empty state (AC1) is waiting for them.
                Button(String(localized: "onboarding.skip"), action: onFinish)
                    .font(AppFonts.body)
                    .foregroundStyle(AppColors.textSecondary)
                    .frame(maxWidth: .infinity)
            }
            .padding(Spacing.l)
            .background(AppColors.deep)
        }
        .background(AppColors.deep)
        .onDeepWater()
    }

    /// The sea at low sun. The text below it is under water.
    private var horizon: some View {
        ZStack(alignment: .bottom) {
            Circle()
                .fill(AppColors.sand)
                .frame(width: 132, height: 132)
                .padding(.bottom, 52)
            WaveShape(amplitude: 6, wavelength: 170, phase: 0.3)
                .fill(AppColors.mid)
                .frame(height: 104)
            WaveShape(amplitude: 7, wavelength: 140, phase: 0.75)
                .fill(AppColors.primary)
                .frame(height: 68)
            WaveShape(amplitude: 6, wavelength: 120)
                .fill(AppColors.deep)
                .frame(height: 34)
        }
        .frame(maxWidth: .infinity)
        // Large text needs the room more than the picture does.
        .frame(height: dynamicTypeSize.isAccessibilitySize ? 120 : 260, alignment: .bottom)
        .environment(\.colorScheme, .light)
        // The sky, reaching up past the status bar and past a pull down.
        .background { AppColors.shallow.padding(.top, -1000) }
        .accessibilityHidden(true)
    }
}
