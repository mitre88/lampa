//
//  GalleryView.swift
//  Lampa
//
//  The film strip — every frame you've developed. A dense, tactile grid with
//  a designed empty state.
//

import SwiftUI

struct GalleryView: View {
    @Environment(CaptureStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    enum Filter: String, CaseIterable {
        case all = "All", photos = "Photos", videos = "Video"
    }
    @State private var filter: Filter = .all

    /// Three across on a phone; four on an open iPhone Duo, so the fold falls between frames.
    private func columns(for width: CGFloat) -> [GridItem] {
        Array(repeating: GridItem(.flexible(), spacing: 3), count: width >= 700 ? 4 : 3)
    }

    private var items: [Capture] {
        switch filter {
        case .all: return store.captures
        case .photos: return store.captures.filter { !$0.isVideo }
        case .videos: return store.captures.filter { $0.isVideo }
        }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Palette.filmBlack.ignoresSafeArea()

                if items.isEmpty {
                    emptyState
                } else {
                    GeometryReader { geo in
                        ScrollView {
                            LazyVGrid(columns: columns(for: geo.size.width), spacing: 3) {
                                ForEach(items) { capture in
                                    NavigationLink(value: capture) {
                                        GalleryCell(capture: capture, thumbnail: store.thumbnail(for: capture))
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(3)
                        }
                    }
                }
            }
            .navigationTitle("Film Strip")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarTitleMenu {
                ForEach(Filter.allCases, id: \.self) { f in
                    Button {
                        withAnimation(.snappy) { filter = f }
                    } label: {
                        Label(f.rawValue, systemImage: symbol(for: f))
                    }
                }
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                        .fontWeight(.semibold)
                }
            }
            .navigationDestination(for: Capture.self) { capture in
                CaptureDetailView(capture: capture).environment(store)
            }
        }
        .tint(Palette.amber)
    }

    private func symbol(for filter: Filter) -> String {
        switch filter {
        case .all: return "square.grid.2x2"
        case .photos: return "photo"
        case .videos: return "video"
        }
    }

    private var emptyState: some View {
        VStack(spacing: 18) {
            ApertureMark(openness: 0.4, glow: false)
                .frame(width: 76, height: 76)
                .opacity(0.85)
            Text("Your film strip is empty")
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(Palette.ink)
            Text("Shoot a few frames and they'll develop here, tagged with the look you used.")
                .font(.system(size: 15))
                .foregroundStyle(Palette.inkSecondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 48)
            Button("Back to camera") { dismiss() }
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(Palette.amber)
                .padding(.top, 4)
        }
    }
}

private struct GalleryCell: View {
    let capture: Capture
    let thumbnail: UIImage?

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            // The square sets the size; the picture fills it without stretching the column.
            Rectangle().fill(Palette.chrome)
                .overlay {
                    if let thumbnail {
                        Image(uiImage: thumbnail)
                            .resizable()
                            .scaledToFill()
                    }
                }
                .clipped()
            LinearGradient(colors: [.clear, .black.opacity(0.5)], startPoint: .center, endPoint: .bottom)

            HStack(spacing: 3) {
                if capture.isVideo {
                    Image(systemName: "play.fill").font(.system(size: 8, weight: .bold))
                }
                Text(capture.profile.name)
                    .font(.lampaMeter(8, weight: .bold))
            }
            .foregroundStyle(.white)
            .padding(5)
        }
        .aspectRatio(1, contentMode: .fit)
        .contentShape(Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(capture.isVideo ? "Video" : "Photo"), \(capture.profile.name) look")
    }
}
