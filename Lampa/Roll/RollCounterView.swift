//
//  RollCounterView.swift
//  Lampa
//
//  The exposure counter, top-right, styled like the little window on the back
//  of a film camera.
//

import SwiftUI

struct RollCounterView: View {
    let remaining: Int
    let size: Int
    let enabled: Bool

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: enabled ? "film" : "infinity")
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(enabled && remaining <= 3 ? Palette.record : Palette.amber)
            Text(label)
                .font(.lampaMeter(12, weight: .bold))
                .foregroundStyle(Palette.ink)
                .contentTransition(.numericText())
                .monospacedDigit()
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .lampaGlassCapsule()
        .accessibilityElement(children: .combine)
        .accessibilityLabel(enabled ? "\(remaining) of \(size) exposures remaining" : "Unlimited exposures")
    }

    private var label: String {
        enabled ? "\(remaining)/\(size)" : "UNLIMITED"
    }
}
