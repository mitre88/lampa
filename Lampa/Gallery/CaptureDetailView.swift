//
//  CaptureDetailView.swift
//  Lampa
//
//  A single developed frame, full-bleed, with its film look, timestamp, share
//  and delete.
//

import SwiftUI
import AVKit

struct CaptureDetailView: View {
    let capture: Capture
    @Environment(CaptureStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    @State private var showDeleteConfirm = false
    @State private var player: AVPlayer?

    var body: some View {
        ZStack {
            Palette.filmBlack.ignoresSafeArea()

            GeometryReader { geo in
                if let fold = geo.fold, fold.splits {
                    FoldSplit(fold: fold) {
                        content
                    } second: {
                        infoBar
                    }
                } else {
                    VStack {
                        content
                            .frame(maxWidth: .infinity)
                        infoBar
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text(capture.profile.name)
                    .meterLabel(size: 12, tracking: 2)
                    .foregroundStyle(Palette.amber)
            }
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    ShareLink(item: store.assetURL(for: capture)) {
                        Label("Share", systemImage: "square.and.arrow.up")
                    }
                    Button(role: .destructive) { showDeleteConfirm = true } label: {
                        Label("Delete", systemImage: "trash")
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
            }
        }
        .confirmationDialog("Delete this frame?", isPresented: $showDeleteConfirm, titleVisibility: .visible) {
            Button("Delete", role: .destructive) {
                store.delete(capture)
                dismiss()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This can't be undone. It won't affect copies already saved to your library.")
        }
        .onAppear(perform: prepareVideoIfNeeded)
        .onDisappear { player?.pause() }
    }

    @ViewBuilder
    private var content: some View {
        if capture.isVideo {
            if let player {
                VideoPlayer(player: player)
                    .aspectRatio(contentMode: .fit)
            } else {
                fallbackImage
            }
        } else {
            fallbackImage
        }
    }

    private var fallbackImage: some View {
        Group {
            if let image = store.fullImage(for: capture) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
            } else {
                ContentUnavailableView("Frame unavailable", systemImage: "photo")
            }
        }
    }

    private var infoBar: some View {
        HStack {
            VStack(alignment: .leading, spacing: 3) {
                Text(capture.profile.name)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Palette.ink)
                Text(capture.date.lampaShort)
                    .font(.lampaMeter(11, weight: .medium))
                    .foregroundStyle(Palette.inkSecondary)
            }
            Spacer()
            Image(systemName: capture.isVideo ? "video.fill" : "photo.fill")
                .foregroundStyle(Palette.amber)
        }
        .padding(.horizontal, 22)
        .padding(.vertical, 16)
    }

    private func prepareVideoIfNeeded() {
        guard capture.isVideo else { return }
        player = AVPlayer(url: store.assetURL(for: capture))
    }
}
