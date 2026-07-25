// Screenshots.swift — headless App Store screenshot renderer (macOS).
// Reuses Lampa's real design system + FilmEngine to grade bundled sample
// photos, composites the camera chrome over them, and renders premium
// marketing screenshots at 1320x2868 (iPhone 6.9"), flattened opaque (no
// alpha). Not simulator capture — pure ImageRenderer.
//
// Compile: swiftc -O Tools/Screenshots.swift Lampa/DesignSystem/Theme.swift \
//   Lampa/DesignSystem/Typography.swift Lampa/DesignSystem/ApertureMark.swift \
//   Lampa/Film/FilmProfile.swift Lampa/Film/FilmEngine.swift -o /tmp/lampashots

import SwiftUI
import CoreImage
import ImageIO
import UniformTypeIdentifiers

// MARK: - Image helpers

func loadCG(_ path: String) -> CGImage? {
    guard let src = CGImageSourceCreateWithURL(URL(fileURLWithPath: path) as CFURL, nil),
          let cg = CGImageSourceCreateImageAtIndex(src, 0, nil) else { return nil }
    return cg
}

func grade(_ cg: CGImage, _ profile: FilmProfile) -> CGImage {
    let ci = CIImage(cgImage: cg)
    return FilmEngine.shared.renderCGImage(ci, profile: profile) ?? cg
}

func img(_ cg: CGImage) -> Image {
    Image(decorative: cg, scale: 1, orientation: .up)
}

let SAMPLES = "/Users/dr.alexmitre/Desktop/Lampa/SampleAssets"

// MARK: - Chrome pieces (faithful static reproductions)

struct MeterCapsule: View {
    let systemImage: String
    let text: String
    var alert = false
    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: systemImage)
                .font(.system(size: 22, weight: .bold))
                .foregroundStyle(alert ? Palette.record : Palette.amber)
            Text(text)
                .font(.lampaMeter(24, weight: .bold))
                .foregroundStyle(Palette.ink)
        }
        .padding(.horizontal, 22).padding(.vertical, 15)
        .background(.ultraThinMaterial, in: Capsule())
        .overlay(Capsule().strokeBorder(Palette.chromeStroke, lineWidth: 1))
        .environment(\.colorScheme, .dark)
    }
}

struct GlassCircle: View {
    let systemImage: String
    var tint: Color = Palette.ink
    var body: some View {
        Image(systemName: systemImage)
            .font(.system(size: 30, weight: .semibold))
            .foregroundStyle(tint)
            .frame(width: 78, height: 78)
            .background(.ultraThinMaterial, in: Circle())
            .overlay(Circle().strokeBorder(Palette.chromeStroke, lineWidth: 1))
            .environment(\.colorScheme, .dark)
    }
}

struct ProfileChipStatic: View {
    let profile: FilmProfile
    let selected: Bool
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .fill(LinearGradient(colors: profile.swatch, startPoint: .leading, endPoint: .trailing))
                .frame(height: 20)
            Text(profile.name)
                .font(.lampaMeter(30, weight: .bold))
                .foregroundStyle(selected ? Palette.filmBlack : Palette.ink)
            VStack(alignment: .leading, spacing: 3) {
                Text(profile.grainNote)
                Text(profile.toneNote)
            }
            .font(.lampaMeter(17, weight: .medium))
            .foregroundStyle(selected ? Palette.filmBlack.opacity(0.7) : Palette.inkSecondary)
        }
        .padding(.horizontal, 22).padding(.vertical, 20)
        .frame(width: 246, alignment: .leading)
        .background {
            if selected {
                RoundedRectangle(cornerRadius: 26, style: .continuous).fill(Palette.ink)
            } else {
                RoundedRectangle(cornerRadius: 26, style: .continuous).fill(Palette.chrome)
                    .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous).strokeBorder(Palette.chromeStroke))
            }
        }
        .scaleEffect(selected ? 1 : 0.94)
    }
}

struct SpectrumBar: View {
    let label: String
    let value: Double // -1...1
    var body: some View {
        VStack(spacing: 20) {
            HStack {
                Text("Grain").font(.lampaMeter(20, weight: .semibold)).tracking(1.4)
                    .foregroundStyle(Palette.filmBlack)
                    .padding(.horizontal, 22).padding(.vertical, 11)
                    .background(Capsule().fill(Palette.amber))
                Text("Contrast").font(.lampaMeter(20, weight: .semibold)).tracking(1.4)
                    .foregroundStyle(Palette.inkSecondary)
                    .padding(.horizontal, 22).padding(.vertical, 11)
                Spacer()
                Text(label).font(.lampaMeter(24, weight: .bold)).foregroundStyle(Palette.ink)
            }
            GeometryReader { geo in
                let w = geo.size.width, puck: CGFloat = 44
                let x = CGFloat((value + 1) / 2) * (w - puck)
                ZStack(alignment: .leading) {
                    Capsule().fill(LinearGradient(colors: Palette.spectrum, startPoint: .leading, endPoint: .trailing))
                        .frame(height: 12).frame(maxHeight: .infinity)
                    Circle().fill(Palette.ink).frame(width: puck, height: puck)
                        .overlay(Circle().strokeBorder(Palette.chromeStroke))
                        .shadow(color: .black.opacity(0.4), radius: 5, y: 1)
                        .offset(x: x)
                }
            }
            .frame(height: 44)
        }
    }
}

struct ShutterButton: View {
    var recording = false
    var body: some View {
        ZStack {
            Circle().strokeBorder(Palette.ink.opacity(0.9), lineWidth: 7).frame(width: 148, height: 148)
            if recording {
                RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Palette.record).frame(width: 62, height: 62)
            } else {
                Circle().fill(Palette.ink).frame(width: 122, height: 122)
            }
        }
    }
}

struct ModeToggleStatic: View {
    let video: Bool
    var body: some View {
        HStack(spacing: 14) {
            Text("Photo").font(.lampaMeter(24, weight: .semibold)).tracking(3)
                .foregroundStyle(video ? Palette.inkSecondary : Palette.filmBlack)
                .padding(.horizontal, 30).padding(.vertical, 14)
                .background { if !video { Capsule().fill(Palette.amber) } }
            Text("Video").font(.lampaMeter(24, weight: .semibold)).tracking(3)
                .foregroundStyle(video ? Palette.filmBlack : Palette.inkSecondary)
                .padding(.horizontal, 30).padding(.vertical, 14)
                .background { if video { Capsule().fill(Palette.amber) } }
        }
    }
}

// MARK: - Scenes

struct ViewfinderScene: View {
    let photo: CGImage
    let profiles: [FilmProfile]
    let selected: Int
    let roll: String
    let rollAlert: Bool
    let video: Bool
    let recording: Bool
    let showFineTune: Bool
    let galleryThumb: CGImage?
    let size: CGSize

    var body: some View {
        ZStack {
            img(photo).resizable().scaledToFill()
                .frame(width: size.width, height: size.height).clipped()

            VStack(spacing: 0) {
                LinearGradient(colors: [.black.opacity(0.55), .clear], startPoint: .top, endPoint: .bottom)
                    .frame(height: 220).allowsHitTesting(false)
                Spacer()
            }

            VStack(spacing: 0) {
                HStack(spacing: 14) {
                    GlassCircle(systemImage: "gearshape")
                    GlassCircle(systemImage: "bolt.slash")
                    Spacer()
                    MeterCapsule(systemImage: rollAlert ? "film" : (roll.contains("/") ? "film" : "infinity"),
                                 text: roll, alert: rollAlert)
                }
                .padding(.horizontal, 34).padding(.top, 92)
                Spacer()

                VStack(spacing: 30) {
                    Image(systemName: "chevron.compact.down")
                        .font(.system(size: 40, weight: .semibold)).foregroundStyle(Palette.inkSecondary)

                    ScrollViewReaderless(profiles: profiles, selected: selected)

                    if showFineTune {
                        SpectrumBar(label: "+22", value: 0.22).padding(.horizontal, 40)
                    }

                    HStack {
                        galleryButton
                        Spacer()
                        ShutterButton(recording: recording)
                        Spacer()
                        GlassCircle(systemImage: "arrow.triangle.2.circlepath").frame(width: 100)
                    }
                    .padding(.horizontal, 48)

                    ModeToggleStatic(video: video).padding(.bottom, 8)
                }
                .padding(.bottom, 40)
                .background {
                    LinearGradient(colors: [.clear, Palette.filmBlack.opacity(0.6), Palette.filmBlack.opacity(0.95)],
                                   startPoint: .top, endPoint: .bottom)
                }
            }
        }
        .frame(width: size.width, height: size.height)
        .environment(\.colorScheme, .dark)
    }

    private var galleryButton: some View {
        Group {
            if let galleryThumb {
                img(galleryThumb).resizable().scaledToFill().frame(width: 100, height: 100)
                    .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(Palette.chromeStroke))
            } else {
                RoundedRectangle(cornerRadius: 20, style: .continuous).fill(Palette.chrome).frame(width: 100, height: 100)
            }
        }
    }
}

// A static, non-scrolling profile row that shows the selected chip centered.
struct ScrollViewReaderless: View {
    let profiles: [FilmProfile]
    let selected: Int
    var body: some View {
        HStack(spacing: 18) {
            ForEach(Array(profiles.enumerated()), id: \.offset) { i, p in
                ProfileChipStatic(profile: p, selected: i == selected)
            }
        }
        .padding(.horizontal, 34)
        .frame(maxWidth: .infinity, alignment: .center)
    }
}

struct BeforeAfterScene: View {
    let before: CGImage
    let after: CGImage
    let beforeName: String
    let afterName: String
    let size: CGSize
    var body: some View {
        ZStack {
            img(before).resizable().scaledToFill().frame(width: size.width, height: size.height).clipped()
            img(after).resizable().scaledToFill().frame(width: size.width, height: size.height).clipped()
                .mask(alignment: .trailing) {
                    Rectangle().frame(width: size.width / 2)
                }
            Rectangle().fill(Palette.ink).frame(width: 3).frame(maxHeight: .infinity)
            HStack {
                tag(beforeName)
                Spacer()
                tag(afterName)
            }
            .padding(.horizontal, 46)
            .frame(maxHeight: .infinity, alignment: .bottom)
            .padding(.bottom, 90)
        }
        .frame(width: size.width, height: size.height)
        .environment(\.colorScheme, .dark)
    }
    private func tag(_ t: String) -> some View {
        Text(t).font(.lampaMeter(26, weight: .bold)).tracking(2)
            .foregroundStyle(Palette.ink)
            .padding(.horizontal, 22).padding(.vertical, 12)
            .background(.ultraThinMaterial, in: Capsule())
            .overlay(Capsule().strokeBorder(Palette.chromeStroke))
            .environment(\.colorScheme, .dark)
    }
}

struct GalleryScene: View {
    let tiles: [(CGImage, String, Bool)] // image, look name, isVideo
    let size: CGSize
    var body: some View {
        let cols = 3
        let gap: CGFloat = 8
        let cell = (size.width - gap * CGFloat(cols + 1)) / CGFloat(cols)
        VStack(spacing: 0) {
            HStack {
                Text("Film Strip").font(.system(size: 40, weight: .bold)).foregroundStyle(Palette.ink)
                Spacer()
                Text("Done").font(.system(size: 32, weight: .semibold)).foregroundStyle(Palette.amber)
            }
            .padding(.horizontal, 40).padding(.top, 100).padding(.bottom, 26)

            LazyVGrid(columns: Array(repeating: GridItem(.fixed(cell), spacing: gap), count: cols), spacing: gap) {
                ForEach(Array(tiles.enumerated()), id: \.offset) { _, t in
                    ZStack(alignment: .bottomLeading) {
                        img(t.0).resizable().scaledToFill().frame(width: cell, height: cell).clipped()
                        LinearGradient(colors: [.clear, .black.opacity(0.5)], startPoint: .center, endPoint: .bottom)
                        HStack(spacing: 5) {
                            if t.2 { Image(systemName: "play.fill").font(.system(size: 15, weight: .bold)) }
                            Text(t.1).font(.lampaMeter(16, weight: .bold))
                        }
                        .foregroundStyle(.white).padding(10)
                    }
                    .frame(width: cell, height: cell)
                    .clipShape(RoundedRectangle(cornerRadius: 4))
                }
            }
            .padding(.horizontal, gap)
            Spacer()
        }
        .frame(width: size.width, height: size.height)
        .background(Palette.filmBlack)
        .environment(\.colorScheme, .dark)
    }
}

// MARK: - Marketing frame

struct PhoneMockup<Content: View>: View {
    let content: Content
    let innerSize: CGSize
    let bezel: CGFloat = 22
    var body: some View {
        content
            .frame(width: innerSize.width, height: innerSize.height)
            .clipShape(RoundedRectangle(cornerRadius: 62, style: .continuous))
            .overlay(alignment: .top) {
                Capsule().fill(.black).frame(width: 260, height: 62).padding(.top, 30)
            }
            .padding(bezel)
            .background(
                RoundedRectangle(cornerRadius: 62 + bezel, style: .continuous)
                    .fill(Color(hex: 0x0A0A0C))
                    .overlay(RoundedRectangle(cornerRadius: 62 + bezel, style: .continuous)
                        .strokeBorder(LinearGradient(colors: [.white.opacity(0.28), .white.opacity(0.04)],
                                                     startPoint: .top, endPoint: .bottom), lineWidth: 3))
            )
            .shadow(color: .black.opacity(0.55), radius: 50, y: 24)
    }
}

struct MarketingShot<Content: View>: View {
    let kicker: String
    let headline: String
    let accent: String
    let subhead: String
    let phone: Content

    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(hex: 0x141210), Color(hex: 0x080706)],
                           startPoint: .top, endPoint: .bottom)
            RadialGradient(colors: [Palette.amber.opacity(0.28), .clear],
                           center: .top, startRadius: 0, endRadius: 1200)

            VStack(spacing: 0) {
                VStack(spacing: 18) {
                    Text(kicker.uppercased())
                        .font(.lampaMeter(28, weight: .bold)).tracking(5)
                        .foregroundStyle(Palette.amber)
                    (Text(headline).foregroundStyle(Palette.ink)
                     + Text(accent).foregroundStyle(Palette.amber))
                        .font(.system(size: 86, weight: .bold))
                        .multilineTextAlignment(.center)
                        .lineSpacing(2)
                    Text(subhead)
                        .font(.system(size: 38, weight: .regular))
                        .foregroundStyle(Palette.inkSecondary)
                        .multilineTextAlignment(.center)
                }
                .padding(.horizontal, 90)
                .padding(.top, 150)

                Spacer(minLength: 40)
                phone
                Spacer(minLength: 0)
            }
        }
        .frame(width: 1320, height: 2868)
        .environment(\.colorScheme, .dark)
    }
}

// MARK: - Render

@MainActor
func renderPNG(_ view: some View, to path: String) {
    let renderer = ImageRenderer(content: view.frame(width: 1320, height: 2868))
    renderer.scale = 1
    guard let cg = renderer.cgImage else { print("no cgImage for \(path)"); return }
    let cs = CGColorSpace(name: CGColorSpace.sRGB)!
    guard let ctx = CGContext(data: nil, width: 1320, height: 2868, bitsPerComponent: 8, bytesPerRow: 0,
                              space: cs, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue) else { return }
    ctx.setFillColor(CGColor(red: 0.03, green: 0.03, blue: 0.03, alpha: 1))
    ctx.fill(CGRect(x: 0, y: 0, width: 1320, height: 2868))
    ctx.draw(cg, in: CGRect(x: 0, y: 0, width: 1320, height: 2868))
    guard let out = ctx.makeImage(),
          let dest = CGImageDestinationCreateWithURL(URL(fileURLWithPath: path) as CFURL, UTType.png.identifier as CFString, 1, nil) else { return }
    CGImageDestinationAddImage(dest, out, nil)
    CGImageDestinationFinalize(dest)
    print("wrote \(path)")
}

@main
@MainActor
struct ScreenshotApp {
    static func main() {
        let outDir = "/Users/dr.alexmitre/Desktop/Lampa/screenshots/en/iPhone-6.9"
        try? FileManager.default.createDirectory(atPath: outDir, withIntermediateDirectories: true)

        let inner = CGSize(width: 1016, height: 2156)
        let P = FilmProfile.all

        func profile(_ id: String) -> FilmProfile { FilmProfile.profile(id: id) }
        func load(_ name: String) -> CGImage? { loadCG("\(SAMPLES)/\(name).png") }

        // Load bases (fall back to a neutral gray if missing).
        let desk = load("sample_desk")
        let portrait = load("sample_portrait")
        let street = load("sample_street")
        let nature = load("sample_nature")
        let still = load("sample_stilllife")
        let interior = load("sample_interior")

        guard let street, let nature, let desk, let portrait, let still, let interior else {
            print("MISSING SAMPLE PHOTOS — cannot render"); return
        }

        // 1 — Hero viewfinder (Emulsion), profile picker visible.
        let shot1 = MarketingShot(
            kicker: "Shoot on film",
            headline: "Every photo,\n",
            accent: "developed.",
            subhead: "A film-inspired camera with eight looks applied live — and baked in when you shoot.",
            phone: PhoneMockup(content: ViewfinderScene(
                photo: grade(street, profile("emulsion")),
                profiles: [profile("neutral"), profile("emulsion"), profile("pixel")],
                selected: 1, roll: "18/24", rollAlert: false, video: false, recording: false,
                showFineTune: false, galleryThumb: grade(nature, profile("faded")), size: inner), innerSize: inner)
        )
        renderPNG(shot1, to: "\(outDir)/01_hero.png")

        // 2 — Before / after of a look.
        let shot2 = MarketingShot(
            kicker: "Real looks",
            headline: "Not filters.\n",
            accent: "Film.",
            subhead: "Curves, colour, grain, halation and vignette — a full pipeline behind every profile.",
            phone: PhoneMockup(content: BeforeAfterScene(
                before: grade(nature, profile("neutral")),
                after: grade(nature, profile("nocturne")),
                beforeName: "Neutral", afterName: "Nocturne", size: inner), innerSize: inner)
        )
        renderPNG(shot2, to: "\(outDir)/02_beforeafter.png")

        // 3 — Fine tune.
        let shot3 = MarketingShot(
            kicker: "Fine tune",
            headline: "Dial in the\n",
            accent: "grain.",
            subhead: "Nudge grain and contrast in real time until the frame feels exactly right.",
            phone: PhoneMockup(content: ViewfinderScene(
                photo: grade(desk, profile("vivid")),
                profiles: [profile("faded"), profile("vivid"), profile("cross")],
                selected: 1, roll: "9/24", rollAlert: false, video: false, recording: false,
                showFineTune: true, galleryThumb: grade(street, profile("emulsion")), size: inner), innerSize: inner)
        )
        renderPNG(shot3, to: "\(outDir)/03_finetune.png")

        // 4 — Film roll.
        let shot4 = MarketingShot(
            kicker: "The ritual",
            headline: "Load a roll.\n",
            accent: "Make it count.",
            subhead: "A finite roll and a ticking counter that bring back the joy of shooting with intention.",
            phone: PhoneMockup(content: ViewfinderScene(
                photo: grade(portrait, profile("faded")),
                profiles: [profile("emulsion"), profile("faded"), profile("silver")],
                selected: 1, roll: "3/24", rollAlert: true, video: false, recording: false,
                showFineTune: false, galleryThumb: grade(still, profile("emulsion")), size: inner), innerSize: inner)
        )
        renderPNG(shot4, to: "\(outDir)/04_roll.png")

        // 5 — Gallery / film strip.
        let tiles: [(CGImage, String, Bool)] = [
            (grade(street, profile("emulsion")), "Emulsion", false),
            (grade(nature, profile("nocturne")), "Nocturne", false),
            (grade(portrait, profile("silver")), "Silver", false),
            (grade(desk, profile("vivid")), "Vivid", true),
            (grade(still, profile("cross")), "Cross", false),
            (grade(interior, profile("faded")), "Faded", false),
            (grade(nature, profile("emulsion")), "Emulsion", false),
            (grade(street, profile("pixel")), "Pixel", false),
            (grade(portrait, profile("emulsion")), "Emulsion", true),
            (grade(interior, profile("nocturne")), "Nocturne", false),
            (grade(still, profile("silver")), "Silver", false),
            (grade(desk, profile("faded")), "Faded", false)
        ]
        let shot5 = MarketingShot(
            kicker: "Your archive",
            headline: "One tidy\n",
            accent: "film strip.",
            subhead: "Every frame develops here, tagged with the look you shot it on.",
            phone: PhoneMockup(content: GalleryScene(tiles: tiles, size: inner), innerSize: inner)
        )
        renderPNG(shot5, to: "\(outDir)/05_gallery.png")

        // 6 — Photo & video.
        let shot6 = MarketingShot(
            kicker: "Stills & motion",
            headline: "The same grade,\n",
            accent: "moving.",
            subhead: "Record video with the exact film look you see — baked in, ready to share.",
            phone: PhoneMockup(content: ViewfinderScene(
                photo: grade(interior, profile("silver")),
                profiles: [profile("silver"), profile("nocturne"), profile("cross")],
                selected: 0, roll: "UNLIMITED", rollAlert: false, video: true, recording: true,
                showFineTune: false, galleryThumb: grade(desk, profile("vivid")), size: inner), innerSize: inner)
        )
        renderPNG(shot6, to: "\(outDir)/06_video.png")

        print("DONE")
    }
}
