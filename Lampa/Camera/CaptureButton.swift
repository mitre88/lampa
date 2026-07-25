//
//  CaptureButton.swift
//  Lampa
//
//  The shutter. A tactile ring that fills white for stills and morphs into a
//  pulsing stop button while recording.
//

import SwiftUI

struct CaptureButton: View {
    let mode: CameraController.Mode
    let isRecording: Bool
    let enabled: Bool
    let action: () -> Void

    @State private var pressed = false
    @State private var pulse = false

    private let outer: CGFloat = 78

    var body: some View {
        Button(action: action) {
            ZStack {
                Circle()
                    .strokeBorder(Palette.ink.opacity(enabled ? 0.9 : 0.35), lineWidth: 4)
                    .frame(width: outer, height: outer)

                innerShape
                    .frame(width: innerSize, height: innerSize)
                    .scaleEffect(pressed ? 0.86 : 1)
            }
            .frame(width: outer + 8, height: outer + 8)
            .contentShape(Circle())
            .scaleEffect(isRecording ? 1.0 : (pulse ? 1.0 : 1.0))
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
        .simultaneousGesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in withAnimation(.easeOut(duration: 0.12)) { pressed = true } }
                .onEnded { _ in withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) { pressed = false } }
        )
        .onChange(of: isRecording) { _, recording in
            pulse = recording
        }
        .accessibilityLabel(mode == .photo ? "Take photo" : (isRecording ? "Stop recording" : "Start recording"))
    }

    @ViewBuilder
    private var innerShape: some View {
        switch mode {
        case .photo:
            Circle().fill(Palette.ink.opacity(enabled ? 1 : 0.4))
        case .video:
            RoundedRectangle(cornerRadius: isRecording ? 8 : 30, style: .continuous)
                .fill(Palette.record)
                .overlay {
                    if isRecording {
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .stroke(Palette.record.opacity(0.5), lineWidth: 8)
                            .scaleEffect(pulse ? 1.35 : 1)
                            .opacity(pulse ? 0 : 0.8)
                            .animation(.easeOut(duration: 1).repeatForever(autoreverses: false), value: pulse)
                    }
                }
        }
    }

    private var innerSize: CGFloat {
        switch mode {
        case .photo: return outer - 16
        case .video: return isRecording ? 34 : outer - 22
        }
    }
}
