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
    @State private var router = AppRouter()

    /// Non-nil only in DEBUG when launched with a valid `-screen <name>`.
    let initialRoute: AppRoute?

    init(initialRoute: AppRoute? = nil) {
        self.initialRoute = initialRoute
    }

    var body: some View {
        NavigationStack(path: $router.path) {
            ScaffoldPlaceholder(label: "Windows")
                .navigationTitle("Windows")
                .navigationBarTitleDisplayMode(.inline)   // §17.1: no .large anywhere
                .navigationDestination(for: AppRoute.self) { route in
                    ScaffoldPlaceholder(label: String(describing: route))
                }
        }
        .task {
            if let initialRoute {
                router.resetAndPush(initialRoute)
            }
        }
    }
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
            Text(label)
                .font(.headline)
            Text("Phase 3 scaffold — screen not built yet")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

#Preview {
    RootView()
        .environment(AppDependencies.preview())
}
