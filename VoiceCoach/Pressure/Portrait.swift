import AVFoundation
import CoreImage
import SwiftUI
import UIKit
import Vision

/// Talking Portrait: a public-domain portrait of the person whose speech is being read, with the
/// speaker's own eyes and mouth, taken live from the front camera, laid over the portrait's.
/// The drawing itself is in PortraitComposer.swift.
/// Nothing from the camera is recorded, saved or sent: each frame is looked at in memory for
/// the eyes and mouth and then dropped.

enum Portraits {
    static let all: [Portrait] = {
        guard let url = Bundle.main.url(forResource: "portraits", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let list = try? JSONDecoder().decode([Portrait].self, from: data) else { return [] }
        return list.filter { image(for: $0) != nil }
    }()

    /// The portrait for a piece's author, if there is one.
    static func portrait(for piece: Piece?) -> Portrait? {
        guard let author = piece?.author else { return nil }
        return all.first { $0.authors.contains(author) }
    }

    /// The picture, read once and kept: the record screen asks for it on every redraw.
    static func image(for portrait: Portrait) -> UIImage? {
        if let kept = cache.object(forKey: portrait.id as NSString) { return kept }
        guard let url = Bundle.main.url(forResource: "portrait-\(portrait.id)", withExtension: "jpg"),
              let image = UIImage(contentsOfFile: url.path) else { return nil }
        cache.setObject(image, forKey: portrait.id as NSString)
        return image
    }

    private static let cache = NSCache<NSString, UIImage>()
}

/// The front camera for Talking Portrait. Unlike Mirror's camera it hands frames to code: each
/// one is searched for a face, the eyes and mouth are laid on the portrait, and the frame is
/// dropped. Nothing is kept but the latest finished picture, in memory, for the screen.
final class PortraitCamera: NSObject, ObservableObject, AVCaptureVideoDataOutputSampleBufferDelegate, @unchecked Sendable {
    /// The portrait wearing the speaker's eyes and mouth. Nil until a face is found.
    @MainActor @Published private(set) var picture: CGImage?
    /// Cleared at once by `stop()`, so a frame still being drawn cannot put the eyes and mouth
    /// back on the portrait after the take has ended.
    @MainActor private var live = false

    private let session = AVCaptureSession()
    private let queue = DispatchQueue(label: "com.sithewok.voicecoach.portrait")
    /// Only touched on `queue`.
    private var configured = false
    private var running = false
    private var lastFrame: CFTimeInterval = 0
    private var composer: PortraitComposer?
    private var composerFor: String?
    private var steadier = FaceSteadier()
    /// A finished picture is on its way to the screen; frames wait until it has arrived.
    private var handing = false
    private let sequence = VNSequenceRequestHandler()
    private let context = CIContext(options: [.cacheIntermediates: false])
    /// Frames are looked at no more often than this. Well under the camera's 30 a second, so a
    /// frame that arrives a little late does not cause the next one to be skipped.
    private static let frameGap = 1.0 / 40.0

    @MainActor func start(_ portrait: Portrait) {
        live = true
        #if targetEnvironment(simulator)
        queue.async { [self] in
            prepare(portrait)
            standIn()
        }
        #else
        guard MirrorCamera.isAllowed else { return }
        queue.async { [self] in
            prepare(portrait)
            if !configured {
                configured = true
                configure()
            }
            running = true
            if !session.inputs.isEmpty, !session.isRunning { session.startRunning() }
        }
        #endif
    }

    @MainActor func stop() {
        live = false
        picture = nil
        queue.async { [self] in
            running = false
            steadier.reset()
            if session.isRunning { session.stopRunning() }
        }
    }

    /// Only on `queue`. Sets up the drawing for this portrait, once.
    private func prepare(_ portrait: Portrait) {
        guard composerFor != portrait.id else { return }
        composer = nil
        composerFor = portrait.id
        steadier.reset()
        guard let url = Bundle.main.url(forResource: "portrait-\(portrait.id)", withExtension: "jpg"),
              let still = CIImage(contentsOf: url) else { return }
        composer = PortraitComposer(portrait: portrait, picture: still, context: context)
    }

    /// Only on `queue`.
    private func configure() {
        // The take is recorded by the app's own audio engine; the camera leaves the audio alone.
        session.automaticallyConfiguresApplicationAudioSession = false
        session.beginConfiguration()
        // 720p keeps the eyes and mouth sharp once they are enlarged onto the portrait.
        if session.canSetSessionPreset(.hd1280x720) {
            session.sessionPreset = .hd1280x720
        } else if session.canSetSessionPreset(.vga640x480) {
            session.sessionPreset = .vga640x480
        }
        if let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .front),
           let input = try? AVCaptureDeviceInput(device: device),
           session.canAddInput(input) {
            session.addInput(input)
        }
        let output = AVCaptureVideoDataOutput()
        output.alwaysDiscardsLateVideoFrames = true
        output.videoSettings = [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA]
        output.setSampleBufferDelegate(self, queue: queue)
        if session.canAddOutput(output) {
            session.addOutput(output)
            if let connection = output.connection(with: .video) {
                // Upright, and mirrored like Mirror, so a wink on the left shows on the left.
                if connection.isVideoRotationAngleSupported(90) { connection.videoRotationAngle = 90 }
                if connection.isVideoMirroringSupported {
                    connection.automaticallyAdjustsVideoMirroring = false
                    connection.isVideoMirrored = true
                }
            }
        }
        session.commitConfiguration()
    }

    func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection) {
        guard running, !handing, let composer, let buffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
        let now = CACurrentMediaTime()
        guard now - lastFrame >= Self.frameGap else { return }
        lastFrame = now
        let frame = CIImage(cvPixelBuffer: buffer)
        let request = VNDetectFaceLandmarksRequest()
        do {
            try sequence.perform([request], on: frame, orientation: .up)
        } catch {
            #if DEBUG
            NSLog("TalkingPortrait: face search failed: %@", String(describing: error))
            #endif
            return
        }
        // A frame with no face, or one the steadier doubts, keeps the last picture.
        guard let found = FacePoints(request.results ?? [], imageSize: frame.extent.size),
              let steady = steadier.take(found) else { return }
        guard let made = composer.compose(frame: frame, face: steady) else { return }
        handing = true
        Task { @MainActor in
            if self.live { self.picture = made }
            self.queue.async { self.handing = false }
        }
    }

    #if targetEnvironment(simulator)
    /// The simulator has no camera, and its face search is unreliable without the neural engine:
    /// Mark Twain's portrait stands in for the camera, with the eyes and mouth the Mac measured.
    /// Only on `queue`.
    private func standIn() {
        guard let composer,
              let twain = Portraits.all.first(where: { $0.id == "twain" }),
              let url = Bundle.main.url(forResource: "portrait-twain", withExtension: "jpg"),
              let still = CIImage(contentsOf: url) else { return }
        let side = still.extent.width
        func point(_ f: PortraitFeature) -> CGPoint { CGPoint(x: f.x * side, y: (1 - f.y) * side) }
        let points = FacePoints(leftEye: point(twain.leftEye), rightEye: point(twain.rightEye), mouth: point(twain.mouth))
        guard let made = composer.compose(frame: still, face: points) else { return }
        Task { @MainActor in if self.live { self.picture = made } }
    }
    #endif
}

/// The portrait, wearing the speaker's eyes and mouth once the camera has found a face, as a
/// square filling the space it is given.
struct TalkingPortrait: View {
    let portrait: Portrait
    let image: UIImage
    @ObservedObject var camera: PortraitCamera

    var body: some View {
        GeometryReader { geometry in
            let side = min(geometry.size.width, geometry.size.height)
            Group {
                if let picture = camera.picture {
                    Image(decorative: picture, scale: 1).resizable().interpolation(.high)
                } else {
                    Image(uiImage: image).resizable().interpolation(.high)
                }
            }
            .frame(width: side, height: side)
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).strokeBorder(Theme.nerve.hairline, lineWidth: 1))
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Talking Portrait: \(portrait.name), with your eyes and mouth from the front camera. It is not recorded.")
    }
}
