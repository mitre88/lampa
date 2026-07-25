//
//  CameraControlsView.swift
//  Lampa
//
//  The camera's lower chrome. A collapsible tray holds the film-look picker
//  and fine-tune controls; below it, the persistent capture row and the
//  photo/video switch.
//

import SwiftUI

struct CameraControlsView: View {
    @Bindable var model: CameraModel
    let onOpenGallery: () -> Void

    var body: some View {
        VStack(spacing: 16) {
            expandToggle

            if model.controlsExpanded {
                VStack(spacing: 16) {
                    ProfilePickerView(
                        profiles: model.profiles,
                        selectedIndex: model.selectedIndex,
                        onSelect: { model.selectProfile($0) }
                    )
                    .frame(height: 78)

                    FineTuneBar(
                        grain: Binding(get: { model.adjustments.grain }, set: { model.setGrain($0) }),
                        contrast: Binding(get: { model.adjustments.contrast }, set: { model.setContrast($0) })
                    )
                    .padding(.horizontal, 18)
                }
                .transition(.asymmetric(
                    insertion: .move(edge: .bottom).combined(with: .opacity),
                    removal: .move(edge: .bottom).combined(with: .opacity)
                ))
            }

            captureRow
                .padding(.horizontal, 24)

            ModeToggle(mode: model.mode, onSelect: { model.setMode($0) })
                .padding(.bottom, 4)
        }
        .padding(.top, 10)
        .padding(.bottom, 8)
        .background {
            LinearGradient(
                colors: [.clear, Palette.filmBlack.opacity(0.55), Palette.filmBlack.opacity(0.92)],
                startPoint: .top, endPoint: .bottom
            )
            .ignoresSafeArea()
        }
    }

    private var expandToggle: some View {
        Button {
            withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) {
                model.controlsExpanded.toggle()
            }
            Haptics.detent()
        } label: {
            Image(systemName: "chevron.compact.down")
                .font(.system(size: 22, weight: .semibold))
                .foregroundStyle(Palette.inkSecondary)
                .rotationEffect(.degrees(model.controlsExpanded ? 0 : 180))
                .frame(width: 44, height: 22)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(model.controlsExpanded ? "Hide film controls" : "Show film controls")
    }

    private var captureRow: some View {
        HStack {
            galleryButton
            Spacer()
            CaptureButton(
                mode: model.mode,
                isRecording: model.isRecording,
                enabled: model.availability == .ready,
                action: { model.primaryAction() }
            )
            Spacer()
            flipButton
        }
    }

    private var galleryButton: some View {
        Button(action: onOpenGallery) {
            ZStack {
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .fill(Palette.chrome)
                    .frame(width: 52, height: 52)
                    .overlay(RoundedRectangle(cornerRadius: 11, style: .continuous).strokeBorder(Palette.chromeStroke))

                if let thumb = model.recentThumbnail {
                    Image(uiImage: thumb)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 52, height: 52)
                        .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 11, style: .continuous).strokeBorder(Palette.chromeStroke))
                } else {
                    Image(systemName: "film.stack")
                        .font(.system(size: 20, weight: .medium))
                        .foregroundStyle(Palette.inkSecondary)
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Open film strip")
    }

    private var flipButton: some View {
        Button {
            model.switchCamera()
        } label: {
            Image(systemName: "arrow.triangle.2.circlepath")
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(Palette.ink)
                .frame(width: 52, height: 52)
                .background(Circle().fill(Palette.chrome))
                .overlay(Circle().strokeBorder(Palette.chromeStroke))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Switch camera")
    }
}
