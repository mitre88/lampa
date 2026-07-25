//
//  ApertureMark.swift
//  Lampa
//
//  The brand mark: a six-blade iris that opens onto a warm lamp glow — the
//  camera and the light in one symbol. Drawn with Canvas so it scales
//  perfectly and can animate its opening.
//

import SwiftUI

struct ApertureMark: View {
    /// 0 = fully closed, 1 = fully open.
    var openness: CGFloat = 1
    var bladeColor: Color = Palette.chrome
    var glow: Bool = true

    var body: some View {
        Canvas { ctx, size in
            let side = min(size.width, size.height)
            let c = CGPoint(x: size.width / 2, y: size.height / 2)
            let R = side * 0.5
            let r = side * (0.10 + 0.30 * (1 - openness)) + side * 0.06

            if glow {
                let glowRect = CGRect(x: c.x - R, y: c.y - R, width: R * 2, height: R * 2)
                ctx.fill(
                    Circle().path(in: glowRect),
                    with: .radialGradient(
                        Gradient(colors: [Palette.amberBright, Palette.amber.opacity(0.35), .clear]),
                        center: c, startRadius: 0, endRadius: R
                    )
                )
            }

            let blades = 6
            let step = (2 * Double.pi) / Double(blades)
            for i in 0..<blades {
                let a0 = Double(i) * step - Double.pi / 2
                let a1 = a0 + step
                var path = Path()
                let start = point(c, R, a0)
                path.move(to: start)
                path.addArc(center: c, radius: R, startAngle: .radians(a0), endAngle: .radians(a1), clockwise: false)
                path.addLine(to: point(c, r, a1))
                path.closeSubpath()

                let shade = i % 2 == 0 ? bladeColor : bladeColor.opacity(0.82)
                ctx.fill(path, with: .color(shade))
                ctx.stroke(path, with: .color(.black.opacity(0.25)), lineWidth: side * 0.004)
            }

            // Inner rim highlight around the opening.
            let openingRect = CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2)
            ctx.stroke(Circle().path(in: openingRect),
                       with: .color(Palette.amberBright.opacity(0.5)),
                       lineWidth: side * 0.01)
        }
        .aspectRatio(1, contentMode: .fit)
    }

    private func point(_ c: CGPoint, _ radius: CGFloat, _ angle: Double) -> CGPoint {
        CGPoint(x: c.x + radius * cos(angle), y: c.y + radius * sin(angle))
    }
}

#Preview {
    ZStack {
        Palette.filmBlack
        ApertureMark(openness: 1)
            .frame(width: 160, height: 160)
    }
    .ignoresSafeArea()
}
