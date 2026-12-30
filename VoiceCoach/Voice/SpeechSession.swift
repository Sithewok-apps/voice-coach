import AVFoundation
import Foundation
import Speech

/// Permission prompts. Not main-actor isolated, because the system calls the handlers on its own queues.
enum Permissions {
    static func microphone() async -> Bool {
        #if DEBUG
        if TestHooks.options.fakeMic != nil { return true }
        #endif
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
        #if DEBUG
        if TestHooks.options.fakeTranscript != nil { return true }
        #endif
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
    /// Nil only for the DEBUG `-fakeTranscript` session.
    private let recognizer: SFSpeechRecognizer?
    private var task: SFSpeechRecognitionTask?
    private let lock = NSLock()
    private var heard = HeardWords()
    private var finished = false

    /// Returns a session, or nil with a reason the user can read.
    static func make(authorized: Bool, locale: Locale) -> (session: SpeechSession?, note: String?) {
        #if DEBUG
        if let words = TestHooks.fakeWords() {
            return (SpeechSession(canned: words, delay: TestHooks.options.fakeTranscriptDelay), nil)
        }
        #endif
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

    #if DEBUG
    /// `-fakeTranscript`: fixed words, handed out as the take reaches each one's start.
    private var canned: [SpokenWord]?
    private var cannedDelay = 0.0
    private var begunAt: Date?

    private init(canned: [SpokenWord], delay: Double) {
        recognizer = nil
        request = SFSpeechAudioBufferRecognitionRequest()
        self.canned = canned
        cannedDelay = delay
    }

    private var cannedSoFar: [SpokenWord] {
        lock.lock()
        let begunAt = self.begunAt
        lock.unlock()
        let heard = begunAt.map { Date().timeIntervalSince($0) } ?? 0
        return canned?.filter { $0.start < heard } ?? []
    }
    #endif

    func begin() {
        #if DEBUG
        if canned != nil {
            lock.lock()
            begunAt = Date()
            lock.unlock()
            return
        }
        #endif
        task = recognizer?.recognitionTask(with: request) { [weak self] result, error in
            self?.handle(result, failed: error != nil)
        }
    }

    /// How long to wait for the last words after Stop: longer takes get longer.
    static func patience(for seconds: Double) -> Double { 4 + max(0, seconds) / 60 * 2 }

    /// Tells the recogniser the audio is over, waits briefly for its final result, and returns the words.
    func finish(timeout: Double = 4) async -> [SpokenWord] {
        #if DEBUG
        if canned != nil {
            request.endAudio()
            let words = cannedSoFar
            let wait = min(cannedDelay, timeout)
            if wait > 0 { try? await Task.sleep(nanoseconds: UInt64(wait * 1_000_000_000)) }
            return words
        }
        #endif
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
    var latestWords: [SpokenWord] {
        #if DEBUG
        if canned != nil { return cannedSoFar }
        #endif
        return snapshot
    }

    private var isFinished: Bool {
        lock.lock()
        defer { lock.unlock() }
        return finished
    }

    private var snapshot: [SpokenWord] {
        lock.lock()
        defer { lock.unlock() }
        return heard.words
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
        if !latest.isEmpty { heard.add(latest, closes: result?.speechRecognitionMetadata != nil) }
        if done { finished = true }
        lock.unlock()
    }
}

/// The words of a whole take. The on-device recogniser usually sends everything heard so far each
/// time, but after a pause it can close a stretch and start again from nothing; the closed stretch
/// must not be lost then.
struct HeardWords {
    private var done: [SpokenWord] = []
    private var latest: [SpokenWord] = []
    /// A closed stretch that the words after it seem to repeat. They come without times at first,
    /// so whether they really do is settled by the first ones that have times.
    private var held: [SpokenWord] = []
    private var closed = false

    var words: [SpokenWord] { done + latest }

    /// `closes`: the recogniser marked these words as the end of a stretch.
    mutating func add(_ new: [SpokenWord], closes: Bool) {
        guard let first = new.first else { return }
        let timed = first.start > 0
        if closed, let end = latest.last {
            if timed {
                if first.start >= end.start + end.duration - 0.05 { done += latest }
            } else if opens(new, with: latest) {
                held = latest
            } else {
                done += latest
            }
        }
        if timed {
            if let end = held.last, first.start >= end.start + end.duration - 0.05 { done += held }
            held = []
            // Times that reach back over earlier words mean the recogniser repeated them.
            done.removeAll { $0.start >= first.start - 0.05 }
        }
        latest = new
        closed = closes
    }

    private func opens(_ new: [SpokenWord], with old: [SpokenWord]) -> Bool {
        new.count >= old.count && zip(new, old).allSatisfy { $0.text.lowercased() == $1.text.lowercased() }
    }
}
