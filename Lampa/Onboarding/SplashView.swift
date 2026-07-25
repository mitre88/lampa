//
//  SplashView.swift
//  Lampa
//
//  The aperture blinks open and the wordmark settles in. Shown once at
//  launch.
//

import SwiftUI

struct SplashView: View {
    var onFinish: () -> Void

    @State private var openness: CGFloat = 0
    @State private var wordmarkOpacity: CGFloat = 0
    @State private var wordmarkOffset: CGFloat = 14
    @State private var glowScale: CGFloat = 0.6

    var body: some View {
        ZStack {
            Palette.filmBlack.ignoresSafeArea()
            Palette.lampGlow
                .scaleEffect(glowScale)
                .opacity(0.9)
                .ignoresSafeArea()

            VStack(spacing: 26) {
                ApertureMark(openness: openness)
                    .frame(width: 128, height: 128)
                    .shadow(color: Palette.amber.opacity(0.4), radius: 30)

                VStack(spacing: 8) {
                    Text("Halation")
                        .font(.lampaWordmark(46))
                        .foregroundStyle(Palette.ink)
                        .tracking(1)
                    Text("Shoot on film")
                        .meterLabel(size: 12, tracking: 4)
                        .foregroundStyle(Palette.amber)
                }
                .opacity(wordmarkOpacity)
                .offset(y: wordmarkOffset)
            }
        }
        .task {
            withAnimation(.easeOut(duration: 0.9)) {
                openness = 1
                glowScale = 1.05
            }
            withAnimation(.spring(response: 0.6, dampingFraction: 0.8).delay(0.45)) {
                wordmarkOpacity = 1
                wordmarkOffset = 0
            }
            try? await Task.sleep(for: .seconds(1.9))
            onFinish()
        }
    }
}
