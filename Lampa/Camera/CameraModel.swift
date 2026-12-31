//
//  CameraModel.swift
//  Lampa
//
//  The main-actor brain of the viewfinder. It owns the (off-main) controller
//  and preview renderer, translates user intent into capture commands, and
//  turns capture results into saved frames. All AVFoundation threading lives
//  behind the controller; this type stays simple and observable.
//

import SwiftUI
import AVFoundation
import CoreImage
import Photos
import Observation

@MainActor
@Observable
final class CameraModel {

    enum Availability: Sendable { case configuring, ready, denied, unavailable }

    // Live state
    var availability: Availability = .configuring
    var selectedIndex: Int = 1               // default to "Emulsion"
    var adjustments = FilmAdjustments.neutral
    var mode: CameraController.Mode = .photo
    var isRecording = false
    var controlsExpanded = true
    var torchOn = false
    var flashOverlay = false
    var errorMessage: String?
    var showRollEmptyPrompt = false
    var recentThumbnail: UIImage?

    let renderer = PreviewRenderer()
    let profiles = FilmProfile.all

    private let controller = CameraController()
    private var settings: AppSettings?
    private var store: CaptureStore?
    private var didConfigure = false

    // Rotation of the preview and everything captured from it.
    @ObservationIgnored private var captureDevice: AVCaptureDevice?
    @ObservationIgnored private weak var previewLayer: CALayer?
    @ObservationIgnored private var rotation: AVCaptureDevice.RotationCoordinator?
    @ObservationIgnored private var rotationObservation: NSKeyValueObservation?

    var selectedProfile: FilmProfile { profiles[min(selectedIndex, profiles.count - 1)] }

    // MARK: - Lifecycle

    func configure(settings: AppSettings, store: CaptureStore) {
        self.settings = settings
        self.store = store

        #if DEBUG
        if ScreenshotMode.current != nil {
            store.installScreenshotFixtures()
        }
        #endif

        recentThumbnail = store.latestThumbnail

        #if DEBUG
        if let screenshotMode = ScreenshotMode.current, screenshotMode.isCamera {
            configureForScreenshot(screenshotMode)
            return
        }
        #endif

        if let idx = profiles.firstIndex(where: { $0.id == settings.lastProfileID }) {
            selectedIndex = idx
        }
        guard !didConfigure else { return }
        didConfigure = true

        controller.renderer = renderer
        controller.updateLook(profile: selectedProfile, adjust: adjustments)
        wireCallbacks()

        controller.requestAuthorizationAndConfigure { [weak self] result in
            Task { @MainActor in
                guard let self else { return }
                switch result {
                case .ready:
                    self.availability = .ready
                    self.controller.start()
                case .denied: self.availability = .denied
                case .unavailable: self.availability = .unavailable
                }
            }
        }
    }

    #if DEBUG
    private func configureForScreenshot(_ screenshotMode: ScreenshotMode) {
        if let index = profiles.firstIndex(where: { $0.id == screenshotMode.profileID }) {
            selectedIndex = index
        }
        if screenshotMode == .cameraSilverFineTune {
            adjustments.grain = 0.35
        }
        settings?.rollEnabled = true
        settings?.rollSize = 24
        settings?.rollRemaining = 17
        mode = screenshotMode == .cameraNocturneVideo ? .video : .photo
        controlsExpanded = true
        availability = .ready
        renderer.updateLook(profile: selectedProfile, adjust: adjustments)

        let fixtureURL = ScreenshotMode.fixturesDirectory
            .appendingPathComponent(screenshotMode.fixtureName)
        if let image = CIImage(contentsOf: fixtureURL) {
            renderer.enqueue(rawFrame: image)
        }
    }
    #endif

    func appDidBecomeActive() {
        guard availability == .ready else { return }
        controller.start()
    }

    func appWillResignActive() {
        if isRecording { controller.stopRecording() }
        controller.stop()
    }

    private func wireCallbacks() {
        controller.onPhoto = { [weak self] captured in
            Task { @MainActor in self?.handlePhoto(captured) }
        }
        controller.onVideo = { [weak self] url in
            Task { @MainActor in self?.handleVideo(url) }
        }
        controller.onRecordingStateChange = { [weak self] recording in
            Task { @MainActor in self?.isRecording = recording }
        }
        controller.onDeviceChange = { [weak self] deviceID in
            Task { @MainActor in
                self?.captureDevice = AVCaptureDevice(uniqueID: deviceID)
                self?.followRotation()
            }
        }
        controller.onError = { [weak self] message in
            Task { @MainActor in
                self?.errorMessage = message
                withAnimation(.easeIn(duration: 0.18)) { self?.flashOverlay = false }
            }
        }
    }

    // MARK: - Rotation

    func attachPreview(_ layer: CALayer) {
        previewLayer = layer
        followRotation()
    }

    /// Follows the angle that keeps the image upright in the window. It needs
    /// both the camera and the layer, so it starts over when either changes.
    private func followRotation() {
        rotationObservation = nil
        guard let captureDevice, let previewLayer else { return }
        let coordinator = AVCaptureDevice.RotationCoordinator(device: captureDevice, previewLayer: previewLayer)
        rotation = coordinator
        controller.setRotationAngle(coordinator.videoRotationAngleForHorizonLevelPreview)
        rotationObservation = coordinator.observe(\.videoRotationAngleForHorizonLevelPreview, options: .new) { [controller] _, change in
            guard let angle = change.newValue else { return }
            controller.setRotationAngle(angle)
        }
    }

    // MARK: - Look

    func selectProfile(_ index: Int) {
        guard index != selectedIndex, profiles.indices.contains(index) else { return }
        selectedIndex = index
        settings?.lastProfileID = selectedProfile.id
        controller.updateLook(profile: selectedProfile, adjust: adjustments)
        if settings?.shutterHaptics ?? true { Haptics.detent() }
    }

    func setGrain(_ value: Float) {
        adjustments.grain = value
        controller.updateLook(profile: selectedProfile, adjust: adjustments)
    }

    func setContrast(_ value: Float) {
        adjustments.contrast = value
        controller.updateLook(profile: selectedProfile, adjust: adjustments)
    }

    func setMode(_ newMode: CameraController.Mode) {
        guard newMode != mode else { return }
        mode = newMode
        controller.setMode(newMode)
        Haptics.detent()
    }

    func toggleTorch() {
        torchOn.toggle()
        controller.setTorch(torchOn)
    }

    func switchCamera() {
        controller.switchCamera()
        Haptics.advance()
    }

    // MARK: - Capture

    func primaryAction() {
        guard availability == .ready else { return }

        if let settings, settings.rollEnabled, settings.rollRemaining <= 0 {
            showRollEmptyPrompt = true
            Haptics.warning()
            return
        }

        switch mode {
        case .photo:
            if settings?.shutterHaptics ?? true { Haptics.shutter() }
            withAnimation(.easeOut(duration: 0.06)) { flashOverlay = true }
            controller.capturePhoto()
        case .video:
            if isRecording { controller.stopRecording() }
            else { controller.startRecording(); Haptics.shutter() }
        }
    }

    func reloadRoll() {
        guard let settings else { return }
        var roll = settings.roll
        roll.reload()
        settings.roll = roll
        showRollEmptyPrompt = false
        Haptics.success()
    }

    // MARK: - Results

    private func handlePhoto(_ captured: CapturedPhoto) {
        withAnimation(.easeIn(duration: 0.18)) { flashOverlay = false }
        store?.addPhoto(captured.image, profileID: captured.profileID)
        recentThumbnail = store?.latestThumbnail
        advanceRoll()
        if settings?.saveToPhotos ?? true { saveToPhotos(image: captured.image) }
    }

    private func handleVideo(_ url: URL) {
        let thumb = firstFrame(of: url)
        store?.addVideo(url, profileID: selectedProfile.id, thumbnail: thumb)
        recentThumbnail = store?.latestThumbnail
        advanceRoll()
        if settings?.saveToPhotos ?? true { saveVideoToPhotos(url: url) }
    }

    private func advanceRoll() {
        guard let settings, settings.rollEnabled else { return }
        var roll = settings.roll
        roll.advance()
        settings.roll = roll
        if roll.isEmpty { Haptics.warning() } else { Haptics.advance() }
    }

    // MARK: - Photos library

    private func saveToPhotos(image cgImage: CGImage) {
        let data = UIImage(cgImage: cgImage).jpegData(compressionQuality: 0.95)
        PHPhotoLibrary.requestAuthorization(for: .addOnly) { status in
            guard status == .authorized || status == .limited, let data else { return }
            PHPhotoLibrary.shared().performChanges {
                let request = PHAssetCreationRequest.forAsset()
                request.addResource(with: .photo, data: data, options: nil)
            }
        }
    }

    private func saveVideoToPhotos(url: URL) {
        PHPhotoLibrary.requestAuthorization(for: .addOnly) { status in
            guard status == .authorized || status == .limited else { return }
            PHPhotoLibrary.shared().performChanges {
                PHAssetCreationRequest.creationRequestForAssetFromVideo(atFileURL: url)
            }
        }
    }

    private func firstFrame(of url: URL) -> CGImage? {
        let asset = AVURLAsset(url: url)
        let generator = AVAssetImageGenerator(asset: asset)
        generator.appliesPreferredTrackTransform = true
        generator.maximumSize = CGSize(width: 800, height: 800)
        return try? generator.copyCGImage(at: CMTime(seconds: 0.1, preferredTimescale: 600), actualTime: nil)
    }
}
