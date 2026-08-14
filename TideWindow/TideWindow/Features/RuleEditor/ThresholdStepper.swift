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

                Stepper(
                    value: Binding(get: { value }, set: onChange),
                    in: range, step: step
                ) {
                    EmptyView()
                }
                .labelsHidden()
                .disabled(isEnabled == false)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityValue(Text(verbatim: formatted))
    }

    private var formatted: String {
        format.contains("%d")
            ? String(format: format, Int(value.rounded()))
            : String(format: format, value)
    }
}
