//
//  FilmEngine.swift
//  Lampa
//
//  The optics bench. A profile goes in, a graded CIImage comes out. The
//  pipeline is written as a chain of small pure transforms so the order is
//  obvious and each stage can be reasoned about on its own. One Metal-backed
//  CIContext is shared for every render (it is thread-safe), so both the live
//  preview and full-resolution captures reuse the same GPU pipeline.
//

import CoreImage
import CoreImage.CIFilterBuiltins
import CoreGraphics

nonisolated final class FilmEngine: @unchecked Sendable {
    static let shared = FilmEngine()

    let context: CIContext

    init() {
        if let device = MTLCreateSystemDefaultDevice() {
            context = CIContext(mtlDevice: device, options: [.cacheIntermediates: false])
        } else {
            // No Metal (unlikely, but never crash) — fall back to software.
            context = CIContext(options: [.useSoftwareRenderer: true])
        }
    }

    private let workingSpace = CGColorSpace(name: CGColorSpace.sRGB)!

    // MARK: - Public

    /// Grade an image through a profile plus live adjustments.
    func process(_ input: CIImage, profile: FilmProfile, adjust: FilmAdjustments = .neutral) -> CIImage {
        let extent = input.extent
        var image = input

        image = whiteBalance(image, profile)
        image = tone(image, profile, adjust)
        image = colorGrade(image, profile)
        image = splitTone(image, profile)
        if profile.halation > 0.001 { image = halation(image, profile, extent: extent) }
        if profile.vignette > 0.001 { image = vignette(image, profile, extent: extent) }
        image = grain(image, profile, adjust, extent: extent)

        return image.cropped(to: extent)
    }

    /// Render a graded CGImage — used at capture time and by the headless
    /// screenshot renderer.
    func renderCGImage(_ input: CIImage, profile: FilmProfile, adjust: FilmAdjustments = .neutral) -> CGImage? {
        let out = process(input, profile: profile, adjust: adjust)
        return context.createCGImage(out, from: out.extent, format: .RGBA8, colorSpace: workingSpace)
    }

    // MARK: - Stages

    private func whiteBalance(_ image: CIImage, _ p: FilmProfile) -> CIImage {
        guard abs(p.warmth) > 0.5 || abs(p.tint) > 0.5 else { return image }
        let f = CIFilter.temperatureAndTint()
        f.inputImage = image
        f.neutral = CIVector(x: 6500, y: 0)
        f.targetNeutral = CIVector(x: CGFloat(6500 + p.warmth), y: CGFloat(p.tint))
        return f.outputImage ?? image
    }

    private func tone(_ image: CIImage, _ p: FilmProfile, _ adj: FilmAdjustments) -> CIImage {
        // Contrast + brightness first.
        let controls = CIFilter.colorControls()
        controls.inputImage = image
        controls.contrast = p.contrast + adj.contrast * 0.28
        controls.brightness = p.brightness
        controls.saturation = 1.0 // saturation handled in colorGrade for channel-mix ordering
        var out = controls.outputImage ?? image

        // Tone curve gives the film "S" plus optional matte black lift and a
        // gentle highlight rolloff.
        let lift = CGFloat(p.blackLift)
        let roll = CGFloat(p.highlightRolloff)
        let curve = CIFilter.toneCurve()
        curve.inputImage = out
        curve.point0 = CGPoint(x: 0.0, y: Double(lift))
        curve.point1 = CGPoint(x: 0.25, y: 0.22 + Double(lift) * 0.7)
        curve.point2 = CGPoint(x: 0.5, y: 0.5)
        curve.point3 = CGPoint(x: 0.75, y: 0.78 - Double(roll) * 0.5)
        curve.point4 = CGPoint(x: 1.0, y: 1.0 - Double(roll))
        out = curve.outputImage ?? out
        return out
    }

    private func colorGrade(_ image: CIImage, _ p: FilmProfile) -> CIImage {
        var out = image
        if p.monochrome {
            // Route through a subtle warm/cool duotone rather than a flat desat.
            let mono = CIFilter.colorControls()
            mono.inputImage = out
            mono.saturation = 0
            out = mono.outputImage ?? out
        } else {
            // Channel mixer for cross-talk (the cross-process / stock character).
            let matrix = CIFilter.colorMatrix()
            matrix.inputImage = out
            matrix.rVector = CIVector(x: CGFloat(p.channelMixR.x), y: CGFloat(p.channelMixR.y), z: CGFloat(p.channelMixR.z), w: 0)
            matrix.gVector = CIVector(x: CGFloat(p.channelMixG.x), y: CGFloat(p.channelMixG.y), z: CGFloat(p.channelMixG.z), w: 0)
            matrix.bVector = CIVector(x: CGFloat(p.channelMixB.x), y: CGFloat(p.channelMixB.y), z: CGFloat(p.channelMixB.z), w: 0)
            matrix.aVector = CIVector(x: 0, y: 0, z: 0, w: 1)
            matrix.biasVector = CIVector(x: 0, y: 0, z: 0, w: 0)
            out = matrix.outputImage ?? out

            let sat = CIFilter.colorControls()
            sat.inputImage = out
            sat.saturation = p.saturation
            out = sat.outputImage ?? out
        }
        return out
    }

    private func splitTone(_ image: CIImage, _ p: FilmProfile) -> CIImage {
        guard p.splitAmount > 0.001 else { return image }
        // Map luminance across shadow → highlight colour, wash it over the
        // original at splitAmount.
        let shadow = ciColor(p.splitShadow, base: 0.10)
        let high = ciColor(p.splitHighlight, base: 0.92)
        let fc = CIFilter.falseColor()
        fc.inputImage = image
        fc.color0 = shadow
        fc.color1 = high
        guard let toned = fc.outputImage else { return image }

        // Blend at splitAmount using a soft-light wash so it tints rather
        // than replaces.
        let dissolve = CIFilter.colorMatrix()
        dissolve.inputImage = toned
        dissolve.aVector = CIVector(x: 0, y: 0, z: 0, w: CGFloat(p.splitAmount))
        guard let washed = dissolve.outputImage else { return image }

        let blend = CIFilter.softLightBlendMode()
        blend.inputImage = washed
        blend.backgroundImage = image
        return blend.outputImage ?? image
    }

    private func halation(_ image: CIImage, _ p: FilmProfile, extent: CGRect) -> CIImage {
        // Isolate highlights, bloom them, tint warm red/orange, screen back.
        let isolate = CIFilter.toneCurve()
        isolate.inputImage = image
        isolate.point0 = CGPoint(x: 0.0, y: 0.0)
        isolate.point1 = CGPoint(x: 0.55, y: 0.0)
        isolate.point2 = CGPoint(x: 0.72, y: 0.10)
        isolate.point3 = CGPoint(x: 0.88, y: 0.55)
        isolate.point4 = CGPoint(x: 1.0, y: 1.0)
        guard let highs = isolate.outputImage else { return image }

        let tint = CIFilter.colorMatrix()
        tint.inputImage = highs
        tint.rVector = CIVector(x: 1.0, y: 0.30, z: 0.10, w: 0)
        tint.gVector = CIVector(x: 0, y: 0.42, z: 0.05, w: 0)
        tint.bVector = CIVector(x: 0, y: 0.05, z: 0.28, w: 0)
        tint.aVector = CIVector(x: 0, y: 0, z: 0, w: CGFloat(min(1.0, p.halation)))
        guard let tinted = tint.outputImage else { return image }

        let blur = CIFilter.gaussianBlur()
        blur.inputImage = tinted.clampedToExtent()
        blur.radius = Float(max(extent.width, extent.height)) * 0.012 * (0.6 + p.halation)
        guard let bloom = blur.outputImage?.cropped(to: extent) else { return image }

        let screen = CIFilter.screenBlendMode()
        screen.inputImage = bloom
        screen.backgroundImage = image
        return screen.outputImage ?? image
    }

    private func vignette(_ image: CIImage, _ p: FilmProfile, extent: CGRect) -> CIImage {
        let f = CIFilter.vignetteEffect()
        f.inputImage = image
        f.center = CGPoint(x: extent.midX, y: extent.midY)
        f.radius = Float(min(extent.width, extent.height) * 0.85)
        f.intensity = p.vignette
        f.falloff = 0.5
        return f.outputImage ?? image
    }

    private func grain(_ image: CIImage, _ p: FilmProfile, _ adj: FilmAdjustments, extent: CGRect) -> CIImage {
        let amount = max(0, p.grain * (1 + adj.grain) + max(0, adj.grain) * 0.05)
        guard amount > 0.001 else { return image }

        guard let noise = CIFilter.randomGenerator().outputImage else { return image }
        // Desaturate to monochrome grain and centre it on mid-grey.
        let desat = CIFilter.colorControls()
        desat.inputImage = noise
        desat.saturation = 0
        desat.contrast = 1.0
        // Scale noise so mid-grey (0.5) is the neutral, strength = amount.
        let scale = CIFilter.colorMatrix()
        scale.inputImage = desat.outputImage
        let a = CGFloat(min(0.6, amount))
        scale.rVector = CIVector(x: a, y: 0, z: 0, w: 0)
        scale.gVector = CIVector(x: 0, y: a, z: 0, w: 0)
        scale.bVector = CIVector(x: 0, y: 0, z: a, w: 0)
        scale.aVector = CIVector(x: 0, y: 0, z: 0, w: 1)
        scale.biasVector = CIVector(x: 0.5 * (1 - a), y: 0.5 * (1 - a), z: 0.5 * (1 - a), w: 0)
        guard let grainLayer = scale.outputImage?.cropped(to: extent) else { return image }

        let blend = CIFilter.overlayBlendMode()
        blend.inputImage = grainLayer
        blend.backgroundImage = image
        return blend.outputImage ?? image
    }

    // MARK: - Helpers

    private func ciColor(_ rgb: SIMD3<Float>, base: CGFloat) -> CIColor {
        CIColor(red: base + CGFloat(rgb.x), green: base + CGFloat(rgb.y), blue: base + CGFloat(rgb.z))
    }
}
