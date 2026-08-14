//
//  TideWindowWidgetBundle.swift
//  TideWindowWidget
//
//  The extension's entry point. Both surfaces the extension provides: the Live
//  Activity (E03-F01) and the Home/Lock Screen widget (E03-F02).
//
//  E03-F02 was held back until F-004 and F-006 were complete, because §23.4's
//  contingency names the widget as the first thing to cut if Phase 4 slips.
//  It is declared now that they are.
//

import SwiftUI
import WidgetKit

@main
struct TideWindowWidgetBundle: WidgetBundle {
    var body: some Widget {
        TideWindowLiveActivity()
        TideWindowWidget()
    }
}
