//
//  WindowRow.swift
//  TideWindow
//
//  One row of the ledger. The vocabulary decided this shape against rendered
//  pixels at Phase 3.5, so the constraints below are not preferences:
//
//    · A card on water. The best window is deep water and amber, the others
//      white: which one is the answer is seen before anything is read.
//    · Score is LENGTH on a shared horizontal track that starts at the same x on
//      every row, so two rows compare without an axis being drawn. The track is
//      5pt; vertical gauges under 8pt are forbidden because a 4pt × 52pt one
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
    var deviceTimeZone = TimeZone.autoupdatingCurrent

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var trackFraction: Double = 0

    private var window: TideWindow { ranked.window }
    private var isGo: Bool { window.verdict == .go }
    private var isAnswer: Bool { isFirst && isGo }

    var body: some View {
        // Drawn again when the window opens and when it ends: the list may be on
        // screen at that moment, with no refresh to do it. The date comes from
        // the schedule: with `.now` and no last date, "Open now" stayed on after
        // the end.
        TimelineView(.explicit([.distantPast, window.startAt, window.endAt, .distantFuture])) { context in
            card(now: context.date)
                .contentShape(.rect)
                .accessibilityElement(children: .combine)
                .accessibilityLabel(accessibilityLabel)
                .accessibilityValue(accessibilityValue(now: context.date))
                .accessibilityHint(String(localized: "windows.row.hint"))
        }
        .onAppear { fillTrack() }
        // A refresh replaces the saved list in place, so the row never reappears.
        .onChange(of: window.score) { fillTrack() }
    }

    // MARK: - Card

    @ViewBuilder
    private func card(now: Date) -> some View {
        if isAnswer {
            columns(now: now)
                .padding(.bottom, Spacing.s)
                .background(alignment: .bottom) {
                    WaveShape(amplitude: 4, wavelength: 110, phase: 0.2)
                        .fill(AppColors.shallow)
                        .frame(height: 22)
                }
                .background(AppColors.deep)
                .clipShape(.rect(cornerRadius: AppTheme.Radius.card))
                .onDeepWater()
        } else {
            columns(now: now).surfaceTier(.raised)
        }
    }

    private func columns(now: Date) -> some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Spacing.s))
            : AnyLayout(HStackLayout(alignment: .top, spacing: Spacing.m))

        return layout {
            ScoreGauge(score: window.score, level: trackFraction, isAnswer: isAnswer)
            VStack(alignment: .leading, spacing: Spacing.s) {
                header(now: now)
                track
                rationale
            }
        }
        .padding(Spacing.l)
        .frame(maxWidth: .infinity, minHeight: AppTheme.rowHeight, alignment: .topLeading)
    }

    // MARK: - Header

    /// The name over the time. Side by side, the gauge left the name so little
    /// room that "Bodega Head North Jetty" lost its end, and at AX5 the time
    /// range lost its own. A window is a span: both ends have to be there.
    private func header(now: Date) -> some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            HStack(alignment: .firstTextBaseline, spacing: Spacing.s) {
                if window.status == .armed || window.status == .running {
                    // R-2.3.1's pinned-window marker. NOT hidden: this glyph is
                    // the only thing distinguishing an armed window, and
                    // VoiceOver has to be able to say so.
                    Image(systemName: "bolt.horizontal.fill")
                        .font(AppFonts.caption)
                        .foregroundStyle(AppColors.accent)
                        .accessibilityLabel(Text("windows.armed.marker"))
                }

                Text(ranked.spotName)
                    .font(isGo ? AppFonts.headline : AppFonts.subheadline)
                    .foregroundStyle(AppColors.textPrimary)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)

                Spacer(minLength: 0)

                if window.confidence != .full, dynamicTypeSize.isAccessibilitySize == false {
                    PartialBadge(confidence: window.confidence)
                }
            }

            if window.confidence != .full, dynamicTypeSize.isAccessibilitySize {
                PartialBadge(confidence: window.confidence)
            }

            Text(when(now: now))
                // Monospaced because these sit in a column and are read down it;
                // proportional digits make the column ragged.
                .font(AppFonts.numeric(Font.subheadline))
                .foregroundStyle(isAnswer ? AppColors.textPrimary : AppColors.primary)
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
        if isAnswer { return AppColors.accent }
        switch window.verdict {
        case .go, .marginal: return AppColors.primary
        case .skip:          return AppColors.mid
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
        return ranked.timeZone.naming(
            "\(window.startAt.formatted(formatter))–\(window.endAt.formatted(formatter))",
            at: window.startAt, device: deviceTimeZone
        )
    }

    /// An open window can be used now, and a time range alone leaves the user to
    /// work that out.
    func when(now: Date) -> String {
        guard window.isOpen(at: now) else { return timeRange }
        return String(format: String(localized: "windows.open_now.format"), timeRange)
    }

    // MARK: - Accessibility

    /// VoiceOver reads the verdict and the score as words, because the visual
    /// encoding — length on a track — has no audible equivalent. A row that
    /// reads only "Cove B, 4:10 PM to 6:40 PM" would hide the answer.
    private var accessibilityLabel: String {
        "\(ranked.spotName), \(window.verdict.localizedDescription)"
    }

    func accessibilityValue(now: Date) -> String {
        String(
            format: String(localized: "windows.row.a11y_value"),
            window.score, when(now: now), SpokenWind.expand(window.rationale)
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
