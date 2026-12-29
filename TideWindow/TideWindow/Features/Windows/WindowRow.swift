//
//  WindowRow.swift
//  TideWindow
//
//  One row of the ledger. The vocabulary decided this shape against rendered
//  pixels at Phase 3.5, so the constraints below are not preferences:
//
//    · Tier 0. A ranked list is an unbroken flow, not a stack of containers —
//      when every row is a card, "elevated" carries no information (R-1).
//    · Score is LENGTH on a shared horizontal track that starts at the same x on
//      every row, so two rows compare without an axis being drawn. The track is
//      2pt; vertical gauges under 8pt are forbidden because a 4pt × 52pt one
//      rendered 82 and 74 as visually identical (R-2).
//    · Emphasis is weight and position, never hue.
//    · A rationale gets TWO lines, never one — truncating it deletes the
//      staleness evidence the row's own confidence marker refers to (R-7).
//    · Every timestamp is absolute (R-5).
//

import SwiftUI

struct WindowRow: View {
    let ranked: RankedWindow
    /// Position 1 in the ranked list. It is what earns the accent — see
    /// `trackColor`.
    let isFirst: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var trackFraction: Double = 0

    private var window: TideWindow { ranked.window }
    private var isGo: Bool { window.verdict == .go }

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.s) {
            header
            track
            rationale
        }
        .padding(.vertical, Spacing.m)
        .frame(minHeight: AppTheme.rowHeight, alignment: .top)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilityLabel)
        .accessibilityValue(accessibilityValue)
        .accessibilityHint(String(localized: "windows.row.hint"))
        .onAppear { fillTrack() }
        // A refresh replaces the saved list in place, so the row never reappears.
        .onChange(of: window.score) { fillTrack() }
    }

    // MARK: - Header

    /// Side by side at normal sizes; stacked at accessibility sizes.
    ///
    /// Not a nicety. At AX5 the horizontal layout truncated the time range to
    /// "09:42–…", deleting the END of the window — and a window IS a span, so
    /// that is half the answer gone for exactly the users §19 is written for.
    /// The spot name truncated too, but a name is recoverable from context and
    /// an end time is not.
    ///
    /// `AnyLayout` rather than two branches returning different view trees: the
    /// row keeps its identity across the switch, so a Dynamic Type change
    /// re-lays-out instead of tearing down and re-animating every row.
    private var header: some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Spacing.xs))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: Spacing.s))

        return layout {
            if window.status == .armed || window.status == .running {
                // R-2.3.1's pinned-window marker. A glyph, not a colour: the
                // accent budget belongs to the Window Band, and a second
                // accent-filled mass competes with it.
                Image(systemName: "bolt.horizontal.fill")
                    .font(AppFonts.caption)
                    .foregroundStyle(AppColors.accent)
                    // NOT hidden. This glyph is the ONLY thing distinguishing
                    // an armed window from any other row, and hiding it left a
                    // VoiceOver user with no way to tell which window they had
                    // committed to. A decorative symbol may be hidden; a
                    // load-bearing one must be labelled.
                    .accessibilityLabel(Text("windows.armed.marker"))
            }

            Text(ranked.spotName)
                .font(isGo ? AppFonts.headline : AppFonts.subheadline)
                .foregroundStyle(isGo ? AppColors.textPrimary : AppColors.textSecondary)
                .lineLimit(dynamicTypeSize.isAccessibilitySize ? 2 : 1)
                .fixedSize(horizontal: false, vertical: true)

            if dynamicTypeSize.isAccessibilitySize == false {
                Spacer(minLength: Spacing.s)
            }

            if window.confidence != .full {
                PartialBadge(confidence: window.confidence)
            }

            Text(timeRange)
                // Monospaced because these sit in a column and are read down it;
                // proportional digits make the column ragged.
                .font(AppFonts.numeric(isGo ? Font.subheadline : Font.footnote))
                .foregroundStyle(AppColors.textSecondary)
                // No lineLimit at accessibility sizes: truncation here is what
                // AX5 exposed, and a wrapped time range is readable where a
                // truncated one is not.
                .lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 1)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    // MARK: - Track

    /// The shared horizontal track. `.leading` alignment in a full-width frame
    /// is what makes every row start at the same x — the property the whole
    /// comparison rests on.
    private var track: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(AppColors.border)
                Capsule()
                    .fill(trackColor)
                    .frame(width: proxy.size.width * trackFraction)
            }
        }
        .frame(height: AppTheme.scoreTrackHeight)
        .accessibilityHidden(true)
    }

    /// Accent belongs to the TOP ROW ONLY.
    ///
    /// `ux-behavior.md` §15.4 makes the top row dominant "because it is the only
    /// row whose score bar is filled in `colorAccent`", and the vocabulary's
    /// single-emphasis rule says the same thing from the other side: accent
    /// marks one thing per screen. Filling every `.go` row put three amber
    /// tracks on one render — each legal on its own, and together they spent the
    /// emphasis that makes the answer findable in under ten seconds.
    ///
    /// A second `.go` window is still a `.go`: it keeps `.headline` Semibold and
    /// its own track length. It just is not THE answer, and the screen says so.
    private var trackColor: Color {
        if isFirst && window.verdict == .go { return AppColors.accent }
        switch window.verdict {
        case .go, .marginal: return AppColors.textSecondary
        case .skip:          return AppColors.textSecondary.opacity(0.3)
        }
    }

    /// AC7: with reduce motion on, the bar is SET to its final width instantly.
    ///
    /// Deliberately not `AppMotion.respecting(_:reduceMotion:)`, which is the
    /// standing rule elsewhere in this app. That helper substitutes an
    /// `easeInOut` at `AppDuration.fast` — still a fill animation, only a
    /// shorter one — and both AC7 and §14's named fallback for `verdictReveal`
    /// say "bar set to final width instantly, no fill animation". A generic
    /// fallback that contradicts the token's own specified fallback is the
    /// wrong kind of consistency.
    private func fillTrack() {
        let target = Double(window.score) / 100
        if reduceMotion {
            trackFraction = target
        } else {
            withAnimation(AppMotion.verdictReveal) { trackFraction = target }
        }
    }

    // MARK: - Rationale

    private var rationale: some View {
        Text(window.rationale)
            .font(AppFonts.footnote)
            .foregroundStyle(AppColors.textSecondary)
            // TWO lines. R-7: a single line truncated away "— data from 05:12",
            // deleting the exact staleness evidence the confidence badge on this
            // same row points at.
            .lineLimit(2)
            .fixedSize(horizontal: false, vertical: true)
    }

    // MARK: - Formatting

    /// Absolute, and in the STATION's zone — the window is at the coast, not
    /// wherever the phone happens to be.
    private var timeRange: String {
        var formatter = Date.FormatStyle.dateTime.hour().minute()
        formatter.timeZone = ranked.timeZone
        return "\(window.startAt.formatted(formatter))–\(window.endAt.formatted(formatter))"
    }

    // MARK: - Accessibility

    /// VoiceOver reads the verdict and the score as words, because the visual
    /// encoding — length on a track — has no audible equivalent. A row that
    /// reads only "Cove B, 4:10 PM to 6:40 PM" would hide the answer.
    private var accessibilityLabel: String {
        "\(ranked.spotName), \(window.verdict.localizedDescription)"
    }

    var accessibilityValue: String {
        String(
            format: String(localized: "windows.row.a11y_value"),
            window.score, timeRange, SpokenWind.expand(window.rationale)
        )
    }
}

/// The partial-data marker: `colorWarning` OUTLINE, `.caption`. Outline rather
/// than fill because a filled warning chip on every row of an offline list would
/// read as an error state — and R-2.2.3 scoring is a degraded answer, not a
/// failure.
struct PartialBadge: View {
    let confidence: WindowConfidence

    var body: some View {
        Text(title)
            .font(AppFonts.caption)
            .foregroundStyle(AppColors.warning)
            .padding(.horizontal, Spacing.s)
            .padding(.vertical, Spacing.xs)
            .overlay(
                Capsule().stroke(AppColors.warning, lineWidth: AppTheme.hairline)
            )
            .accessibilityLabel(title)
    }

    private var title: String {
        switch confidence {
        case .tideOnly:  return String(localized: "windows.partial.badge")
        case .estimated: return String(localized: "windows.estimated.badge")
        case .stale:     return String(localized: "windows.stale.badge")
        // R-2.5.2: past 12 h the verdict is re-capped, so the badge says more
        // than "stale" — the user is looking at a downgraded verdict and is
        // entitled to know the downgrade came from the DATA'S AGE, not from
        // the conditions.
        case .veryStale: return String(localized: "windows.very_stale.badge")
        case .full:      return ""
        }
    }
}
