//
//  ModeToggle.swift
//  Lampa
//
//  PHOTO / VIDEO — the mode switch at the base of the chrome. The active
//  mode glows amber with a sliding indicator.
//

import SwiftUI

struct ModeToggle: View {
    let mode: CameraController.Mode
    let onSelect: (CameraController.Mode) -> Void
    @Namespace private var ns

    var body: some View {
        HStack(spacing: 8) {
            item(.photo, "Photo")
            item(.video, "Video")
        }
        .padding(4)
    }

    @ViewBuilder
    private func item(_ target: CameraController.Mode, _ title: String) -> some View {
        let active = mode == target
        Button {
            onSelect(target)
        } label: {
            Text(title)
                .meterLabel(size: 12, tracking: 2)
                .foregroundStyle(active ? Palette.filmBlack : Palette.inkSecondary)
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background {
                    if active {
                        Capsule()
                            .fill(Palette.amber)
                            .matchedGeometryEffect(id: "modePill", in: ns)
                    }
                }
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(active ? [.isSelected, .isButton] : .isButton)
    }
}
