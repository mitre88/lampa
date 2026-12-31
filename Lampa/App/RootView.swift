//
//  RootView.swift
//  Lampa
//
//  Splash → first-run onboarding → camera.
//

import SwiftUI

#if DEBUG
enum ScreenshotMode: String {
    case onboarding
    case cameraEmulsion = "camera-emulsion"
    case cameraNocturneVideo = "camera-nocturne-video"
    case cameraSilverFineTune = "camera-silver-finetune"
    case gallery
    case detail
    case settings

    static var current: ScreenshotMode? {
        let arguments = ProcessInfo.processInfo.arguments
        guard let flagIndex = arguments.firstIndex(of: "-screenshotState"),
              arguments.indices.contains(flagIndex + 1) else { return nil }
        return ScreenshotMode(rawValue: arguments[flagIndex + 1])
    }

    static var fixturesDirectory: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("ScreenshotFixtures", isDirectory: true)
    }

    var isCamera: Bool {
        self == .cameraEmulsion || self == .cameraNocturneVideo || self == .cameraSilverFineTune
    }

    var profileID: String {
        switch self {
        case .cameraNocturneVideo: return "nocturne"
        case .cameraSilverFineTune: return "silver"
        default: return "emulsion"
        }
    }

    var fixtureName: String {
        switch self {
        case .cameraNocturneVideo: return "sample_street.png"
        case .cameraSilverFineTune: return "sample_stilllife.png"
        default: return "sample_interior.png"
        }
    }
}
#endif

struct RootView: View {
    @Environment(AppSettings.self) private var settings
    @Environment(CaptureStore.self) private var store
    @State private var showSplash = true

    var body: some View {
        #if DEBUG
        if let screenshotMode = ScreenshotMode.current {
            screenshotRoot(for: screenshotMode)
                .task {
                    if !screenshotMode.isCamera {
                        store.installScreenshotFixtures()
                    }
                    if screenshotMode == .settings {
                        settings.rollEnabled = true
                        settings.rollSize = 24
                        settings.rollRemaining = 17
                        settings.saveToPhotos = true
                        settings.dailyReminderEnabled = false
                        settings.shutterHaptics = true
                    }
                }
        } else {
            standardRoot
        }
        #else
        standardRoot
        #endif
    }

    private var standardRoot: some View {
        ZStack {
            Palette.filmBlack.ignoresSafeArea()

            if showSplash {
                SplashView(onFinish: { withAnimation(.easeInOut(duration: 0.5)) { showSplash = false } })
                    .transition(.opacity)
            } else if !settings.hasCompletedOnboarding {
                OnboardingView(onDone: { settings.hasCompletedOnboarding = true })
                    .transition(.opacity)
            } else {
                CameraView()
                    .transition(.opacity)
            }
        }
    }

    #if DEBUG
    @ViewBuilder
    private func screenshotRoot(for mode: ScreenshotMode) -> some View {
        switch mode {
        case .onboarding:
            OnboardingView(onDone: {})
        case .cameraEmulsion, .cameraNocturneVideo, .cameraSilverFineTune:
            CameraView()
        case .gallery:
            GalleryView()
                .environment(store)
        case .detail:
            if let capture = store.captures.first {
                NavigationStack {
                    CaptureDetailView(capture: capture)
                        .environment(store)
                }
            } else {
                ZStack {
                    Palette.filmBlack.ignoresSafeArea()
                    ProgressView()
                        .tint(Palette.amber)
                }
            }
        case .settings:
            SettingsView()
                .environment(settings)
        }
    }
    #endif
}
