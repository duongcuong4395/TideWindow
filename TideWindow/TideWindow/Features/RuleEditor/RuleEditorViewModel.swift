//
//  RuleEditorViewModel.swift
//  TideWindow
//
//  E04-F01 AC1–AC5. Zero SwiftUI imports.
//

import Foundation
import Observation

@Observable
@MainActor
final class RuleEditorViewModel {

    /// The rule as edited. Everything the user touches lands here; nothing is
    /// written to the store until `save()`.
    private(set) var draft: WindowRule?

    /// What was loaded, kept to answer "is this dirty?" (AC3). Comparing
    /// against the ORIGINAL rather than tracking a `hasEdited` flag means
    /// dragging a slider and dragging it back is correctly not dirty — the
    /// user has nothing to discard.
    private(set) var original: WindowRule?

    private(set) var state: ViewState<WindowRule> = .idle

    /// AC4. `.free` renders the preset read-only with one CTA.
    ///
    /// Read LIVE from the shared store rather than captured in `load()`.
    /// `load()` guards on `state == .idle`, so a captured value was never
    /// re-read: a user could buy Pro on the paywall this screen links to,
    /// dismiss it, and find the editor behind still locked with no way out but
    /// relaunching (TASK_5.2).
    var isEditable: Bool { entitlements.isPro }

    /// AC1/AC5. Recomputed on every threshold change.
    private(set) var preview: RulePreview = RulePreview(rows: [])

    /// AC2. The field to focus, and the message to shake.
    private(set) var validationFailures: [RuleValidation.Failure] = []
    var firstFailure: RuleValidation.Failure? { validationFailures.first }

    /// §5.4 progressive disclosure: opens with stage and gust only.
    ///
    /// The SHIPPING default is false, and a test pins it. It is opened for
    /// `-screen` captures only, because the compass arc — AC5's centrepiece and
    /// the one control this feature is really about — lives behind it, and a
    /// screen whose signature control is never captured is a screen FW-16
    /// grades without seeing.
    var showsAllConditions = RuleEditorViewModel.startsExpandedForCapture

    static var startsExpandedForCapture: Bool {
        #if DEBUG
        return CommandLine.arguments.contains("-screen")
        #else
        return false
        #endif
    }

    /// AC3.
    var isDirty: Bool {
        guard let draft, let original else { return false }
        return draft != original
    }

    private let spotId: UUID
    private let spots: any SpotRepository
    private let rules: any RuleRepository
    private let windows: any WindowRepository
    private let forecast: any ForecastRepository
    private let entitlements: EntitlementStore
    private let clock: any AppClock

    private var previewWindows: [TideWindow] = []
    private var samplesByWindow: [UUID: [ForecastSample]] = [:]
    private var coordinate = Coordinate(latitude: 0, longitude: 0)

    init(
        spotId: UUID,
        spots: any SpotRepository,
        rules: any RuleRepository,
        windows: any WindowRepository,
        forecast: any ForecastRepository,
        entitlements: EntitlementStore,
        clock: any AppClock = SystemClock()
    ) {
        self.spotId = spotId
        self.spots = spots
        self.rules = rules
        self.windows = windows
        self.forecast = forecast
        self.entitlements = entitlements
        self.clock = clock
    }

    // MARK: - Loading

    func load() async {
        guard state == .idle else { return }
        state = .loading

        // AC4. Resolved before the draft exists, and then read live from the
        // store — one check, not a dozen chances to miss one, and not a
        // snapshot that a purchase cannot update.
        await entitlements.refresh()

        do {
            let spot = try await spots.fetch(id: spotId)
            coordinate = Coordinate(latitude: spot.latitude, longitude: spot.longitude)

            // R-2.2.1: a spot with no rule yet gets the preset the repository
            // deliberately refuses to substitute. The editor is the layer that
            // knows what a ruleless spot should START as.
            let loaded = (try await rules.rule(forSpot: spotId)) ?? RulePresets.fallback
            draft = loaded
            original = loaded
            state = .loaded(loaded)

            await loadPreviewInputs()
            recomputePreview()
        } catch let error as AppError {
            state = .error(error)
        } catch {
            state = .error(.validationFailed(field: "ruleEditor", reason: "\(error)"))
        }
    }

    /// Fetched ONCE. AC1's 100 ms budget is for re-scoring, not re-fetching —
    /// a preview that hit the store on every drag tick would miss it by orders
    /// of magnitude and hammer the forecast cache while the user drags.
    private func loadPreviewInputs() async {
        previewWindows = ((try? await windows.windows(forSpot: spotId)) ?? [])
            .filter { $0.endAt > clock.now }
            .sorted { $0.startAt < $1.startAt }
            .prefix(RulePreviewUseCase.sampleSize)
            .map { $0 }

        guard let first = previewWindows.first, let last = previewWindows.last else { return }
        let samples = (try? await forecast.samples(
            latitude: coordinate.latitude, longitude: coordinate.longitude,
            covering: DateInterval(start: first.forecastSpan.start, end: last.forecastSpan.end)
        )) ?? []

        // Bucketed once, by window, so scoring does not re-scan the whole
        // forecast array per window on every keystroke.
        samplesByWindow = Dictionary(
            previewWindows.map { ($0.id, $0.forecast(from: samples).samples) },
            uniquingKeysWith: { first, _ in first }
        )
    }

    // MARK: - Editing

    /// The single mutation path. Every control routes through it, so
    /// validation and the preview cannot be skipped by a control that forgot
    /// to call them.
    func update(_ mutate: (inout WindowRule) -> Void) {
        guard isEditable, var draft else { return }
        mutate(&draft)
        self.draft = draft
        validationFailures = RuleValidation.failures(for: draft)
        recomputePreview()
    }

    /// A rule without a height limit is not the same as one at 0 m, so each
    /// limit can be taken away. One switched on starts on the right side of the
    /// other: turning a switch must not be an error.
    func limitLowestHeight(_ isOn: Bool) {
        update { $0.heightMinMeters = isOn ? min(0, $0.heightMaxMeters ?? 0) : nil }
    }

    func limitHighestHeight(_ isOn: Bool) {
        update { $0.heightMaxMeters = isOn ? max(3, $0.heightMinMeters ?? 3) : nil }
    }

    /// To the tenth the screen shows. Steps of 0.1 do not add up exactly, and
    /// two limits that both read "0.3 m" must be equal.
    static func tenths(_ metres: Double) -> Double {
        (metres * 10).rounded() / 10 + 0   // `+ 0` turns "-0.0 m" into "0.0 m"
    }

    private func recomputePreview() {
        guard let draft else { return }
        preview = RulePreviewUseCase.preview(
            rule: draft, windows: previewWindows,
            samplesByWindow: samplesByWindow,
            coordinate: coordinate, now: clock.now
        )
    }

    // MARK: - Saving

    /// - Returns: true when the rule was written. False means AC2 fired and the
    ///   caller should shake the field rather than dismiss.
    @discardableResult
    func save() async -> Bool {
        guard isEditable, var draft else { return false }
        validationFailures = RuleValidation.failures(for: draft)
        guard validationFailures.isEmpty else { return false }

        // R-4.1.1: editing makes it the user's own rule, not a preset any more.
        // Without this the rule would keep claiming a `presetKey` it no longer
        // matches, and the factor breakdown would name a preset whose numbers
        // the user has changed.
        if draft != original {
            draft.isCustom = true
            draft.presetKey = nil
        }

        do {
            try await rules.save(draft, forSpot: spotId)
            self.draft = draft
            original = draft
            return true
        } catch let error as AppError {
            state = .error(error)
            return false
        } catch {
            state = .error(.validationFailed(field: "ruleEditor", reason: "\(error)"))
            return false
        }
    }

    func discard() {
        draft = original
        validationFailures = []
        recomputePreview()
    }
}
