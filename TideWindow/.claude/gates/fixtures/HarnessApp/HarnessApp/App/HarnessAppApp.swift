import SwiftUI

@main
struct HarnessAppApp: App {
    var body: some Scene {
        WindowGroup {
            RootView()
        }
    }
}

/// Routes to whatever `-screen <name>` asked for.
///
/// An unrecognised route renders `UnknownRouteScreen`, never the default
/// screen. PHASE_3 TASK_3.3 requires this: a silent fall-through looks exactly
/// like a successful navigation to FW-16, and that is the F-02 bug class this
/// whole fixture exists to keep closed.
struct RootView: View {
    var body: some View {
        #if DEBUG
        if let launch = AppRoute.launchArgument() {
            if let route = launch.route {
                ScreenHost(route: route)
            } else {
                UnknownRouteScreen(requested: launch.requested)
            }
        } else {
            IndexScreen()
        }
        #else
        IndexScreen()
        #endif
    }
}

/// Renders exactly one route. Kept separate from `RootView` so the switch has
/// a single home and adding a route is a compile error until it is handled.
struct ScreenHost: View {
    let route: AppRoute

    var body: some View {
        switch route {
        case .clean:          CleanScreen()
        case .unlabelledIcon: UnlabelledIconScreen()
        case .lowContrast:    LowContrastScreen()
        case .smallTarget:    SmallTargetScreen()
        case .fixedFont:      FixedFontScreen()
        case .defaults:       DefaultsScreen()
        }
    }
}

/// Shown when the app is launched with no `-screen` argument. Lists the routes
/// so a human poking at the fixture by hand can find them.
struct IndexScreen: View {
    var body: some View {
        NavigationStack {
            List(AppRoute.allCases, id: \.self) { route in
                NavigationLink(route.rawValue) {
                    ScreenHost(route: route)
                }
            }
            .navigationTitle("Harness")
        }
        .accessibilityIdentifier("IndexScreen")
    }
}

/// Deliberately unmistakable, in every sense a gate can measure: wrong colour,
/// wrong words, and an accessibility identifier a UI test can assert on.
struct UnknownRouteScreen: View {
    let requested: String

    var body: some View {
        VStack(spacing: HarnessMetrics.stackSpacing) {
            Image(systemName: "exclamationmark.octagon.fill")
                .font(.largeTitle)
                .accessibilityHidden(true)
            Text("UNKNOWN ROUTE")
                .font(.title.bold())
            Text(requested)
                .font(.body.monospaced())
            Text("This is not the default screen. That is the point.")
                .font(.footnote)
                .multilineTextAlignment(.center)
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(HarnessPalette.errorBackground)
        .foregroundStyle(HarnessPalette.errorForeground)
        .accessibilityIdentifier("UnknownRouteScreen")
    }
}
