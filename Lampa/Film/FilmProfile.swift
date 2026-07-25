//
//  FilmProfile.swift
//  Lampa
//
//  A film profile is pure data — a recipe of tone, colour, grain and
//  light. FilmEngine turns a recipe into an image. Keeping the recipe as
//  a value type makes the whole look system Sendable and testable.
//

import SwiftUI

struct FilmProfile: Identifiable, Equatable, Sendable {
    let id: String
    let name: String
    /// Two short readouts shown in the picker, echoing a film box's spec.
    let grainNote: String
    let toneNote: String
    /// Colours for the picker swatch.
    let swatch: [Color]

    // White balance
    var warmth: Float          // added to 6500 target neutral; + warms, - cools
    var tint: Float            // green(-)/magenta(+)

    // Tone
    var contrast: Float        // around 1.0
    var brightness: Float
    var blackLift: Float       // 0 = crushed, up = matte / faded
    var highlightRolloff: Float

    // Colour
    var saturation: Float
    var channelMixR: SIMD3<Float>
    var channelMixG: SIMD3<Float>
    var channelMixB: SIMD3<Float>

    // Split tone (blended by luminance)
    var splitShadow: SIMD3<Float>
    var splitHighlight: SIMD3<Float>
    var splitAmount: Float

    // Texture & light
    var grain: Float
    var halation: Float
    var vignette: Float
    var monochrome: Bool

    static func == (lhs: FilmProfile, rhs: FilmProfile) -> Bool { lhs.id == rhs.id }
}

extension FilmProfile {
    /// Identity mix — no channel crosstalk.
    nonisolated static let identityR = SIMD3<Float>(1, 0, 0)
    nonisolated static let identityG = SIMD3<Float>(0, 1, 0)
    nonisolated static let identityB = SIMD3<Float>(0, 0, 1)

    /// The full roll of looks that ship with Lampa. Original names — no
    /// trademarked film-stock branding.
    nonisolated static let all: [FilmProfile] = [
        FilmProfile(
            id: "neutral", name: "Neutral",
            grainNote: "Clean", toneNote: "True to life",
            swatch: [Color(hex: 0xBFBAB0), Color(hex: 0x8E897F)],
            warmth: 0, tint: 0, contrast: 1.02, brightness: 0, blackLift: 0.0, highlightRolloff: 0.02,
            saturation: 1.0, channelMixR: identityR, channelMixG: identityG, channelMixB: identityB,
            splitShadow: SIMD3(0, 0, 0), splitHighlight: SIMD3(0, 0, 0), splitAmount: 0,
            grain: 0.04, halation: 0.0, vignette: 0.05, monochrome: false
        ),
        FilmProfile(
            id: "emulsion", name: "Emulsion",
            grainNote: "Fine grain", toneNote: "Warm • soft",
            swatch: [Color(hex: 0xF3D9A6), Color(hex: 0xC98A4C)],
            warmth: 620, tint: 6, contrast: 0.96, brightness: 0.02, blackLift: 0.055, highlightRolloff: 0.10,
            saturation: 1.06, channelMixR: SIMD3(1.02, 0.02, 0), channelMixG: identityG, channelMixB: SIMD3(0, 0.02, 0.96),
            splitShadow: SIMD3(0.10, 0.07, 0.02), splitHighlight: SIMD3(0.10, 0.07, 0.0), splitAmount: 0.14,
            grain: 0.10, halation: 0.35, vignette: 0.18, monochrome: false
        ),
        FilmProfile(
            id: "pixel", name: "Pixel",
            grainNote: "Cool green", toneNote: "Punchy • crisp",
            swatch: [Color(hex: 0x9BE7C4), Color(hex: 0x2E8F76)],
            warmth: -180, tint: -10, contrast: 1.14, brightness: 0.0, blackLift: 0.02, highlightRolloff: 0.03,
            saturation: 1.12, channelMixR: SIMD3(0.98, 0, 0.02), channelMixG: SIMD3(0.02, 1.0, 0), channelMixB: SIMD3(0, 0.06, 0.96),
            splitShadow: SIMD3(0.0, 0.06, 0.04), splitHighlight: SIMD3(0.03, 0.05, 0.0), splitAmount: 0.18,
            grain: 0.13, halation: 0.10, vignette: 0.12, monochrome: false
        ),
        FilmProfile(
            id: "nocturne", name: "Nocturne",
            grainNote: "Night stock", toneNote: "Teal • halation",
            swatch: [Color(hex: 0x2BB4C9), Color(hex: 0xE5533B)],
            warmth: -240, tint: -4, contrast: 1.16, brightness: -0.01, blackLift: 0.03, highlightRolloff: 0.06,
            saturation: 1.05, channelMixR: identityR, channelMixG: identityG, channelMixB: SIMD3(0, 0.05, 1.02),
            splitShadow: SIMD3(0.0, 0.10, 0.16), splitHighlight: SIMD3(0.14, 0.02, 0.0), splitAmount: 0.30,
            grain: 0.16, halation: 0.85, vignette: 0.24, monochrome: false
        ),
        FilmProfile(
            id: "silver", name: "Silver",
            grainNote: "Rich grain", toneNote: "Black & white",
            swatch: [Color(hex: 0xE8E6E2), Color(hex: 0x2A2A2A)],
            warmth: 40, tint: 0, contrast: 1.18, brightness: 0.01, blackLift: 0.03, highlightRolloff: 0.05,
            saturation: 0, channelMixR: identityR, channelMixG: identityG, channelMixB: identityB,
            splitShadow: SIMD3(0.02, 0.02, 0.03), splitHighlight: SIMD3(0.03, 0.028, 0.02), splitAmount: 0.12,
            grain: 0.22, halation: 0.15, vignette: 0.26, monochrome: true
        ),
        FilmProfile(
            id: "faded", name: "Faded",
            grainNote: "Soft grain", toneNote: "Matte • muted",
            swatch: [Color(hex: 0xE6C9C2), Color(hex: 0xAE9C97)],
            warmth: 180, tint: 4, contrast: 0.88, brightness: 0.03, blackLift: 0.12, highlightRolloff: 0.14,
            saturation: 0.84, channelMixR: SIMD3(1.0, 0.02, 0.0), channelMixG: identityG, channelMixB: SIMD3(0.02, 0, 0.98),
            splitShadow: SIMD3(0.09, 0.05, 0.06), splitHighlight: SIMD3(0.09, 0.07, 0.03), splitAmount: 0.20,
            grain: 0.09, halation: 0.20, vignette: 0.10, monochrome: false
        ),
        FilmProfile(
            id: "vivid", name: "Vivid",
            grainNote: "Ultra fine", toneNote: "Saturated • bold",
            swatch: [Color(hex: 0x4C8DFF), Color(hex: 0x0B3FA8)],
            warmth: -40, tint: 2, contrast: 1.16, brightness: 0.0, blackLift: 0.0, highlightRolloff: 0.02,
            saturation: 1.32, channelMixR: SIMD3(1.04, 0, 0), channelMixG: SIMD3(0, 1.03, 0), channelMixB: SIMD3(0, 0, 1.05),
            splitShadow: SIMD3(0, 0.02, 0.06), splitHighlight: SIMD3(0.05, 0.03, 0), splitAmount: 0.10,
            grain: 0.05, halation: 0.08, vignette: 0.14, monochrome: false
        ),
        FilmProfile(
            id: "cross", name: "Cross",
            grainNote: "Chemical", toneNote: "Cross-process",
            swatch: [Color(hex: 0x33C2B0), Color(hex: 0xE8D24A)],
            warmth: 120, tint: -14, contrast: 1.22, brightness: 0.0, blackLift: 0.05, highlightRolloff: 0.05,
            saturation: 1.18, channelMixR: SIMD3(1.06, 0.04, -0.04), channelMixG: SIMD3(-0.02, 1.08, 0.02), channelMixB: SIMD3(0.04, -0.06, 0.96),
            splitShadow: SIMD3(0.0, 0.12, 0.10), splitHighlight: SIMD3(0.14, 0.12, 0.0), splitAmount: 0.34,
            grain: 0.14, halation: 0.28, vignette: 0.22, monochrome: false
        )
    ]

    nonisolated static func profile(id: String) -> FilmProfile {
        all.first { $0.id == id } ?? all[0]
    }
}

/// Live user fine-tuning that rides on top of the chosen profile.
struct FilmAdjustments: Equatable, Sendable {
    /// -1 … 1, scales the profile's grain and adds a touch of its own.
    var grain: Float = 0
    /// -1 … 1, nudges contrast around the profile's baseline.
    var contrast: Float = 0

    nonisolated static let neutral = FilmAdjustments()
}
