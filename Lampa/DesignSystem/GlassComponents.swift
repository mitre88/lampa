//
//  GlassComponents.swift
//  Lampa
//
//  Liquid Glass surfaces for the chrome that floats over the viewfinder,
//  with a graceful material fallback below iOS 26 so a single call site
//  works across the deployment range.
//

import SwiftUI

extension View {
    /// A floating glass surface used for controls over the live image.
    @ViewBuilder
    func lampaGlass(cornerRadius: CGFloat = Metrics.cornerMedium, tinted: Bool = false) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        if #available(iOS 26.0, *) {
            if tinted {
                self.glassEffect(.regular.tint(Palette.amber.opacity(0.18)), in: shape)
            } else {
                self.glassEffect(.regular, in: shape)
            }
        } else {
            self
                .background(.ultraThinMaterial, in: shape)
                .overlay(shape.strokeBorder(Palette.chromeStroke, lineWidth: Metrics.hairline))
        }
    }

    /// A capsule glass surface for badges and pills.
    @ViewBuilder
    func lampaGlassCapsule(tinted: Bool = false) -> some View {
        if #available(iOS 26.0, *) {
            if tinted {
                self.glassEffect(.regular.tint(Palette.amber.opacity(0.22)), in: Capsule())
            } else {
                self.glassEffect(.regular, in: Capsule())
            }
        } else {
            self
                .background(.ultraThinMaterial, in: Capsule())
                .overlay(Capsule().strokeBorder(Palette.chromeStroke, lineWidth: Metrics.hairline))
        }
    }
}
