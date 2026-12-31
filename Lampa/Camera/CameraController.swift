//
//  CameraController.swift
//  Lampa
//
//  Owns the AVCaptureSession and lives entirely off the main actor. All
//  session mutation happens on a private serial queue; results are handed
//  back through @Sendable callbacks that hop to the main actor themselves.
//  Every path is defensive: on a device with no camera (e.g. the Simulator)
//  the controller reports `.unavailable` and never touches a nil device.
//

import AVFoundation
import CoreImage
import UIKit

/// A captured still, already graded at full resolution. CGImage is not
/// Sendable, so it rides across concurrency domains in an unchecked box.
struct CapturedPhoto: @unchecked Sendable {
    let image: CGImage
    let profileID: String
}

nonisolated final class CameraController: NSObject, @unchecked Sendable {

    enum Availability: Sendable { case ready, denied, unavailable }
    enum Mode: Sendable { case photo, video }

    let session = AVCaptureSession()

    private let sessionQueue = DispatchQueue(label: "com.mitre88.lampa.session")
    private let videoQueue = DispatchQueue(label: "com.mitre88.lampa.video", qos: .userInitiated)
    private let processingQueue = DispatchQueue(label: "com.mitre88.lampa.process", qos: .userInitiated)

    private let photoOutput = AVCapturePhotoOutput()
    private let videoDataOutput = AVCaptureVideoDataOutput()
    private let movieOutput = AVCaptureMovieFileOutput()
    private var deviceInput: AVCaptureDeviceInput?
    private var audioInput: AVCaptureDeviceInput?

    private var currentMode: Mode = .photo
    private var currentPosition: AVCaptureDevice.Position = .back
    private var configured = false
    /// Turns the sensor's image upright in the window. A portrait iPhone always
    /// uses 90; on iPhone Duo it depends on how the open device is held.
    private var rotationAngle: CGFloat = 90

    // Look state, guarded because it is read on the video queue.
    private let lookLock = NSLock()
    private var lookProfile = FilmProfile.all[0]
    private var lookAdjust = FilmAdjustments.neutral

    /// The live preview surface pulls raw frames from here.
    weak var renderer: PreviewRenderer?

    // Callbacks — set by the model; invoked off-main, they hop to the
    // main actor internally.
    var onPhoto: (@Sendable (CapturedPhoto) -> Void)?
    var onVideo: (@Sendable (URL) -> Void)?
    var onRecordingStateChange: (@Sendable (Bool) -> Void)?
    var onError: (@Sendable (String) -> Void)?
    /// Hands over the camera's unique ID, because the device itself can't change threads.
    var onDeviceChange: (@Sendable (String) -> Void)?

    // MARK: - Look

    func updateLook(profile: FilmProfile, adjust: FilmAdjustments) {
        lookLock.lock()
        lookProfile = profile
        lookAdjust = adjust
        lookLock.unlock()
        renderer?.updateLook(profile: profile, adjust: adjust)
    }

    private func currentLook() -> (FilmProfile, FilmAdjustments) {
        lookLock.lock(); defer { lookLock.unlock() }
        return (lookProfile, lookAdjust)
    }

    // MARK: - Authorisation & configuration

    func requestAuthorizationAndConfigure(completion: @escaping @Sendable (Availability) -> Void) {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            configureIfPossible(completion: completion)
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { [weak self] granted in
                guard let self else { completion(.unavailable); return }
                if granted { self.configureIfPossible(completion: completion) }
                else { completion(.denied) }
            }
        case .denied, .restricted:
            completion(.denied)
        @unknown default:
            completion(.denied)
        }
    }

    private func configureIfPossible(completion: @escaping @Sendable (Availability) -> Void) {
        sessionQueue.async { [weak self] in
            guard let self else { completion(.unavailable); return }
            guard AVCaptureDevice.default(for: .video) != nil else {
                // No camera hardware (Simulator). Bail cleanly.
                completion(.unavailable)
                return
            }
            let ok = self.configureSession()
            completion(ok ? .ready : .unavailable)
        }
    }

    private func configureSession() -> Bool {
        guard !configured else { return true }
        session.beginConfiguration()
        session.sessionPreset = .photo

        guard let device = camera(for: currentPosition) ?? AVCaptureDevice.default(for: .video),
              let input = try? AVCaptureDeviceInput(device: device),
              session.canAddInput(input) else {
            session.commitConfiguration()
            return false
        }
        session.addInput(input)
        deviceInput = input

        // Preview data output — always present.
        videoDataOutput.videoSettings = [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA]
        videoDataOutput.alwaysDiscardsLateVideoFrames = true
        videoDataOutput.setSampleBufferDelegate(self, queue: videoQueue)
        if session.canAddOutput(videoDataOutput) { session.addOutput(videoDataOutput) }

        if session.canAddOutput(photoOutput) {
            session.addOutput(photoOutput)
            photoOutput.maxPhotoQualityPrioritization = .quality
        }

        configureConnections()
        session.commitConfiguration()
        configured = true
        onDeviceChange?(device.uniqueID)
        return true
    }

    private func camera(for position: AVCaptureDevice.Position) -> AVCaptureDevice? {
        let discovery = AVCaptureDevice.DiscoverySession(
            deviceTypes: [.builtInWideAngleCamera, .builtInDualCamera, .builtInTripleCamera],
            mediaType: .video,
            position: position
        )
        return discovery.devices.first
    }

    private func configureConnections() {
        for output in [videoDataOutput as AVCaptureOutput, photoOutput, movieOutput] {
            guard let connection = output.connection(with: .video) else { continue }
            if connection.isVideoRotationAngleSupported(rotationAngle) {
                connection.videoRotationAngle = rotationAngle
            }
            if connection === videoDataOutput.connection(with: .video),
               connection.isVideoMirroringSupported {
                connection.automaticallyAdjustsVideoMirroring = false
                connection.isVideoMirrored = (currentPosition == .front)
            }
        }
    }

    func setRotationAngle(_ angle: CGFloat) {
        sessionQueue.async { [weak self] in
            guard let self, angle != self.rotationAngle else { return }
            self.rotationAngle = angle
            // A clip keeps the angle it started with; the next one picks this up.
            guard self.configured, !self.movieOutput.isRecording else { return }
            self.configureConnections()
        }
    }

    // MARK: - Running

    func start() {
        sessionQueue.async { [weak self] in
            guard let self, self.configured, !self.session.isRunning else { return }
            self.session.startRunning()
        }
    }

    func stop() {
        sessionQueue.async { [weak self] in
            guard let self, self.session.isRunning else { return }
            self.session.stopRunning()
        }
    }

    // MARK: - Mode

    func setMode(_ mode: Mode) {
        sessionQueue.async { [weak self] in
            guard let self, self.configured, mode != self.currentMode else { return }
            self.session.beginConfiguration()
            switch mode {
            case .video:
                if self.session.outputs.contains(self.photoOutput) { self.session.removeOutput(self.photoOutput) }
                self.attachAudioIfNeeded()
                if self.session.canAddOutput(self.movieOutput) { self.session.addOutput(self.movieOutput) }
                self.session.sessionPreset = .high
            case .photo:
                if self.session.outputs.contains(self.movieOutput) { self.session.removeOutput(self.movieOutput) }
                if self.session.canAddOutput(self.photoOutput) { self.session.addOutput(self.photoOutput) }
                self.session.sessionPreset = .photo
            }
            self.currentMode = mode
            self.configureConnections()
            self.session.commitConfiguration()
        }
    }

    private func attachAudioIfNeeded() {
        guard audioInput == nil,
              let mic = AVCaptureDevice.default(for: .audio),
              let input = try? AVCaptureDeviceInput(device: mic),
              session.canAddInput(input) else { return }
        session.addInput(input)
        audioInput = input
    }

    // MARK: - Capture

    func capturePhoto() {
        sessionQueue.async { [weak self] in
            guard let self else { return }
            guard self.session.isRunning, self.session.outputs.contains(self.photoOutput) else {
                self.onError?("The camera is not ready.")
                return
            }
            let settings = AVCapturePhotoSettings(format: [AVVideoCodecKey: AVVideoCodecType.hevc])
            settings.photoQualityPrioritization = .quality
            if let device = self.deviceInput?.device, device.isFlashAvailable {
                settings.flashMode = .off
            }
            self.photoOutput.capturePhoto(with: settings, delegate: self)
        }
    }

    func startRecording() {
        sessionQueue.async { [weak self] in
            guard let self, self.session.isRunning, self.session.outputs.contains(self.movieOutput),
                  !self.movieOutput.isRecording else { return }
            self.configureConnections()
            let url = FileManager.default.temporaryDirectory
                .appendingPathComponent("lampa-\(UUID().uuidString).mov")
            self.movieOutput.startRecording(to: url, recordingDelegate: self)
            self.onRecordingStateChange?(true)
        }
    }

    func stopRecording() {
        sessionQueue.async { [weak self] in
            guard let self, self.movieOutput.isRecording else { return }
            self.movieOutput.stopRecording()
        }
    }

    // MARK: - Torch & switching

    func switchCamera() {
        sessionQueue.async { [weak self] in
            guard let self, self.configured else { return }
            let newPosition: AVCaptureDevice.Position = (self.currentPosition == .back) ? .front : .back
            guard let device = self.camera(for: newPosition),
                  let newInput = try? AVCaptureDeviceInput(device: device) else { return }
            self.session.beginConfiguration()
            if let old = self.deviceInput { self.session.removeInput(old) }
            if self.session.canAddInput(newInput) {
                self.session.addInput(newInput)
                self.deviceInput = newInput
                self.currentPosition = newPosition
                self.onDeviceChange?(device.uniqueID)
            } else if let old = self.deviceInput {
                self.session.addInput(old)
            }
            self.configureConnections()
            self.session.commitConfiguration()
        }
    }

    func setTorch(_ on: Bool) {
        sessionQueue.async { [weak self] in
            guard let self, let device = self.deviceInput?.device, device.hasTorch,
                  (try? device.lockForConfiguration()) != nil else { return }
            device.torchMode = on ? .on : .off
            device.unlockForConfiguration()
        }
    }
}

// MARK: - Preview frames

nonisolated extension CameraController: AVCaptureVideoDataOutputSampleBufferDelegate {
    func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection) {
        guard let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
        let image = CIImage(cvPixelBuffer: pixelBuffer)
        renderer?.enqueue(rawFrame: image)
    }
}

// MARK: - Photo delegate

nonisolated extension CameraController: AVCapturePhotoCaptureDelegate {
    func photoOutput(_ output: AVCapturePhotoOutput, didFinishProcessingPhoto photo: AVCapturePhoto, error: Error?) {
        if let error {
            onError?("Capture failed: \(error.localizedDescription)")
            return
        }
        guard let data = photo.fileDataRepresentation(), let source = UIImage(data: data)?.cgImageOriented() else {
            onError?("Could not read the captured photo.")
            return
        }
        let (profile, adjust) = currentLook()
        processingQueue.async { [weak self] in
            guard let self else { return }
            let ci = CIImage(cgImage: source)
            guard let graded = FilmEngine.shared.renderCGImage(ci, profile: profile, adjust: adjust) else {
                self.onError?("Could not develop the photo.")
                return
            }
            self.onPhoto?(CapturedPhoto(image: graded, profileID: profile.id))
        }
    }
}

// MARK: - Movie delegate

nonisolated extension CameraController: AVCaptureFileOutputRecordingDelegate {
    func fileOutput(_ output: AVCaptureFileOutput, didFinishRecordingTo outputFileURL: URL,
                    from connections: [AVCaptureConnection], error: Error?) {
        onRecordingStateChange?(false)
        // Picks up a turn that happened while the clip kept its own angle.
        sessionQueue.async { [weak self] in self?.configureConnections() }
        if let error {
            onError?("Recording failed: \(error.localizedDescription)")
            return
        }
        let (profile, adjust) = currentLook()
        processingQueue.async { [weak self] in
            guard let self else { return }
            VideoGrader.grade(url: outputFileURL, profile: profile, adjust: adjust) { graded in
                self.onVideo?(graded ?? outputFileURL)
            }
        }
    }
}

private extension UIImage {
    /// Bake the EXIF orientation into an upright CGImage.
    nonisolated func cgImageOriented() -> CGImage? {
        if imageOrientation == .up, let cg = cgImage { return cg }
        let format = UIGraphicsImageRendererFormat()
        format.scale = scale
        format.opaque = true
        let renderer = UIGraphicsImageRenderer(size: size, format: format)
        let redrawn = renderer.image { _ in draw(in: CGRect(origin: .zero, size: size)) }
        return redrawn.cgImage
    }
}
