import AVFoundation
import Foundation
import Speech

enum CaptureError: LocalizedError {
    case noInput

    var errorDescription: String? {
        switch self {
        case .noInput: return "No microphone is available right now."
        }
    }
}

/// Owns the audio engine and its input tap. Deliberately NOT main-actor isolated: the tap block runs on
/// an audio thread, so everything it touches is guarded by a lock instead.
final class AudioCapture: @unchecked Sendable {
    private let lock = NSLock()
    private var samples: [Float] = []
    private var sampleRate: Double = 0
    private var level: Float = 0
    private var limit = 0

    private var engine: AVAudioEngine?
    private var tapInstalled = false
    private var configurationObserver: NSObjectProtocol?

    /// Called (on any thread) when the audio hardware changes while recording, for example when
    /// headphones are plugged in. The engine stops itself when that happens. Set before `start`.
    var onConfigurationChange: (@Sendable () -> Void)?

    /// Starts the audio session and the engine. Each buffer is copied for analysis and, when `request`
    /// is given, also handed to on-device speech recognition.
    /// `haptics` lets the phone tap while recording (for curveball cards); it is off otherwise,
    /// as the system has it by default, so nothing can buzz into an ordinary take.
    func start(maxSeconds: Double, request: SFSpeechAudioBufferRecognitionRequest?, haptics: Bool = false) throws {
        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.record, mode: .measurement, options: .duckOthers)
        try? session.setAllowHapticsAndSystemSoundsDuringRecording(haptics)
        try session.setActive(true, options: .notifyOthersOnDeactivation)

        // A fresh engine each time, created after the session is active, so its input format is current.
        let engine = AVAudioEngine()
        self.engine = engine
        let input = engine.inputNode
        let format = input.outputFormat(forBus: 0)
        guard format.sampleRate > 0, format.channelCount > 0 else { throw CaptureError.noInput }

        lock.lock()
        samples.removeAll()
        sampleRate = format.sampleRate
        limit = Int(format.sampleRate * (maxSeconds + 1))
        samples.reserveCapacity(limit)
        level = 0
        lock.unlock()

        input.installTap(onBus: 0, bufferSize: 4096, format: format) { [weak self] buffer, _ in
            request?.append(buffer)
            self?.consume(buffer)
        }
        tapInstalled = true
        engine.prepare()
        try engine.start()
        // Registered after the engine is running, so the engine's own start-up isn't reported.
        configurationObserver = NotificationCenter.default.addObserver(
            forName: .AVAudioEngineConfigurationChange, object: engine, queue: nil
        ) { [weak self] _ in
            self?.onConfigurationChange?()
        }
    }

    /// Stops recording and returns what was captured. Safe to call more than once.
    @discardableResult
    func stop() -> (samples: [Float], sampleRate: Double) {
        if let configurationObserver {
            NotificationCenter.default.removeObserver(configurationObserver)
            self.configurationObserver = nil
        }
        if let engine {
            if tapInstalled {
                engine.inputNode.removeTap(onBus: 0)
                tapInstalled = false
            }
            if engine.isRunning { engine.stop() }
            self.engine = nil
            try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        }
        lock.lock()
        defer { lock.unlock() }
        return (samples, sampleRate)
    }

    /// RMS of the most recent buffer (linear, 0...1), for the level meter.
    var currentLevel: Float {
        lock.lock()
        defer { lock.unlock() }
        return level
    }

    /// Runs on the audio thread: copies the first channel and measures its loudness.
    private func consume(_ buffer: AVAudioPCMBuffer) {
        guard let channels = buffer.floatChannelData else { return }
        let count = Int(buffer.frameLength)
        guard count > 0 else { return }
        let chunk = UnsafeMutableBufferPointer<Float>(start: channels[0], count: count)
        var sum: Float = 0
        for value in chunk { sum += value * value }
        let rms = (sum / Float(count)).squareRoot()

        lock.lock()
        if samples.count < limit { samples.append(contentsOf: chunk) }
        level = rms
        lock.unlock()
    }
}
