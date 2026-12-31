//
//  CameraView.swift
//  Lampa
//
//  The viewfinder. A full-bleed live preview under floating glass chrome:
//  the exposure counter and settings up top, the film controls below.
//

import SwiftUI

struct CameraView: View {
    @Environment(AppSettings.self) private var settings
    @Environment(CaptureStore.self) private var store
    @Environment(\.scenePhase) private var scenePhase

    @State private var model = CameraModel()
    @State private var showGallery = false
    @State private var showSettings = false

    var body: some View {
        ZStack {
            Palette.filmBlack.ignoresSafeArea()

            switch model.availability {
            case .ready, .configuring:
                viewfinder
            case .denied:
                CameraUnavailableView(reason: .denied, onOpenGallery: { showGallery = true })
            case .unavailable:
                CameraUnavailableView(reason: .noCamera, onOpenGallery: { showGallery = true })
            }
        }
        .statusBarHidden(true)
        .onFirstAppear { model.configure(settings: settings, store: store) }
        .onChange(of: scenePhase) { _, phase in
            switch phase {
            case .active: model.appDidBecomeActive()
            case .background, .inactive: model.appWillResignActive()
            @unknown default: break
            }
        }
        .sheet(isPresented: $showGallery) {
            GalleryView().environment(store)
        }
        .sheet(isPresented: $showSettings) {
            SettingsView().environment(settings)
        }
        .confirmationDialog("This roll is finished", isPresented: $model.showRollEmptyPrompt, titleVisibility: .visible) {
            Button("Develop & reload") { model.reloadRoll() }
            Button("Turn off film roll") { settings.rollEnabled = false; model.showRollEmptyPrompt = false }
            Button("Not now", role: .cancel) { }
        } message: {
            Text("You've used every exposure. Develop the roll to review your shots, then load a fresh one.")
        }
    }

    private var viewfinder: some View {
        GeometryReader { geo in
            if let fold = geo.fold, fold.splits {
                unfoldedViewfinder(fold, width: geo.size.width)
            } else {
                fullScreenViewfinder
            }
        }
    }

    /// iPhone Duo unfolded: the whole frame on one side of the fold, the
    /// controls on the other, so neither covers the picture.
    private func unfoldedViewfinder(_ fold: Fold, width: CGFloat) -> some View {
        FoldSplit(fold: viewfinderSplit(fold, width: width)) {
            VStack(spacing: 14) {
                topBar
                Spacer(minLength: 0)
                MetalPreviewView(renderer: model.renderer, onSurface: model.attachPreview)
                    .overlay {
                        if model.flashOverlay { Color.white.transition(.opacity) }
                    }
                    .aspectRatio(frameAspect(isLandscape: fold.isVertical), contentMode: .fit)
                    .clipShape(RoundedRectangle(cornerRadius: Metrics.cornerSmall, style: .continuous))
                Spacer(minLength: 0)
            }
            .padding(18)
        } second: {
            VStack {
                Spacer(minLength: 0)
                CameraControlsView(model: model, onOpenGallery: { showGallery = true })
                Spacer(minLength: 0)
            }
        }
    }

    /// Lying flat, a picture can cross the middle: the frame takes the width the
    /// controls don't need. Folding brings everything back to its own side.
    private func viewfinderSplit(_ fold: Fold, width: CGFloat) -> Fold {
        guard fold.isVertical, !fold.isActive else { return fold }
        return Fold(isVertical: true, first: max(fold.first, width - 350), gap: 0, isActive: false)
    }

    /// What the sensor records: 4:3 for stills, 16:9 for video.
    private func frameAspect(isLandscape: Bool) -> CGFloat {
        let aspect: CGFloat = model.mode == .video ? 16 / 9 : 4 / 3
        return isLandscape ? aspect : 1 / aspect
    }

    private var fullScreenViewfinder: some View {
        ZStack {
            MetalPreviewView(renderer: model.renderer, onSurface: model.attachPreview)
                .ignoresSafeArea()

            // Shutter flash.
            if model.flashOverlay {
                Color.white.ignoresSafeArea().transition(.opacity)
            }

            VStack(spacing: 0) {
                topBar
                    .padding(.horizontal, 18)
                    .padding(.top, 6)
                    .background(
                        LinearGradient(colors: [Palette.filmBlack.opacity(0.6), .clear],
                                       startPoint: .top, endPoint: .bottom)
                        .ignoresSafeArea(edges: .top)
                    )
                Spacer()
                CameraControlsView(model: model, onOpenGallery: { showGallery = true })
            }
        }
    }

    private var topBar: some View {
        HStack(spacing: 10) {
            iconButton("gearshape", label: "Settings") { showSettings = true }
            iconButton(model.torchOn ? "bolt.fill" : "bolt.slash",
                       label: "Torch",
                       tint: model.torchOn ? Palette.amber : Palette.ink) {
                model.toggleTorch()
            }
            Spacer()
            Button {
                if settings.rollEnabled && settings.rollRemaining <= 0 { model.showRollEmptyPrompt = true }
            } label: {
                RollCounterView(remaining: settings.rollRemaining, size: settings.rollSize, enabled: settings.rollEnabled)
            }
            .buttonStyle(.plain)
        }
    }

    private func iconButton(_ symbol: String, label: String, tint: Color = Palette.ink, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(tint)
                .frame(width: 40, height: 40)
                .lampaGlassCapsule()
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }
}
