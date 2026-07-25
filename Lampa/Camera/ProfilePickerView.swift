//
//  ProfilePickerView.swift
//  Lampa
//
//  The horizontal roll of film looks. Each chip shows a colour swatch and
//  the stock's spec, echoing the printing on a real film box. The selected
//  look glows.
//

import SwiftUI

struct ProfilePickerView: View {
    let profiles: [FilmProfile]
    let selectedIndex: Int
    let onSelect: (Int) -> Void

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(Array(profiles.enumerated()), id: \.element.id) { index, profile in
                        ProfileChip(profile: profile, selected: index == selectedIndex)
                            .id(index)
                            .onTapGesture {
                                withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                                    onSelect(index)
                                    proxy.scrollTo(index, anchor: .center)
                                }
                            }
                    }
                }
                .padding(.horizontal, 18)
                .scrollTargetLayout()
            }
            .scrollTargetBehavior(.viewAligned)
            .onAppear {
                proxy.scrollTo(selectedIndex, anchor: .center)
            }
            .onChange(of: selectedIndex) { _, new in
                withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                    proxy.scrollTo(new, anchor: .center)
                }
            }
        }
    }
}

private struct ProfileChip: View {
    let profile: FilmProfile
    let selected: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            RoundedRectangle(cornerRadius: 5, style: .continuous)
                .fill(LinearGradient(colors: profile.swatch, startPoint: .leading, endPoint: .trailing))
                .frame(height: 10)
                .overlay(
                    RoundedRectangle(cornerRadius: 5, style: .continuous)
                        .strokeBorder(.white.opacity(0.15), lineWidth: 0.5)
                )

            Text(profile.name)
                .font(.lampaMeter(15, weight: .bold))
                .foregroundStyle(selected ? Palette.filmBlack : Palette.ink)

            VStack(alignment: .leading, spacing: 1) {
                Text(profile.grainNote)
                Text(profile.toneNote)
            }
            .font(.lampaMeter(9, weight: .medium))
            .foregroundStyle(selected ? Palette.filmBlack.opacity(0.7) : Palette.inkSecondary)
            .lineLimit(1)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 11)
        .frame(width: 124, alignment: .leading)
        .background {
            if selected {
                RoundedRectangle(cornerRadius: Metrics.cornerMedium, style: .continuous)
                    .fill(Palette.ink)
                    .shadow(color: .black.opacity(0.3), radius: 8, y: 3)
            } else {
                RoundedRectangle(cornerRadius: Metrics.cornerMedium, style: .continuous)
                    .fill(Palette.chrome)
                    .overlay(
                        RoundedRectangle(cornerRadius: Metrics.cornerMedium, style: .continuous)
                            .strokeBorder(Palette.chromeStroke, lineWidth: Metrics.hairline)
                    )
            }
        }
        .scaleEffect(selected ? 1.0 : 0.94)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(profile.name) film look")
        .accessibilityAddTraits(selected ? [.isSelected, .isButton] : .isButton)
    }
}
