//
//  PreviewRenderer.swift
//  Lampa
//
//  A Metal-backed live viewfinder. Raw frames arrive on the capture queue;
//  the film look is applied at draw time on the GPU so changing profiles or
//  grain updates the preview instantly. Everything degrades to a calm black
//  surface when Metal or a camera is unavailable, so it never crashes in the
//  Simulator.
//

import MetalKit
import CoreImage
import SwiftUI

nonisolated final class PreviewRenderer: NSObject, MTKViewDelegate, @unchecked Sendable {

    private let commandQueue: MTLCommandQueue?
    private let context = FilmEngine.shared.context
    private let colorSpace = CGColorSpace(name: CGColorSpace.sRGB)!

    private let lock = NSLock()
    private var latestFrame: CIImage?
    private var profile = FilmProfile.all[0]
    private var adjust = FilmAdjustments.neutral

    let device: MTLDevice?

    override init() {
        device = MTLCreateSystemDefaultDevice()
        commandQueue = device?.makeCommandQueue()
        super.init()
    }

    func enqueue(rawFrame: CIImage) {
        lock.lock(); latestFrame = rawFrame; lock.unlock()
    }

    func updateLook(profile: FilmProfile, adjust: FilmAdjustments) {
        lock.lock(); self.profile = profile; self.adjust = adjust; lock.unlock()
    }

    func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) {}

    func draw(in view: MTKView) {
        guard let commandQueue,
              let drawable = view.currentDrawable,
              let buffer = commandQueue.makeCommandBuffer() else { return }

        lock.lock()
        let frame = latestFrame
        let p = profile
        let a = adjust
        lock.unlock()

        let dw = view.drawableSize.width
        let dh = view.drawableSize.height
        guard dw > 0, dh > 0 else { return }

        guard let frame else {
            // Nothing to show yet — clear to film black.
            clear(drawable: drawable, buffer: buffer)
            return
        }

        let graded = FilmEngine.shared.process(frame, profile: p, adjust: a)

        // Aspect-fill the drawable.
        let src = graded.extent
        guard src.width > 0, src.height > 0 else { clear(drawable: drawable, buffer: buffer); return }
        let scale = max(dw / src.width, dh / src.height)
        let scaled = graded.transformed(by: CGAffineTransform(scaleX: scale, y: scale))
        let sx = scaled.extent
        let tx = (dw - sx.width) / 2 - sx.minX
        let ty = (dh - sx.height) / 2 - sx.minY
        let centered = scaled.transformed(by: CGAffineTransform(translationX: tx, y: ty))

        context.render(
            centered,
            to: drawable.texture,
            commandBuffer: buffer,
            bounds: CGRect(x: 0, y: 0, width: dw, height: dh),
            colorSpace: colorSpace
        )
        buffer.present(drawable)
        buffer.commit()
    }

    private func clear(drawable: CAMetalDrawable, buffer: MTLCommandBuffer) {
        let black = CIImage(color: CIColor(red: 0.047, green: 0.047, blue: 0.055))
            .cropped(to: CGRect(x: 0, y: 0, width: drawable.texture.width, height: drawable.texture.height))
        context.render(black, to: drawable.texture, commandBuffer: buffer,
                       bounds: black.extent, colorSpace: colorSpace)
        buffer.present(drawable)
        buffer.commit()
    }
}

struct MetalPreviewView: UIViewRepresentable {
    let renderer: PreviewRenderer
    /// Reports the layer once it is on screen, which is when its rotation is known.
    var onSurface: (CALayer) -> Void = { _ in }

    final class Surface: MTKView {
        var onSurface: (CALayer) -> Void = { _ in }

        override func didMoveToWindow() {
            super.didMoveToWindow()
            if window != nil { onSurface(layer) }
        }
    }

    func makeUIView(context: Context) -> MTKView {
        let view = Surface(frame: .zero, device: renderer.device)
        view.onSurface = onSurface
        view.delegate = renderer
        view.colorPixelFormat = .bgra8Unorm
        view.framebufferOnly = false
        view.isOpaque = true
        view.backgroundColor = .black
        view.contentMode = .scaleAspectFill
        view.preferredFramesPerSecond = 30
        view.isPaused = false
        view.enableSetNeedsDisplay = false
        return view
    }

    func updateUIView(_ uiView: MTKView, context: Context) {}
}
