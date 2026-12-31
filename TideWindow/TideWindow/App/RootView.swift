//
//  RootView.swift
//  TideWindow
//
//  Phase 3 scaffold root. The real three-tab shell (Windows / Spots / Settings,
//  PRD §17.2) is built in Phase 4; this exists so the app entry has a root to
//  mount and so the navigation container is exercised from Phase 3 onward.
//

import SwiftUI

struct RootView: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.scenePhase) private var scenePhase
    @Environment(AppDependencies.self) private var dependencies
    @State private var router = AppRouter()
    @State private var queuedDeepLink: AppRoute?

    /// Persisted so a link arriving on a first-ever cold launch is still queued
    /// across the onboarding the user has yet to finish.
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false

    /// Non-nil only in DEBUG when launched with a valid `-screen <name>`.
    let initialRoute: AppRoute?

    /// AC11: set when the deep-linked window had already ended, so Spot Detail
    /// can show "That window has passed" instead of silently landing the user on
    /// a different window than the one they tapped.
    @State private var linkedWindowHasPassed = false

    /// Set when a link or the notification brought the user in, until the app
    /// goes to the background. They came for something, so nothing is asked.
    @State private var arrivedByLink = false

    private let notificationDelegate: NotificationDelegate

    init(notificationDelegate: NotificationDelegate, initialRoute: AppRoute? = nil) {
        self.notificationDelegate = notificationDelegate
        self.initialRoute = initialRoute
    }

    var body: some View {
        // §12.2's three tabs. One NavigationStack, hosted by whichever tab is
        // selected — NOT one stack per tab.
        //
        // A stack per tab is the usual shape, but this app's routes are shared:
        // a widget deep link to `.spotDetail` and the Spots list both push the
        // same screen, and `AppRouter` owns a single `path`. Three paths would
        // mean deciding which stack a deep link lands in, which is exactly the
        // "which tab was I on?" ambiguity §17.2 avoids by popping to root on
        // re-tap. One path, one source of truth.
        // The iOS 17 `tabItem`/`tag` form, not iOS 18's `Tab` — `project.yml`
        // targets 17.0 because ActivityKit, SwiftData `@Model` and Observation
        // are all iOS 17 APIs and all load-bearing (PRD §4).
        TabView(selection: $router.selectedTab) {
            stack { windowsScreen }
                .tabItem {
                    Label(String(localized: "windows.title"), systemImage: "water.waves")
                }
                .tag(AppTab.windows)

            stack { spotsScreen }
                .tabItem {
                    Label(String(localized: "spots.title"), systemImage: "mappin.and.ellipse")
                }
                .tag(AppTab.spots)

            stack { settingsScreen }
                .tabItem {
                    Label(String(localized: "settings.title"), systemImage: "gearshape")
                }
                .tag(AppTab.settings)
        }
        // Sheets and covers MUST be presented here. `AppRoute.presentation`
        // routes .addSpot / .ruleEditor / .paywall to `presentedSheet`, so
        // without these modifiers those routes set state that nothing renders —
        // the screen silently falls back to the tab root.
        //
        // That is not hypothetical: FW-GATE-16 captured this screen and got the
        // Windows placeholder, because `-screen addSpot` set presentedSheet and
        // no modifier consumed it. Reading the PNG is what caught it; the
        // capture itself reported success. Same shape as the v26.1 F-02 bug.
        .sheet(item: $router.presentedSheet) { route in
            destination(for: route)
                .adaptiveDetents(detents(for: route), dynamicTypeSize: dynamicTypeSize)
        }
        .fullScreenCover(item: $router.presentedCover) { route in
            destination(for: route)
        }
        // §17.3 / AC11. HIG-03 requires a deep link to land on CONTENT, which
        // is what resetAndPush does — reset to root, then push, so the user is
        // never dropped on a tab root they still have to navigate from.
        .onOpenURL { url in
            apply(DeepLink.resolve(url, hasCompletedOnboarding: hasCompletedOnboarding))
        }
        .task {
            // §12.3 flow 1: first launch only. Presented here rather than by a
            // caller, because there is no caller — this is the state the app
            // starts in, and E01-F01 AC11's queued deep link is released by
            // `hasCompletedOnboarding` flipping.
            if hasCompletedOnboarding == false, initialRoute == nil {
                router.presentedCover = .onboarding(step: .placeSpot)
            }

            // E03-F03 AC4. The notification tap goes through the SAME
            // resolution path as a URL — including `.needsWindowLookup`, which
            // is what turns a WINDOW id into the SPOT that owns it. A handler
            // that navigated on its own would have to repeat that lookup, and
            // that is precisely where this app's deep-link code was wrong once
            // already: a window's UUID in the `spotId` slot, dead on cold
            // launch, observable only in production.
            //
            // Before anything that waits: a tap may have started the app.
            notificationDelegate.attach(
                hasCompletedOnboarding: { hasCompletedOnboarding },
                onResolution: { resolution in apply(resolution) }
            )

            // E03-F01 AC10. Its own comment says launch is "the only chance to
            // catch" an orphaned Live Activity — and it was only ever called
            // from Spot Detail's `.task`, so a force-quit with a window armed
            // left the system counting down to a window the app had no record
            // of until the user happened to open that spot.
            await dependencies.makeArmWindowViewModel().reconcileOnLaunch()

            await askAboutEndedWindow()
        }
        // Its own task: this one listens for as long as the app is on screen.
        .task { await dependencies.entitlements.observe(dependencies.purchases) }
        // TASK_5.3. The app observed `scenePhase` nowhere at all.
        .onChange(of: scenePhase) { _, phase in
            switch phase {
            case .background:
                dependencies.lifecycle.didEnterBackground()
                arrivedByLink = false
            case .active:
                // Re-derive rather than resume, when the absence was long
                // enough that the numbers on screen may have aged past
                // R-2.5.2's thresholds. Bumping the revision is enough: every
                // list already re-asks its repository on that signal (TASK_5.2),
                // so there is no second refresh path to keep in step.
                if dependencies.lifecycle.shouldRefreshOnForeground() {
                    dependencies.data.windowsDidChange()
                }
                dependencies.lifecycle.didBecomeActive()
                dependencies.reloadWidget()
                Task {
                    // A Live Activity can be dismissed, or its window voided,
                    // while the app is away.
                    await dependencies.makeArmWindowViewModel().reconcileOnLaunch()
                    await askAboutEndedWindow()
                }
            case .inactive:
                break
            @unknown default:
                break
            }
        }
        // New scores can void the armed window, whichever screen is open. Its
        // reminder and countdown go at once, not at the next launch.
        .onChange(of: dependencies.data.savedScoresRevision) {
            Task { await dependencies.makeArmWindowViewModel().reconcileOnLaunch() }
        }
        .onChange(of: hasCompletedOnboarding) { _, completed in
            guard completed, let queued = queuedDeepLink else { return }
            queuedDeepLink = nil
            router.resetAndPush(queued)
        }
        .task {
            if let initialRoute {
                router.resetAndPush(initialRoute)
            }
        }
    }

    /// §12.3 fixes the detent per destination; reading it from the route keeps
    /// the decision in one place.
    private func detents(for route: AppRoute) -> Set<PresentationDetent> {
        if case .sheet(let detent) = route.presentation {
            return detent == .medium ? [.medium] : [.large]
        }
        return [.large]
    }

    /// Full routing lands in Phase 5 (Integration & State Wiring). Only the
    /// routes whose screens EXIST are resolved here; everything else still
    /// renders the scaffold placeholder, so an unbuilt screen is visibly
    /// unbuilt rather than silently blank.
    @ViewBuilder
    private func destination(for route: AppRoute) -> some View {
        switch route {
        case .addSpot(let prefill):
            AddSpotView(
                viewModel: dependencies.makeAddSpotViewModel(),
                initialCoordinate: prefill.map {
                    Coordinate(latitude: $0.latitude, longitude: $0.longitude)
                },
                onSaved: { _ in
                    // TASK_5.2: the Spots list and the Windows list are both
                    // showing data this just changed, and neither observed a
                    // sheet dismissing. Adding a spot without this left the
                    // list the user came FROM unchanged.
                    dependencies.data.spotsDidChange()
                    router.pop()
                },
                onPaywall: { _ in router.go(to: .paywall(context: .spotCap)) }
            )
        case .outcomePrompt(let windowId):
            OutcomePromptView(
                viewModel: dependencies.makeOutcomeViewModel(windowId: windowId),
                onWorseThanScored: { spotId in router.go(to: .ruleEditor(spotId: spotId)) }
            )

        case .spotDetail(let spotId, let focusWindow):
            SpotDetailView(
                spotId: spotId,
                focusWindow: focusWindow,
                // AC11: set by the deep-link resolver when the linked window had
                // already ended, so the screen can say so.
                windowHasPassed: linkedWindowHasPassed,
                onPaywall: { router.go(to: .paywall(context: .liveActivity)) },
                onEditRule: { spotId in router.go(to: .ruleEditor(spotId: spotId)) },
                onProvenance: { stationId in router.go(to: .provenance(stationId: stationId)) },
                onChangeStation: { spotId in router.go(to: .stationPicker(spotId: spotId)) }
            )

        case .factorBreakdown(let windowId):
            // §12 lists this as a real route, so it must RESOLVE to the sheet.
            // It previously fell through to the scaffold placeholder, which
            // made the breakdown reachable only by tapping the score on Spot
            // Detail — the same defect `.windows` had.
            FactorBreakdownLoader(
                windowId: windowId,
                onEditRule: { spotId in router.go(to: .ruleEditor(spotId: spotId)) }
            )

        case .ruleEditor(let spotId):
            // Three call sites already routed here — Spot Detail's score tap,
            // the factor breakdown's "Edit this rule", and the Windows tab's
            // "loosen your rule" empty state — and all three landed on the
            // Phase 3 scaffold. Third instance of this defect class, after
            // `.windows` and `.factorBreakdown`: adding a screen is not done
            // until its ROUTE reaches it.
            RuleEditorView(
                spotId: spotId,
                onPaywall: { router.go(to: .paywall(context: .customRule)) },
                // R-2.2.1: the rule IS the scoring input, so a saved rule
                // invalidates every window scored against the old thresholds.
                onSaved: { dependencies.data.rulesDidChange() }
            )

        case .paywall(let context):
            // Was the fourth route to ship pointing at the Phase 3 scaffold,
            // with a live call site in the rule editor. `AppRouteCoverageTests`
            // now fails on that shape rather than leaving it to a screenshot.
            PaywallView(context: context)

        case .onboarding:
            OnboardingView(onFinish: {
                hasCompletedOnboarding = true
                router.dismissCover()
            })

        case .provenance(let stationId):
            ProvenanceView(stationId: stationId)

        case .stationPicker(let spotId):
            StationPickerView(spotId: spotId, onMovePin: { router.pop() })

        case .spots:
            spotsScreen

        case .settings:
            settingsScreen

        case .dataSources:
            DataSourcesView()

        case .windows:
            // The Windows tab root is also a routable destination — a deep link
            // and `-screen windows` both resolve THROUGH here. Returning the
            // placeholder left the real screen sitting underneath a pushed
            // scaffold: FW-16 captured a screen titled "Windows" whose content
            // read "Phase 3 scaffold". Reading the render is what caught it;
            // the capture itself reported 4 of 4 distinct and exited 0.
            windowsScreen
        default:
            // Anything reaching here is UNBUILT. `RootView.unresolvedRoutes`
            // is what makes that fact testable rather than something a human
            // has to notice in a screenshot.
            ScaffoldPlaceholder(label: String(describing: route))
        }
    }

    /// §12.3 row 10: "How was it?", on the first foreground after a window the
    /// user armed has ended.
    private func askAboutEndedWindow() async {
        // A `-screen` launch shows the screen it names, and nothing over it.
        guard initialRoute == nil || initialRoute == .windows else { return }
        // A tapped link is delivered just after the app becomes active.
        try? await Task.sleep(for: .seconds(1))
        guard let window = await WindowCompletion.toAskAbout(
            in: dependencies.windows, outcomes: dependencies.outcomes
        ) else { return }
        guard arrivedByLink == false, router.presentedSheet == nil, router.presentedCover == nil
        else { return }
        router.go(to: .outcomePrompt(windowId: window.id))
    }

    /// One resolution path, two entry points: `.onOpenURL` and the E03-F03
    /// notification tap. Duplicating it is how the two drift apart, and the
    /// half that drifts is the one nobody opens by hand to check.
    private func apply(_ resolution: DeepLink.Resolution) {
        arrivedByLink = true
        switch resolution {
        case .route(let route), .fallback(let route):
            router.resetAndPush(route)
        case .deferUntilOnboardingComplete(let route):
            // QUEUED, not dropped — executed the moment onboarding finishes.
            queuedDeepLink = route
        case .needsWindowLookup(let windowId, let ifMissing):
            // AC11. The lookup is async and the parser is not, so it lands here
            // — where the store is reachable — rather than being faked inside a
            // pure function.
            Task {
                let landing = await WindowLinkResolver.resolve(
                    windowId: windowId, ifMissing: ifMissing,
                    repository: dependencies.windows, now: dependencies.clock.now
                )
                linkedWindowHasPassed = landing.windowHasPassed
                router.resetAndPush(landing.route)
            }
        }
    }

    /// The single navigation stack, hosted by the selected tab.
    @ViewBuilder
    private func stack(@ViewBuilder root: () -> some View) -> some View {
        NavigationStack(path: $router.path) {
            root()
                .navigationBarTitleDisplayMode(.inline)   // §17.1: no .large anywhere
                .navigationDestination(for: AppRoute.self) { route in
                    destination(for: route)
                }
        }
    }

    private var spotsScreen: some View {
        SpotsView(
            onSelect: { spot in
                router.go(to: .spotDetail(spotId: spot.id, focusWindow: nil))
            },
            onAddSpot: { router.go(to: .addSpot(prefill: nil)) },
            onPaywall: { router.go(to: .paywall(context: .spotCap)) }
        )
    }

    private var settingsScreen: some View {
        SettingsView(
            onDataSources: { router.go(to: .dataSources) },
            onPaywall: { router.go(to: .paywall(context: .settings)) }
        )
    }

    /// One definition, two call sites — the tab root and the `.windows` route.
    /// Duplicating it is how the two drift apart.
    private var windowsScreen: some View {
        WindowsView(
            onSelect: { ranked in
                router.go(to: .spotDetail(spotId: ranked.window.spotId, focusWindow: ranked.id))
            },
            onLoosenRule: { spotId in router.go(to: .ruleEditor(spotId: spotId)) },
            onAddSpot: { router.go(to: .addSpot(prefill: nil)) }
        )
    }
}

extension RootView {
    /// Route case names that still fall through to `ScaffoldPlaceholder`.
    ///
    /// Hand-maintained on purpose, and that is the point: `destination(for:)`
    /// is a `@ViewBuilder` returning an opaque type, so no test can inspect
    /// what it returned. What a test CAN do is force this list to be an
    /// accurate, deliberate declaration of what is unbuilt — and fail the
    /// moment a route is removed from it without being wired, or wired without
    /// being removed from it.
    ///
    /// Shrinks to empty as Phase 4 completes. It is not a TODO list; it is the
    /// thing that made four silent scaffold-shipping bugs into one test.
    /// The first version of this list was written by hand from memory and
    /// omitted `paywall`, `accessPoints` and `settings` — all genuinely
    /// unresolved. The test now derives the truth from `destination(for:)`'s
    /// own source, which is how those three were found.
    static let unresolvedRoutes: Set<String> = [
        "accessPoints",   // AccessPointSection exists, but only inside Spot Detail
    ]
}

/// Deliberately plain. Phase 3 is architecture; nothing here should be mistaken
/// for a designed screen when FW-GATE-16 starts capturing renders.
private struct ScaffoldPlaceholder: View {
    let label: String

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "water.waves")
                .imageScale(.large)
                .font(.title2.weight(.medium))       // §0.5.4: one symbol weight
            // TASK_6.4. In DEBUG this stays developer-facing and loud, because
            // FW-16 must never mistake it for a designed screen. In RELEASE it
            // must not: "Phase 3 scaffold — screen not built yet" shipped as
            // real copy, reachable by any route that falls through — today
            // `.accessPoints`, tomorrow whatever is added without wiring.
            #if DEBUG
            Text(verbatim: label)
                .font(.headline)
            Text(verbatim: "Phase 3 scaffold — screen not built yet")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            #else
            Text("route.unavailable.headline")
                .font(.headline)
            Text("route.unavailable.body")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            #endif
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

#Preview {
    RootView(notificationDelegate: NotificationDelegate())
        .environment(AppDependencies.preview())
}
