//
//  Haptics.swift
//  Lampa
//
//  A physical camera clicks, ratchets and thunks. Lampa borrows that
//  language so every control feels mechanical.
//

import UIKit

enum Haptics {
    static func shutter() {
        let g = UIImpactFeedbackGenerator(style: .rigid)
        g.impactOccurred(intensity: 1.0)
    }

    static func advance() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred(intensity: 0.7)
    }

    static func detent() {
        UISelectionFeedbackGenerator().selectionChanged()
    }

    static func success() {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }

    static func warning() {
        UINotificationFeedbackGenerator().notificationOccurred(.warning)
    }
}
