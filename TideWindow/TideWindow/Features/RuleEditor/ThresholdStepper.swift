//
//  ThresholdStepper.swift
//  TideWindow
//
//  E04-F01. UI Spec: "[Threshold stepper] / ThresholdStepper / ±1 unit,
//  monospaced value / AppDuration.instant / impact(.light)".
//
//  Monospaced because the value changes under the user's thumb while they hold
//  the button. Proportional digits reflow on every step, so the number appears
//  to jitter sideways — on a control whose whole job is a precise number.
//

import SwiftUI

struct ThresholdStepper: View {
    let title: String
    let value: Double
    let format: String
    var step: Double = 1
    var range: ClosedRange<Double> = 0...100
    var isEnabled: Bool = true
    let onChange: (Double) -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        // The label-above-value switch this project has now hit on four
        // screens: at AX5 a label and a stepper cannot share a row.
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Spacing.xs))
            // `.center`, not `.firstTextBaseline`. A `Stepper` has no text
            // baseline to align to, so baseline alignment left the label
            // hanging above its own value with a visible gap between them —
            // it read as two separate rows. This is a control row, not a text
            // row. Seen in the first capture.
            : AnyLayout(HStackLayout(alignment: .center, spacing: Spacing.s))

        layout {
            Text(title)
                .font(AppFonts.body)
                .foregroundStyle(isEnabled ? AppColors.textPrimary : AppColors.textSecondary)
                .fixedSize(horizontal: false, vertical: true)

            if dynamicTypeSize.isAccessibilitySize == false { Spacer(minLength: Spacing.s) }

            HStack(spacing: Spacing.s) {
                Text(formatted)
                    .font(AppFonts.body.monospacedDigit())
                    .foregroundStyle(isEnabled ? AppColors.textPrimary : AppColors.textSecondary)
                    // "-2.0 m" broke before its unit.
                    .fixedSize()

                Stepper(
                    // The setter is a CLOSURE LITERAL, not `onChange` passed
                    // through. `Binding(get:set:)` now wants an
                    // `@isolated(any) @Sendable` setter, and handing it the
                    // stored property produced "converting non-Sendable
                    // function value … may introduce data races" — the only
                    // concurrency warning in the project (TASK_5.4).
                    //
                    // A literal formed inside this `@MainActor` body carries
                    // that isolation; annotating the property itself would be
                    // the more direct statement, but it crashes the Swift
                    // frontend (`report_size_overflow`) on this toolchain.
                    value: Binding(get: { value }, set: { onChange($0) }),
                    in: range, step: step
                ) {
                    EmptyView()
                }
                .labelsHidden()
                .disabled(isEnabled == false)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityValue(Text(verbatim: spokenValue))
    }

    var spokenValue: String { SpokenWind.expand(formatted) }

    private var formatted: String {
        format.contains("%d")
            ? String(format: format, Int(value.rounded()))
            : String(format: format, value)
    }
}
