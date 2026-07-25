//
//  Typography.swift
//  Lampa
//
//  San Francisco Pro, treated like camera instrumentation. Technical
//  readouts (counters, profile names, ISO-style labels) use the monospaced
//  cut with wide tracking so they read like an engraved light meter; body
//  copy uses the standard cut. No external fonts — the distinctiveness
//  comes from the treatment, not a novelty typeface.
//

import SwiftUI

extension Font {
    /// Engraved technical label — the house voice of the chrome.
    static func lampaMeter(_ size: CGFloat, weight: Font.Weight = .semibold) -> Font {
        .system(size: size, weight: weight, design: .monospaced)
    }

    /// The wordmark cut: tight, confident, optical.
    static func lampaWordmark(_ size: CGFloat) -> Font {
        .system(size: size, weight: .bold, design: .default)
    }
}

/// Uppercase, wide-tracked meter label used across the chrome.
struct MeterLabel: ViewModifier {
    var size: CGFloat = 11
    var weight: Font.Weight = .semibold
    var tracking: CGFloat = 1.6
    func body(content: Content) -> some View {
        content
            .font(.lampaMeter(size, weight: weight))
            .tracking(tracking)
            .textCase(.uppercase)
    }
}

extension View {
    func meterLabel(size: CGFloat = 11, weight: Font.Weight = .semibold, tracking: CGFloat = 1.6) -> some View {
        modifier(MeterLabel(size: size, weight: weight, tracking: tracking))
    }
}
