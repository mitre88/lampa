//
//  Theme.swift
//  Lampa
//
//  The visual language of Lampa: a dark film-camera chrome warmed by a
//  sodium-lamp glow. "Lampa" means lamp — the accent is the light the
//  camera lives inside.
//

import SwiftUI

enum Palette {
    // Chrome — the body of the camera.
    static let filmBlack = Color(hex: 0x0C0C0E)
    static let chrome = Color(hex: 0x161619)
    static let chromeElevated = Color(hex: 0x202024)
    static let chromeStroke = Color.white.opacity(0.09)

    // The lamp — warm accent that ties the brand together.
    static let amber = Color(hex: 0xF2A73B)
    static let amberBright = Color(hex: 0xFFC768)
    static let amberDeep = Color(hex: 0xC77C22)

    // Signal colors.
    static let record = Color(hex: 0xFF453A)

    // Ink — warm off-whites so nothing feels clinical.
    static let ink = Color(hex: 0xF4F1EA)
    static let inkSecondary = Color(hex: 0x9C978C)
    static let inkTertiary = Color(hex: 0x6C685F)

    // Adaptive surfaces for the gallery / settings, which honour light mode.
    static let surface = Color("Surface", bundle: .main)
    static let surfaceElevated = Color("SurfaceElevated", bundle: .main)

    /// Warm gradient used behind the wordmark and splash.
    static var lampGlow: RadialGradient {
        RadialGradient(
            colors: [amberBright.opacity(0.55), amber.opacity(0.12), .clear],
            center: .center,
            startRadius: 4,
            endRadius: 260
        )
    }

    /// The spectrum used by the fine-tune bar — a literal reference to a
    /// film scanner's colour ramp.
    static let spectrum: [Color] = [
        Color(hex: 0xFF5E5E), Color(hex: 0xFFB74D), Color(hex: 0xFFE24D),
        Color(hex: 0x6EE787), Color(hex: 0x4DD0E1), Color(hex: 0x7C7CFF),
        Color(hex: 0xE07CFF)
    ]
}

extension Color {
    nonisolated init(hex: UInt32, alpha: Double = 1.0) {
        let r = Double((hex >> 16) & 0xFF) / 255.0
        let g = Double((hex >> 8) & 0xFF) / 255.0
        let b = Double(hex & 0xFF) / 255.0
        self.init(.sRGB, red: r, green: g, blue: b, opacity: alpha)
    }
}

enum Metrics {
    static let cornerLarge: CGFloat = 26
    static let cornerMedium: CGFloat = 18
    static let cornerSmall: CGFloat = 12
    static let panelPadding: CGFloat = 18
    static let hairline: CGFloat = 1
}
