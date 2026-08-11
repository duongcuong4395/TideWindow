//
//  TideWindowApp.swift
//  TideWindow
//
//  Created by Macbook on 11/8/26.
//

import SwiftUI

@main
struct TideWindowApp: App {
    @State private var dependencies = AppDependencies()

    var body: some Scene {
        WindowGroup {
            #if DEBUG
            // Phase 3.5 prototypes resolve FIRST, through the same `-screen`
            // argument ui-visual-capture.sh already passes — so they never have
            // to become AppRoute cases. Removed with the directory at TASK_3.5.4.
            if let prototype = Self.requestedPrototype {
                prototype.view
            } else {
                switch AppRoute.launchScreenRequest {
                case .none:
                    RootView()
                        .environment(dependencies)

                case .screen(let route, _):
                    RootView(initialRoute: route)
                        .environment(dependencies)

                case .unrecognised(let raw):
                    // MUST be loud. FW-GATE-16 captures whatever is on screen and
                    // FW-18/FW-19 score those pixels; silently falling through to
                    // the default screen would be indistinguishable from success
                    // and would have three gates grading the wrong screen. See
                    // v26.1 F-02: ui-visual-capture.sh once returned four PNGs of
                    // Apple's Settings app for a screen never launched, and
                    // reported PASS.
                    UnknownScreenView(requested: raw)
                }
            }
            #else
            RootView()
                .environment(dependencies)
            #endif
        }
    }
}

#if DEBUG
extension TideWindowApp {
    /// Phase 3.5 only. Resolved before `ScreenIdentifier` so a prototype name
    /// wins, and returns nil for every real screen name so normal addressing is
    /// untouched.
    static var requestedPrototype: PrototypeScreen? {
        let args = CommandLine.arguments
        guard let i = args.firstIndex(of: "-screen"), i + 1 < args.count else { return nil }
        return PrototypeScreen(rawValue: args[i + 1])
    }
}

/// Rendered when `-screen <name>` names a screen that does not exist. Being
/// visually unmistakable is the entire point — a capture of this view must never
/// be mistaken for a real screen.
private struct UnknownScreenView: View {
    let requested: String

    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 64))
            Text("UNKNOWN SCREEN")
                .font(.largeTitle.weight(.heavy))
            Text("-screen \(requested)")
                .font(.body.monospaced())
            Text("Valid: " + ScreenIdentifier.allCases.map(\.rawValue).joined(separator: ", "))
                .font(.footnote.monospaced())
                .multilineTextAlignment(.center)
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.red)
        .foregroundStyle(Color.white)
    }
}
#endif
