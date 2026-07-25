//
//  RootView.swift
//  Lampa
//
//  Splash → first-run onboarding → camera.
//

import SwiftUI

struct RootView: View {
    @Environment(AppSettings.self) private var settings
    @State private var showSplash = true

    var body: some View {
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
}
