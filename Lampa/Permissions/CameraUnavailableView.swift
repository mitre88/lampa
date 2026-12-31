//
//  CameraUnavailableView.swift
//  Lampa
//
//  What Lampa shows when it can't reach a camera — a designed state with a
//  little personality, not a dead end. Covers both "permission denied" and
//  "no camera on this device" (e.g. the Simulator).
//

import SwiftUI

struct CameraUnavailableView: View {
    enum Reason { case denied, noCamera }
    let reason: Reason
    let onOpenGallery: () -> Void

    var body: some View {
        ZStack {
            Palette.filmBlack.ignoresSafeArea()
            Palette.lampGlow.opacity(0.35).ignoresSafeArea()

            GeometryReader { geo in
                if let fold = geo.fold, fold.splits {
                    FoldSplit(fold: fold) { explanation } second: { actions }
                } else {
                    VStack(spacing: 20) {
                        explanation
                        actions
                            .padding(.top, 6)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
        }
    }

    private var explanation: some View {
        VStack(spacing: 20) {
            ApertureMark(openness: 0.18, glow: false)
                .frame(width: 88, height: 88)
                .opacity(0.9)

            VStack(spacing: 8) {
                Text(title)
                    .font(.system(size: 22, weight: .bold))
                    .foregroundStyle(Palette.ink)
                Text(message)
                    .font(.system(size: 15))
                    .foregroundStyle(Palette.inkSecondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, 40)
            }
        }
    }

    private var actions: some View {
        VStack(spacing: 12) {
            if reason == .denied {
                Button(action: openSystemSettings) {
                    actionLabel("Open Settings")
                }
            }
            Button(action: onOpenGallery) {
                Text("View film strip")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(Palette.amber)
                    .padding(.vertical, 14)
                    .frame(maxWidth: .infinity)
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .strokeBorder(Palette.chromeStroke)
                    )
            }
        }
        .padding(.horizontal, 40)
    }

    private func actionLabel(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 16, weight: .semibold))
            .foregroundStyle(Palette.filmBlack)
            .padding(.vertical, 15)
            .frame(maxWidth: .infinity)
            .background(Palette.amber, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private var title: String {
        switch reason {
        case .denied: return "Camera access is off"
        case .noCamera: return "No camera here"
        }
    }

    private var message: String {
        switch reason {
        case .denied:
            return "Halation needs the camera to shoot. Turn it on in Settings and your film looks will be waiting."
        case .noCamera:
            return "This device doesn't have a camera Halation can use. You can still browse and manage your film strip."
        }
    }

    private func openSystemSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        UIApplication.shared.open(url)
    }
}
