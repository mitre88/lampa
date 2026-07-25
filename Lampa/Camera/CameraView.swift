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
        ZStack {
            MetalPreviewView(renderer: model.renderer)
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
