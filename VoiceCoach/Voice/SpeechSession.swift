import AVFoundation
import Foundation
import Speech

/// Permission prompts. Not main-actor isolated, because the system calls the handlers on its own queues.
enum Permissions {
    static func microphone() async -> Bool {
        switch AVAudioApplication.shared.recordPermission {
        case .granted:
            return true
        case .denied:
            return false
        case .undetermined:
            return await withCheckedContinuation { continuation in
                AVAudioApplication.requestRecordPermission { granted in
                    continuation.resume(returning: granted)
                }
            }
        @unknown default:
            return false
        }
    }

    static func speech() async -> Bool {
        switch SFSpeechRecognizer.authorizationStatus() {
        case .authorized:
            return true
        case .denied, .restricted:
            return false
        case .notDetermined:
            return await withCheckedContinuation { continuation in
                SFSpeechRecognizer.requestAuthorization { status in
                    continuation.resume(returning: status == .authorized)
                }
            }
        @unknown default:
            return false
        }
    }
}

/// One on-device speech recognition pass. Audio is never sent to a server: a session is only created
/// when the recogniser supports on-device recognition, and the request then requires it.
/// Not main-actor isolated: results arrive on a background queue and are guarded by a lock.
final class SpeechSession: @unchecked Sendable {
    let request: SFSpeechAudioBufferRecognitionRequest
    private let recognizer: SFSpeechRecognizer
    private var task: SFSpeechRecognitionTask?
    private let lock = NSLock()
    private var words: [SpokenWord] = []
    private var finished = false

    /// Returns a session, or nil with a reason the user can read.
    static func make(authorized: Bool, locale: Locale) -> (session: SpeechSession?, note: String?) {
        guard authorized else {
            return (nil, "Speech recognition is turned off for Stage Fright. You can turn it on in iPhone Settings.")
        }
        guard let recognizer = SFSpeechRecognizer(locale: locale), recognizer.isAvailable else {
            return (nil, "Speech recognition isn't available on this iPhone right now.")
        }
        guard recognizer.supportsOnDeviceRecognition else {
            return (nil, "This iPhone can't turn speech into text on the device, and we never send your voice to a server.")
        }
        return (SpeechSession(recognizer: recognizer), nil)
    }

    private init(recognizer: SFSpeechRecognizer) {
        self.recognizer = recognizer
        let request = SFSpeechAudioBufferRecognitionRequest()
        request.shouldReportPartialResults = true
        request.requiresOnDeviceRecognition = true
        self.request = request
    }

    func begin() {
        task = recognizer.recognitionTask(with: request) { [weak self] result, error in
            self?.handle(result, failed: error != nil)
        }
    }

    /// Tells the recogniser the audio is over, waits briefly for its final result, and returns the words.
    func finish(timeout: Double = 4) async -> [SpokenWord] {
        request.endAudio()
        var waited = 0.0
        while !isFinished, waited < timeout {
            try? await Task.sleep(nanoseconds: 100_000_000)
            waited += 0.1
        }
        if !isFinished { task?.cancel() }
        return snapshot
    }

    func cancel() {
        request.endAudio()
        task?.cancel()
    }

    /// The words recognised so far, while the take is still running. They can change as the
    /// recogniser hears more, and their timings are not to be relied on until the end.
    /// Safe to read from any thread.
    var latestWords: [SpokenWord] { snapshot }

    private var isFinished: Bool {
        lock.lock()
        defer { lock.unlock() }
        return finished
    }

    private var snapshot: [SpokenWord] {
        lock.lock()
        defer { lock.unlock() }
        return words
    }

    private func handle(_ result: SFSpeechRecognitionResult?, failed: Bool) {
        var latest: [SpokenWord] = []
        var done = failed
        if let result {
            latest = result.bestTranscription.segments.map {
                SpokenWord(text: $0.substring, start: $0.timestamp, duration: $0.duration, confidence: Double($0.confidence))
            }
            if result.isFinal { done = true }
        }
        lock.lock()
        // Keep the last non-empty transcript: an error at the end must not wipe what was heard.
        if !latest.isEmpty { words = latest }
        if done { finished = true }
        lock.unlock()
    }
}
