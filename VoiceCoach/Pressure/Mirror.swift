import AVFoundation
import SwiftUI
import UIKit

/// The front camera for Mirror: a live preview and nothing else. The capture session has one
/// video input and NO outputs, so no frame is ever recorded, saved or handed to any code.
/// Not main-actor isolated: the session is set up, started and stopped on its own queue.
final class MirrorCamera: @unchecked Sendable {
    let session = AVCaptureSession()
    private let queue = DispatchQueue(label: "com.sithewok.voicecoach.mirror")
    /// Only touched on `queue`.
    private var configured = false

    /// True when the user has already allowed the camera.
    static var isAllowed: Bool {
        AVCaptureDevice.authorizationStatus(for: .video) == .authorized
    }

    /// True when the user has refused the camera (or it is restricted on this iPhone).
    static var isRefused: Bool {
        let status = AVCaptureDevice.authorizationStatus(for: .video)
        return status == .denied || status == .restricted
    }

    /// Asks for the camera if the user has not been asked yet. Returns whether it may be used.
    static func requestAccess() async -> Bool {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized: return true
        case .notDetermined: return await AVCaptureDevice.requestAccess(for: .video)
        default: return false
        }
    }

    /// Starts the preview. Does nothing without permission or without a front camera.
    func start() {
        guard MirrorCamera.isAllowed else { return }
        queue.async { [self] in
            if !configured {
                configured = true
                // The take is recorded by the app's own audio engine. The camera session must
                // leave the shared audio session alone, and it has no audio input.
                session.automaticallyConfiguresApplicationAudioSession = false
                session.beginConfiguration()
                session.sessionPreset = .medium
                if let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .front),
                   let input = try? AVCaptureDeviceInput(device: device),
                   session.canAddInput(input) {
                    session.addInput(input)
                }
                session.commitConfiguration()
            }
            if !session.inputs.isEmpty, !session.isRunning { session.startRunning() }
        }
    }

    func stop() {
        queue.async { [self] in
            if session.isRunning { session.stopRunning() }
        }
    }
}

/// A UIKit view whose layer is the camera preview layer.
final class MirrorPreviewView: UIView {
    override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }

    var previewLayer: AVCaptureVideoPreviewLayer? { layer as? AVCaptureVideoPreviewLayer }
}

/// The live front camera picture, filling its frame. The front camera's preview is mirrored by
/// the system, so it reads like a mirror.
struct MirrorPreview: UIViewRepresentable {
    let session: AVCaptureSession

    func makeUIView(context: Context) -> MirrorPreviewView {
        let view = MirrorPreviewView()
        view.backgroundColor = UIColor.black
        view.previewLayer?.session = session
        view.previewLayer?.videoGravity = .resizeAspectFill
        return view
    }

    func updateUIView(_ uiView: MirrorPreviewView, context: Context) {}
}

/// The mirror as it sits behind the live ribbons: the preview in a rounded frame, dimmed a
/// little so the ribbons stay readable.
struct MirrorBackdrop: View {
    let camera: MirrorCamera

    var body: some View {
        MirrorPreview(session: camera.session)
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).strokeBorder(Theme.nerve.hairline, lineWidth: 1))
            .overlay(Color.black.opacity(0.25).clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous)))
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Mirror: live front camera preview. It is not recorded.")
    }
}
