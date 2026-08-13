//
//  TideWindowWidgetBundle.swift
//  TideWindowWidget
//
//  The extension's entry point. V1 ships ONE Live Activity and no Home Screen
//  widget — E03-F02 (the widget) is the first thing §23.4's contingency cuts,
//  so the bundle deliberately does not pre-declare it.
//

import SwiftUI
import WidgetKit

@main
struct TideWindowWidgetBundle: WidgetBundle {
    var body: some Widget {
        TideWindowLiveActivity()
    }
}
