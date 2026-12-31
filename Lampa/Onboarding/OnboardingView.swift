//
//  OnboardingView.swift
//  Lampa
//
//  A single, confident first-run screen: what Lampa is and the three things
//  that make it feel like film. No carousel to swipe through — get to the
//  viewfinder fast.
//

import SwiftUI

struct OnboardingView: View {
    var onDone: () -> Void
    @State private var appear = false

    private let benefits: [(symbol: String, title: String, detail: String)] = [
        ("film.stack", "Real film looks",
         "Eight hand-built profiles — warm emulsion, teal night stock, silver black & white — applied live and baked in at capture."),
        ("dial.medium", "A roll worth finishing",
         "Load a roll, watch the counter tick down, then develop it. Slow down and shoot with intention — or switch it off."),
        ("photo.on.rectangle.angled", "Photos and video",
         "Capture stills or clips with the same grade, review them on your film strip, and save the keepers to your library.")
    ]

    var body: some View {
        ZStack {
            Palette.filmBlack.ignoresSafeArea()
            Palette.lampGlow.opacity(0.5).ignoresSafeArea()

            GeometryReader { geo in
                if let fold = geo.fold, fold.splits {
                    FoldSplit(fold: fold) {
                        welcome
                            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                            .padding(28)
                    } second: {
                        VStack(spacing: 0) {
                            Spacer(minLength: 0)
                            benefitList
                            Spacer(minLength: 20)
                            startButton
                        }
                        .padding(28)
                    }
                } else {
                    VStack(alignment: .leading, spacing: 0) {
                        Spacer(minLength: 24)
                        welcome
                        benefitList
                            .padding(.top, 34)
                        Spacer(minLength: 20)
                        startButton
                    }
                    .padding(.horizontal, 28)
                    .padding(.vertical, 24)
                }
            }
        }
        .onAppear { withAnimation(.spring(response: 0.6, dampingFraction: 0.85)) { appear = true } }
    }

    private var welcome: some View {
        VStack(alignment: .leading, spacing: 0) {
            ApertureMark(openness: 1)
                .frame(width: 64, height: 64)
                .padding(.bottom, 22)
                .opacity(appear ? 1 : 0)
                .offset(y: appear ? 0 : 12)

            Text("Welcome to Halation")
                .font(.system(size: 34, weight: .bold))
                .foregroundStyle(Palette.ink)
                .fixedSize(horizontal: false, vertical: true)
            Text("A film-inspired camera for natural, nostalgic photos and videos.")
                .font(.system(size: 17))
                .foregroundStyle(Palette.inkSecondary)
                .padding(.top, 6)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var benefitList: some View {
        VStack(spacing: 22) {
            ForEach(Array(benefits.enumerated()), id: \.offset) { index, item in
                BenefitRow(symbol: item.symbol, title: item.title, detail: item.detail)
                    .opacity(appear ? 1 : 0)
                    .offset(y: appear ? 0 : 18)
                    .animation(.spring(response: 0.5, dampingFraction: 0.85).delay(0.15 + Double(index) * 0.08), value: appear)
            }
        }
    }

    private var startButton: some View {
        Button(action: {
            Haptics.success()
            onDone()
        }) {
            Text("Start shooting")
                .font(.system(size: 17, weight: .semibold))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(Palette.amber, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .foregroundStyle(Palette.filmBlack)
        }
        .padding(.bottom, 8)
        .accessibilityHint("Opens the camera")
    }
}

private struct BenefitRow: View {
    let symbol: String
    let title: String
    let detail: String

    var body: some View {
        HStack(alignment: .top, spacing: 16) {
            Image(systemName: symbol)
                .font(.system(size: 22, weight: .medium))
                .foregroundStyle(Palette.amber)
                .frame(width: 40, height: 40)
                .background(Palette.chrome, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(Palette.chromeStroke))

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(Palette.ink)
                Text(detail)
                    .font(.system(size: 14))
                    .foregroundStyle(Palette.inkSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .combine)
    }
}
