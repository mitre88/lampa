//
//  FineTuneBar.swift
//  Lampa
//
//  Manual fine-tuning of grain and contrast, riding on a scanner-style
//  spectrum track. A tactile glass puck you drag; the readout updates live.
//

import SwiftUI

struct FineTuneBar: View {
    @Binding var grain: Float      // -1 … 1
    @Binding var contrast: Float   // -1 … 1

    enum Param: String, CaseIterable { case grain = "Grain", contrast = "Contrast" }
    @State private var param: Param = .grain

    var body: some View {
        VStack(spacing: 12) {
            HStack {
                ForEach(Param.allCases, id: \.self) { p in
                    Button {
                        withAnimation(.snappy) { param = p }
                        Haptics.detent()
                    } label: {
                        Text(p.rawValue)
                            .meterLabel(size: 10, tracking: 1.4)
                            .foregroundStyle(param == p ? Palette.filmBlack : Palette.inkSecondary)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background {
                                if param == p {
                                    Capsule().fill(Palette.amber)
                                }
                            }
                    }
                    .buttonStyle(.plain)
                }
                Spacer()
                Text(readout)
                    .font(.lampaMeter(12, weight: .bold))
                    .foregroundStyle(Palette.ink)
                    .contentTransition(.numericText())
                    .monospacedDigit()
            }

            SpectrumSlider(value: binding)
                .frame(height: 26)
        }
    }

    private var binding: Binding<Float> {
        param == .grain ? $grain : $contrast
    }

    private var readout: String {
        let v = param == .grain ? grain : contrast
        let scaled = Int((v * 100).rounded())
        return (scaled > 0 ? "+" : "") + "\(scaled)"
    }
}

private struct SpectrumSlider: View {
    @Binding var value: Float // -1 … 1

    var body: some View {
        GeometryReader { geo in
            let width = geo.size.width
            let puck: CGFloat = 22
            let usable = width - puck
            let x = CGFloat((value + 1) / 2) * usable

            ZStack(alignment: .leading) {
                Capsule()
                    .fill(LinearGradient(colors: Palette.spectrum, startPoint: .leading, endPoint: .trailing))
                    .frame(height: 6)
                    .opacity(0.85)
                    .frame(maxHeight: .infinity)

                // Center detent tick.
                Rectangle()
                    .fill(Palette.ink.opacity(0.5))
                    .frame(width: 1.5, height: 12)
                    .offset(x: usable / 2 + puck / 2 - 0.75)

                Circle()
                    .fill(Palette.ink)
                    .frame(width: puck, height: puck)
                    .overlay(Circle().strokeBorder(Palette.chromeStroke, lineWidth: 1))
                    .shadow(color: .black.opacity(0.4), radius: 4, y: 1)
                    .offset(x: x)
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { g in
                        let raw = min(max(0, g.location.x - puck / 2), usable)
                        var newValue = Float(raw / usable) * 2 - 1
                        if abs(newValue) < 0.05 { newValue = 0 } // snap to center
                        if abs(newValue - value) > 0.001 { Haptics.detent() }
                        value = newValue
                    }
            )
        }
        .accessibilityElement()
        .accessibilityLabel("Fine tune")
        .accessibilityValue("\(Int((value * 100).rounded()))")
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: value = min(1, value + 0.1)
            case .decrement: value = max(-1, value - 0.1)
            default: break
            }
        }
    }
}
