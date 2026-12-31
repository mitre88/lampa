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

    #if DEBUG
    func installScreenshotFixtures() {
        guard ScreenshotMode.current != nil else { return }

        struct Fixture {
            let id: UUID
            let name: String
            let profileID: String
        }

        let fixtures: [Fixture] = [
            Fixture(id: UUID(uuidString: "A1000000-0000-4000-8000-000000000001")!,
                    name: "sample_portrait.png", profileID: "emulsion"),
            Fixture(id: UUID(uuidString: "A1000000-0000-4000-8000-000000000002")!,
                    name: "sample_street.png", profileID: "nocturne"),
            Fixture(id: UUID(uuidString: "A1000000-0000-4000-8000-000000000003")!,
                    name: "sample_nature.png", profileID: "vivid"),
            Fixture(id: UUID(uuidString: "A1000000-0000-4000-8000-000000000004")!,
                    name: "sample_interior.png", profileID: "faded"),
            Fixture(id: UUID(uuidString: "A1000000-0000-4000-8000-000000000005")!,
                    name: "sample_stilllife.png", profileID: "silver"),
            Fixture(id: UUID(uuidString: "A1000000-0000-4000-8000-000000000006")!,
                    name: "sample_desk.png", profileID: "pixel")
        ]

        for capture in captures {
            try? FileManager.default.removeItem(at: assetURL(for: capture))
            try? FileManager.default.removeItem(at: thumbURL(for: capture))
        }

        let calendar = Calendar(identifier: .gregorian)
        let baseDate = calendar.date(from: DateComponents(
            timeZone: TimeZone(secondsFromGMT: 0),
            year: 2026,
            month: 7,
            day: 24,
            hour: 19,
            minute: 41
        ))!

        captures = fixtures.enumerated().compactMap { index, fixture in
            let sourceURL = ScreenshotMode.fixturesDirectory.appendingPathComponent(fixture.name)
            guard let image = UIImage(contentsOfFile: sourceURL.path),
                  let data = image.jpegData(compressionQuality: 0.94) else { return nil }

            let assetName = "\(fixture.id.uuidString).jpg"
            let thumbName = "\(fixture.id.uuidString)_thumb.jpg"
            try? data.write(to: capturesDir.appendingPathComponent(assetName), options: .atomic)

            if let thumbnail = downsample(image, to: 500),
               let thumbnailData = thumbnail.jpegData(compressionQuality: 0.8) {
                try? thumbnailData.write(
                    to: capturesDir.appendingPathComponent(thumbName),
                    options: .atomic
                )
            }

            return Capture(
                id: fixture.id,
                date: baseDate.addingTimeInterval(TimeInterval(-index * 540)),
                profileID: fixture.profileID,
                isVideo: false,
                assetFileName: assetName,
                thumbFileName: thumbName
            )
        }
        persist()
    }
    #endif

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
