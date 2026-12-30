//
//  TideWindowApp.swift
//  TideWindow
//
//  Created by Macbook on 11/8/26.
//

import SwiftUI
import UserNotifications

@main
struct TideWindowApp: App {
    @State private var dependencies = AppDependencies.live()

    /// Held here because the notification center keeps only a weak reference.
    private let notificationDelegate = NotificationDelegate()

    init() {
        // Here and no later: see `NotificationDelegate`.
        UNUserNotificationCenter.current().delegate = notificationDelegate
    }

    var body: some Scene {
        WindowGroup {
            #if DEBUG
            switch AppRoute.launchScreenRequest {
            case .none:
                RootView(notificationDelegate: notificationDelegate)
                    .environment(dependencies)

            case .screen(let route, _):
                // FIXTURE dependencies, not the live store. A screen launched
                // for FW-16 has to RENDER ITS CONTENT — capturing the empty
                // state of every screen would satisfy the gate's file count
                // while showing none of the composition FW-18/FW-19 grade.
                // The clock is fixed too, so `--baseline`/`--diff` compares
                // pixels rather than the time of day.
                RootView(notificationDelegate: notificationDelegate, initialRoute: route)
                    .environment(AppDependencies.fixture())

            case .widgetGallery:
                WidgetGalleryView()

            case .unrecognised(let raw):
                // MUST be loud. FW-GATE-16 captures whatever is on screen and
                // FW-18/FW-19 score those pixels; silently falling through to the
                // default screen would be indistinguishable from success and would
                // have three gates grading the wrong screen. See v26.1 F-02:
                // ui-visual-capture.sh once returned four PNGs of Apple's Settings
                // app for a screen never launched, and reported PASS.
                UnknownScreenView(requested: raw)
            }
            #else
            RootView(notificationDelegate: notificationDelegate)
                .environment(dependencies)
            #endif
        }
    }
}

#if DEBUG
/// Rendered when `-screen <name>` names a screen that does not exist. Being
/// visually unmistakable is the entire point — a capture of this view must never
/// be mistaken for a real screen.
private struct UnknownScreenView: View {
    let requested: String

    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 64))  // DESIGN: DEBUG-only diagnostic, never shipped in Release. Must render identically at every text size so a mis-addressed FW-16 capture is unmistakable in a PNG (v26.1 F-02).
            Text("UNKNOWN SCREEN")
                .font(.largeTitle.weight(.heavy))
            Text("-screen \(requested)")
                .font(.body.monospaced())
            Text("Valid: " + (ScreenIdentifier.allCases.map(\.rawValue) + ["widget"])
                .joined(separator: ", "))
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
