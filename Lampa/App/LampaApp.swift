//
//  LampaApp.swift
//  Lampa
//
//  A film-inspired camera for natural, nostalgic photos and videos.
//

import SwiftUI

@main
struct LampaApp: App {
    @State private var settings = AppSettings()
    @State private var store = CaptureStore()

    init() {
        // Dark-first: the camera lives in the dark.
        UINavigationBar.appearance().tintColor = UIColor(Palette.amber)
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(settings)
                .environment(store)
                .preferredColorScheme(.dark)
                .tint(Palette.amber)
        }
    }
}
