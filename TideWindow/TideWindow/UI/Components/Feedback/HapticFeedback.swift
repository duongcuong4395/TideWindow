//
//  HapticFeedback.swift
//  TideWindow
//
//  Haptics are paired to visual moments in PRD §14.3 and nowhere else (motion
//  rule H-06: the haptic matches the visual moment, never precedes or follows it).
//

import UIKit

enum HapticFeedback {
    static func impact(_ style: UIImpactFeedbackGenerator.FeedbackStyle = .light) {
        UIImpactFeedbackGenerator(style: style).impactOccurred()
    }

    static func notification(_ type: UINotificationFeedbackGenerator.FeedbackType) {
        UINotificationFeedbackGenerator().notificationOccurred(type)
    }

    static func selection() {
        UISelectionFeedbackGenerator().selectionChanged()
    }
}
