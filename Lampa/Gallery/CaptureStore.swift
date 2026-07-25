//
//  CaptureStore.swift
//  Lampa
//
//  The film-strip archive. Developed frames are written to the app's
//  Documents directory with a small JSON index; thumbnails are downsampled
//  once so the gallery scrolls smoothly.
//

import SwiftUI
import UIKit
import ImageIO
import UniformTypeIdentifiers

@MainActor
@Observable
final class CaptureStore {
    private(set) var captures: [Capture] = []

    private let capturesDir: URL
    private let indexURL: URL

    init() {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        capturesDir = docs.appendingPathComponent("Captures", isDirectory: true)
        indexURL = capturesDir.appendingPathComponent("index.json")
        try? FileManager.default.createDirectory(at: capturesDir, withIntermediateDirectories: true)
        load()
    }

    var isEmpty: Bool { captures.isEmpty }

    // MARK: - Adding

    @discardableResult
    func addPhoto(_ cgImage: CGImage, profileID: String) -> Capture? {
        let id = UUID()
        let assetName = "\(id.uuidString).jpg"
        let thumbName = "\(id.uuidString)_thumb.jpg"
        let image = UIImage(cgImage: cgImage)

        guard let data = image.jpegData(compressionQuality: 0.94) else { return nil }
        let assetURL = capturesDir.appendingPathComponent(assetName)
        try? data.write(to: assetURL, options: .atomic)

        if let thumb = downsample(image, to: 500), let thumbData = thumb.jpegData(compressionQuality: 0.8) {
            try? thumbData.write(to: capturesDir.appendingPathComponent(thumbName), options: .atomic)
        }

        let capture = Capture(id: id, date: .now, profileID: profileID, isVideo: false,
                              assetFileName: assetName, thumbFileName: thumbName)
        captures.insert(capture, at: 0)
        persist()
        return capture
    }

    @discardableResult
    func addVideo(_ url: URL, profileID: String, thumbnail: CGImage?) -> Capture? {
        let id = UUID()
        let assetName = "\(id.uuidString).mov"
        let thumbName = "\(id.uuidString)_thumb.jpg"
        let dest = capturesDir.appendingPathComponent(assetName)
        try? FileManager.default.removeItem(at: dest)
        do { try FileManager.default.copyItem(at: url, to: dest) } catch { return nil }

        if let thumbnail, let thumbData = UIImage(cgImage: thumbnail).jpegData(compressionQuality: 0.8) {
            try? thumbData.write(to: capturesDir.appendingPathComponent(thumbName), options: .atomic)
        }

        let capture = Capture(id: id, date: .now, profileID: profileID, isVideo: true,
                              assetFileName: assetName, thumbFileName: thumbName)
        captures.insert(capture, at: 0)
        persist()
        return capture
    }

    // MARK: - Access

    func assetURL(for capture: Capture) -> URL {
        capturesDir.appendingPathComponent(capture.assetFileName)
    }

    func thumbURL(for capture: Capture) -> URL {
        capturesDir.appendingPathComponent(capture.thumbFileName)
    }

    func thumbnail(for capture: Capture) -> UIImage? {
        UIImage(contentsOfFile: thumbURL(for: capture).path)
    }

    func fullImage(for capture: Capture) -> UIImage? {
        guard !capture.isVideo else { return thumbnail(for: capture) }
        return UIImage(contentsOfFile: assetURL(for: capture).path)
    }

    var latestThumbnail: UIImage? {
        guard let first = captures.first else { return nil }
        return thumbnail(for: first)
    }

    // MARK: - Deletion

    func delete(_ capture: Capture) {
        try? FileManager.default.removeItem(at: assetURL(for: capture))
        try? FileManager.default.removeItem(at: thumbURL(for: capture))
        captures.removeAll { $0.id == capture.id }
        persist()
    }

    // MARK: - Persistence

    private func load() {
        guard let data = try? Data(contentsOf: indexURL),
              let decoded = try? JSONDecoder().decode([Capture].self, from: data) else { return }
        captures = decoded
    }

    private func persist() {
        guard let data = try? JSONEncoder().encode(captures) else { return }
        try? data.write(to: indexURL, options: .atomic)
    }

    private func downsample(_ image: UIImage, to maxPixel: CGFloat) -> UIImage? {
        guard let data = image.jpegData(compressionQuality: 1),
              let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixel
        ]
        guard let cg = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else { return nil }
        return UIImage(cgImage: cg)
    }
}
