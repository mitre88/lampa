//
//  Capture.swift
//  Lampa
//
//  Metadata for a single developed frame. The pixels live on disk; this is
//  the index entry.
//

import Foundation

struct Capture: Identifiable, Codable, Equatable, Hashable, Sendable {
    let id: UUID
    let date: Date
    let profileID: String
    let isVideo: Bool
    let assetFileName: String
    let thumbFileName: String

    var profile: FilmProfile { FilmProfile.profile(id: profileID) }
}
