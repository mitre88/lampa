// IconGenerator.swift — renders the Lampa app icon (opaque, no alpha).
// Concept: a camera lens whose iris opens onto a warm lamp glow.
// "Lampa" = lamp. Chrome barrel + glowing hexagonal aperture + blade seams.
// Run: swift Tools/IconGenerator.swift <out.png> [size]

import CoreGraphics
import ImageIO
import UniformTypeIdentifiers
import Foundation

let args = CommandLine.arguments
let outPath = args.count > 1 ? args[1] : "AppIcon-1024.png"
let size = args.count > 2 ? Int(args[2]) ?? 1024 : 1024

let cs = CGColorSpace(name: CGColorSpace.sRGB)!
guard let ctx = CGContext(
    data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: 0,
    space: cs, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
) else { fatalError("no context") }

let S = CGFloat(size)
let c = CGPoint(x: S/2, y: S/2)
func col(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat, _ a: CGFloat = 1) -> CGColor {
    CGColor(colorSpace: cs, components: [r, g, b, a])!
}
func pt(_ radius: CGFloat, _ angle: CGFloat) -> CGPoint {
    CGPoint(x: c.x + radius * cos(angle), y: c.y + radius * sin(angle))
}

// 1. Background — warm charcoal gradient (never a flat void).
let bg = CGGradient(colorsSpace: cs, colors: [
    col(0.10, 0.09, 0.08), col(0.04, 0.035, 0.03)
] as CFArray, locations: [0, 1])!
ctx.drawLinearGradient(bg, start: CGPoint(x: 0, y: S), end: CGPoint(x: 0, y: 0), options: [])

// 2. Atmosphere — soft warm bloom behind the lens.
let atmo = CGGradient(colorsSpace: cs, colors: [
    col(0.95, 0.66, 0.28, 0.5), col(0.55, 0.34, 0.12, 0.16), col(0.05, 0.04, 0.03, 0.0)
] as CFArray, locations: [0, 0.5, 1])!
ctx.drawRadialGradient(atmo, startCenter: c, startRadius: 0, endCenter: c, endRadius: S*0.6, options: [])

let Rbarrel = S * 0.40
let r = S * 0.165                 // aperture opening radius
let hexRot = CGFloat.pi / 6       // flat-top hexagon

// 3. Lens barrel — brushed graphite disk.
ctx.saveGState()
ctx.addEllipse(in: CGRect(x: c.x - Rbarrel, y: c.y - Rbarrel, width: Rbarrel*2, height: Rbarrel*2))
ctx.clip()
let barrel = CGGradient(colorsSpace: cs, colors: [
    col(0.27, 0.27, 0.29), col(0.16, 0.16, 0.18), col(0.08, 0.08, 0.09)
] as CFArray, locations: [0, 0.6, 1])!
ctx.drawRadialGradient(barrel, startCenter: CGPoint(x: c.x, y: c.y + Rbarrel*0.18), startRadius: 0,
                       endCenter: c, endRadius: Rbarrel, options: [])
ctx.restoreGState()

// Barrel rings — dark seat + bright metallic highlight.
ctx.addEllipse(in: CGRect(x: c.x - Rbarrel, y: c.y - Rbarrel, width: Rbarrel*2, height: Rbarrel*2))
ctx.setStrokeColor(col(0.02, 0.02, 0.02, 0.9)); ctx.setLineWidth(S*0.02); ctx.strokePath()
let rInner = Rbarrel * 0.9
ctx.addEllipse(in: CGRect(x: c.x - rInner, y: c.y - rInner, width: rInner*2, height: rInner*2))
ctx.setStrokeColor(col(0.42, 0.42, 0.46, 0.7)); ctx.setLineWidth(S*0.006); ctx.strokePath()

// 4. Blade seams — spiral lines from each hexagon vertex to the barrel.
let twist = CGFloat.pi / 9
for i in 0..<6 {
    let a = CGFloat(i) * (.pi/3) + hexRot
    let inner = pt(r, a)
    let outer = pt(rInner * 0.98, a + twist)
    ctx.move(to: inner)
    ctx.addLine(to: outer)
    ctx.setStrokeColor(col(0.06, 0.06, 0.07, 0.95))
    ctx.setLineWidth(S*0.016); ctx.setLineCap(.round); ctx.strokePath()
    // thin bright edge alongside for a metallic blade lip
    let inner2 = pt(r*1.02, a + 0.03)
    let outer2 = pt(rInner * 0.97, a + twist + 0.03)
    ctx.move(to: inner2); ctx.addLine(to: outer2)
    ctx.setStrokeColor(col(0.55, 0.5, 0.45, 0.5))
    ctx.setLineWidth(S*0.004); ctx.strokePath()
}

// 5. The glowing hexagonal opening — the lamp.
let hex = CGMutablePath()
for i in 0..<6 {
    let a = CGFloat(i) * (.pi/3) + hexRot
    let p = pt(r, a)
    if i == 0 { hex.move(to: p) } else { hex.addLine(to: p) }
}
hex.closeSubpath()

ctx.saveGState()
ctx.addPath(hex); ctx.clip()
let core = CGGradient(colorsSpace: cs, colors: [
    col(1.0, 0.99, 0.93), col(1.0, 0.82, 0.45), col(0.93, 0.55, 0.18)
] as CFArray, locations: [0, 0.5, 1])!
ctx.drawRadialGradient(core, startCenter: c, startRadius: 0, endCenter: c, endRadius: r*1.15, options: [])
ctx.restoreGState()

// Hexagon rim — hot lip + a soft outer bloom.
ctx.addPath(hex)
ctx.setStrokeColor(col(1.0, 0.93, 0.74, 0.95)); ctx.setLineWidth(S*0.012); ctx.setLineJoin(.round); ctx.strokePath()
let bloom = CGGradient(colorsSpace: cs, colors: [
    col(1.0, 0.8, 0.4, 0.5), col(1.0, 0.7, 0.3, 0.0)
] as CFArray, locations: [0, 1])!
ctx.drawRadialGradient(bloom, startCenter: c, startRadius: r, endCenter: c, endRadius: r*1.7, options: [])

// 6. Seat vignette.
let vig = CGGradient(colorsSpace: cs, colors: [
    col(0,0,0,0.0), col(0,0,0,0.0), col(0,0,0,0.4)
] as CFArray, locations: [0, 0.72, 1])!
ctx.drawRadialGradient(vig, startCenter: c, startRadius: 0, endCenter: c, endRadius: S*0.72, options: [])

guard let image = ctx.makeImage() else { fatalError("no image") }
let url = URL(fileURLWithPath: outPath)
guard let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil) else {
    fatalError("no dest")
}
CGImageDestinationAddImage(dest, image, nil)
CGImageDestinationFinalize(dest)
print("wrote \(outPath) @ \(size)")
