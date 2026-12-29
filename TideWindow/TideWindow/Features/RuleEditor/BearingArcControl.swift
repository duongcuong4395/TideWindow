//
//  BearingArcControl.swift
//  TideWindow
//
//  E04-F01 AC5 · AC6. UI Spec: "[Compass arc] / BearingArcControl / drag centre
//  + pinch width / AppSpring.card / impact(.light) at each 5° detent".
//
//  AC5 forbids a numeric bearing text field, and the reason is §5.6: a user
//  who knows "it works when it's offshore" does not know that offshore is 290°.
//  They know where the sea is. A dial lets them point at it.
//
//  AC6: the DIAL DOES NOT MIRROR under RTL. A bearing is geographic — north is
//  north in every locale, and mirroring the compass would silently turn a NW
//  preference into NE. The labels around it mirror; the dial does not.
//

import SwiftUI

struct BearingArcControl: View {
    /// `nil` means the rule expresses NO direction preference.
    ///
    /// Rendering nil as 0 drew a definite north preference on a rule that has
    /// none — the same defect the factor breakdown had twice, where an
    /// unconstrained height band read as a real threshold. A control that
    /// invents a constraint the user never set is worse than one that omits it.
    @Binding var bearingDegrees: Double?
    @Binding var arcWidthDegrees: Double
    var isEnabled: Bool = true

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var lastDetent: Int?

    private var hasPreference: Bool { bearingDegrees != nil }
    private var displayBearing: Double { bearingDegrees ?? 0 }

    /// The spec's detent. Also the haptic's cadence — a continuous drag with
    /// continuous haptics is noise, not feedback.
    private static let detent: Double = 5

    var body: some View {
        ZStack {
            dial
            arc
            needle
        }
        .frame(width: AppTheme.compassDiameter, height: AppTheme.compassDiameter)
        // AC6. `.leftToRight` is FIXED, not inherited: under an RTL locale the
        // whole screen mirrors, and a mirrored compass points a NW rule at NE.
        // The labels outside this view mirror normally.
        .environment(\.layoutDirection, .leftToRight)
        .contentShape(.circle)
        .gesture(isEnabled ? dragGesture : nil)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("rule_editor.section.direction"))
        // VoiceOver gets the number the sighted user is spared. A dial with no
        // spoken value is unusable without sight, and AC5 bans the numeric
        // field from the SCREEN, not from the accessibility tree.
        .accessibilityValue(Text(Self.spokenValue(bearingDegrees, arc: arcWidthDegrees)))
        .accessibilityAdjustableAction { direction in
            guard isEnabled else { return }
            bearingDegrees = Self.normalized(
                displayBearing + (direction == .increment ? Self.detent : -Self.detent)
            )
        }
    }

    private var dial: some View {
        Circle()
            .strokeBorder(AppColors.border, lineWidth: 1)
            .overlay {
                ForEach(Self.cardinals, id: \.degrees) { cardinal in
                    Text(cardinal.label)
                        .font(AppFonts.caption2)
                        .foregroundStyle(AppColors.textSecondary)
                        // Counter-rotated. Rotating the whole Text to POSITION
                        // it also rotates the glyph, which put E and W on their
                        // sides and S upside down — a compass whose own labels
                        // are unreadable. Position by rotation, then undo the
                        // rotation on the glyph.
                        .rotationEffect(.degrees(-cardinal.degrees))
                        // Clear of the ring band, not on it. At `Spacing.m` the
                        // labels sat under the arc, and once the arc is drawn
                        // in accent a cardinal underneath it is unreadable —
                        // on the control whose whole job is naming directions.
                        .offset(
                            y: -AppTheme.compassDiameter / 2
                                + AppTheme.compassArcWidth + Spacing.l
                        )
                        .rotationEffect(.degrees(cardinal.degrees))
                }
            }
    }

    /// The accepted range, drawn as an arc rather than stated as a number.
    private var arc: some View {
        Circle()
            // Inset by half the stroke width so the arc lands ON the dial ring.
            // `strokeBorder` (the dial) insets itself; `stroke` (this) centres
            // on the path, so without this the arc sat proud of the circle and
            // read as a detached hat rather than a band on the compass.
            .inset(by: AppTheme.compassArcWidth / 2)
            // No preference means the whole ring is acceptable, drawn faintly:
            // a full bright ring would claim the user had chosen "all
            // directions" when they have chosen nothing.
            .trim(from: 0, to: hasPreference ? min(arcWidthDegrees / 360, 1) : 1)
            .stroke(
                arcColor,
                style: StrokeStyle(lineWidth: AppTheme.compassArcWidth, lineCap: .round)
            )
            // -90 puts 0° at the top (north); the half-arc offset centres the
            // band on the bearing instead of starting it there.
            .rotationEffect(.degrees(displayBearing - 90 - arcWidthDegrees / 2))
            .animation(
                AppMotion.respecting(AppSpring.card, reduceMotion: reduceMotion),
                value: arcWidthDegrees
            )
    }

    /// Hidden entirely when there is no preference — a needle points AT
    /// something, and there is nothing to point at yet.
    @ViewBuilder
    private var needle: some View {
        if hasPreference {
            Rectangle()
                .fill(isEnabled ? AppColors.accent : AppColors.textSecondary)
                .frame(width: 1.5, height: AppTheme.compassDiameter / 2 - Spacing.l)
                .offset(y: -(AppTheme.compassDiameter / 4))
                .rotationEffect(.degrees(displayBearing))
        }
    }

    private var arcColor: Color {
        guard isEnabled else { return AppColors.textSecondary }
        return hasPreference ? AppColors.accent : AppColors.border
    }

    private var dragGesture: some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { value in
                let centre = AppTheme.compassDiameter / 2
                let dx = value.location.x - centre
                let dy = value.location.y - centre
                // atan2 with dy negated and dx first: screen y grows downward,
                // and compass bearings run clockwise from north.
                let radians = atan2(Double(dx), Double(-dy))
                let raw = Self.normalized(radians * 180 / Double.pi)
                let snapped = (raw / Self.detent).rounded() * Self.detent
                bearingDegrees = Self.normalized(snapped)

                let index = Int(snapped / Self.detent)
                if index != lastDetent {
                    lastDetent = index
                    HapticFeedback.impact(.light)
                }
            }
            .onEnded { _ in lastDetent = nil }
    }

    // MARK: - Pure helpers, so the geometry is testable without a gesture

    static func normalized(_ degrees: Double) -> Double {
        let wrapped = degrees.truncatingRemainder(dividingBy: 360)
        return wrapped < 0 ? wrapped + 360 : wrapped
    }

    static func spokenValue(_ bearing: Double?, arc: Double) -> String {
        guard let bearing else { return String(localized: "rule_editor.arc.a11y.any") }
        return String(
            format: String(localized: "rule_editor.arc.a11y.format"),
            SpokenWind.expand(WindowsViewModel.compass(bearing)), Int(arc.rounded())
        )
    }

    private static let cardinals: [(label: String, degrees: Double)] = [
        ("N", 0), ("E", 90), ("S", 180), ("W", 270),
    ]
}
