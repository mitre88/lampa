//
//  VideoGrader.swift
//  Lampa
//
//  Bakes the selected film look into a recorded clip. The raw movie is run
//  through an AVMutableVideoComposition that applies the exact same Core
//  Image pipeline used for stills, frame by frame, then exported. This keeps
//  photos and video visually identical.
//
//  Untested on device in this environment (the Simulator has no camera), but
//  written against the standard AVFoundation grading path.
//

import AVFoundation
import CoreImage

enum VideoGrader {

    static func grade(url: URL, profile: FilmProfile, adjust: FilmAdjustments,
                      completion: @escaping @Sendable (URL?) -> Void) {
        let asset = AVURLAsset(url: url)
        let engine = FilmEngine.shared

        let composition = AVMutableVideoComposition(asset: asset) { request in
            // The look sizes its glow and vignette from the frame, so the frame
            // must stay finite: clamping it here makes both radii infinite.
            let output = engine.process(request.sourceImage, profile: profile, adjust: adjust)
            request.finish(with: output, context: nil)
        }

        let outURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("lampa-graded-\(UUID().uuidString).mov")

        guard let export = AVAssetExportSession(asset: asset, presetName: AVAssetExportPresetHighestQuality) else {
            completion(nil); return
        }
        export.outputURL = outURL
        export.outputFileType = .mov
        export.videoComposition = composition
        export.exportAsynchronously {
            switch export.status {
            case .completed: completion(outURL)
            default: completion(nil)
            }
        }
    }
}
