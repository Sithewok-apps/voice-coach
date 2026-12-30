import AVFoundation
import Combine
import Foundation
import Speech
import UIKit

/// Records one take, of up to `speechLimit` seconds. Collects samples for analysis and, when the iPhone can do it
/// on the device, a transcript. Publishes a live level and elapsed time for the record screen.
@MainActor
final class Recorder: ObservableObject {
    enum Phase: Equatable {
        case idle
        case starting
        case recording
        case finishing
        case microphoneDenied
        case failed(String)
    }

    /// No Library take is longer than this (the longest Library texts; see `Piece.takeSeconds`).
    static let hardLimit = 75.0
    /// The user's own speeches may run this long: no take is ever longer.
    nonisolated static let speechLimit = 180.0
    /// A take on the Stage, and the shortest take a Library piece is given.
    static let stageLimit = 30.0
    /// Speech recognition, the filler list and the pace targets are English-only in version 1.
    /// The phone's own English when it can turn speech into text by itself, then US English, then any
    /// other English that can. US English when none can (the recogniser then says why there are no words).
    static var locale: Locale {
        let us = Locale(identifier: "en-US")
        return englishChoices(preferred: [Locale.current.identifier] + Locale.preferredLanguages)
            .map { Locale(identifier: $0) }
            .first { SFSpeechRecognizer(locale: $0)?.supportsOnDeviceRecognition == true } ?? us
    }

    /// The English locales to try, in order, without repeats.
    nonisolated static func englishChoices(preferred: [String]) -> [String] {
        var out: [String] = []
        for id in preferred + ["en-US", "en-GB", "en-AU", "en-CA", "en-IN"] {
            let locale = Locale(identifier: id)
            guard locale.language.languageCode?.identifier == "en" else { continue }
            let plain = "en-" + (locale.region?.identifier ?? "US")
            if !out.contains(plain) { out.append(plain) }
        }
        return out
    }

    @Published private(set) var phase: Phase = .idle
    /// 0...1, for the level meter.
    @Published private(set) var level: Double = 0
    @Published private(set) var elapsed: Double = 0
    @Published private(set) var maxSeconds: Double = Recorder.stageLimit

    /// Set before `start` to let the phone tap during the take (curveball cards). Off by default.
    var allowsHaptics = false

    /// Called on the main actor with the finished take (after Stop, or when the time runs out).
    var onFinish: ((Recording) -> Void)?

    private var capture: AudioCapture?
    private var speech: SpeechSession?
    private var transcriptNote: String?
    private var startedAt: Date?
    /// Something other than the user ended this take (a call, a microphone change, leaving the app).
    private var endedEarly = false
    /// Goes up each time a take starts or is cancelled, so an old timer loop can tell it is stale.
    private var run = 0
    private var cancellables = Set<AnyCancellable>()

    init() {
        NotificationCenter.default.publisher(for: AVAudioSession.interruptionNotification)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] note in self?.handleInterruption(note) }
            .store(in: &cancellables)
    }

    var isBusy: Bool { phase == .starting || phase == .recording || phase == .finishing }

    /// The words recognised so far in the take being recorded, for The Room. Nil when no take is
    /// running or the iPhone is not turning speech into text. A snapshot: not published.
    var liveWords: [SpokenWord]? {
        guard phase == .recording, let speech else { return nil }
        return speech.latestWords
    }

    /// Asks for permissions if needed, then starts recording. Speech recognition is optional for recording,
    /// but a full take's Voice Score needs its words: without them the take gets no total, and the
    /// recogniser's reason (for example, permission turned off) is shown instead.
    func start(maxSeconds requested: Double = Recorder.stageLimit) async {
        guard !isBusy else { return }
        phase = .starting
        run += 1
        let thisRun = run
        maxSeconds = min(max(requested, 5), Self.speechLimit)
        elapsed = 0
        level = 0
        endedEarly = false

        let speechAllowed = await Permissions.speech()
        let microphoneAllowed = await Permissions.microphone()
        // The user may have left the screen while a permission prompt was up.
        guard run == thisRun, phase == .starting else { return }
        guard microphoneAllowed else {
            phase = .microphoneDenied
            return
        }

        let made = SpeechSession.make(authorized: speechAllowed, locale: Self.locale)
        let capture = AudioCapture()
        capture.onConfigurationChange = { [weak self] in
            Task { @MainActor [weak self] in self?.handleConfigurationChange(run: thisRun) }
        }
        made.session?.begin()
        do {
            try capture.start(maxSeconds: maxSeconds, request: made.session?.request, haptics: allowsHaptics)
        } catch {
            capture.stop()
            made.session?.cancel()
            phase = .failed("Recording couldn't start. Close other apps that are using the microphone and try again. (\(error.localizedDescription))")
            return
        }

        self.capture = capture
        speech = made.session
        transcriptNote = made.note
        startedAt = Date()
        phase = .recording
        #if DEBUG
        // `-interruptAt <s>`: the system's "interrupted" notice, as a phone call would send it.
        TestHooks.armInterruption { [weak self] in self?.run == thisRun && self?.isBusy == true }
        #endif

        Task { [weak self] in
            while true {
                try? await Task.sleep(nanoseconds: 50_000_000)
                guard let self, self.run == thisRun, self.phase == .recording else { return }
                self.tick()
                if self.elapsed >= self.maxSeconds {
                    await self.stop()
                    return
                }
            }
        }
    }

    /// Ends the take and hands it to `onFinish`.
    func stop() async {
        guard phase == .recording, let capture else { return }
        phase = .finishing
        // Time to finish even when the app has just gone to the background.
        let hold = BackgroundTime()
        defer { hold.end() }
        let thisRun = run
        let audio = capture.stop()
        self.capture = nil
        level = 0

        var words: [SpokenWord]?
        // Take the session out first: a new take may start while we wait for the transcript.
        let session = speech
        speech = nil
        if let session { words = await session.finish(timeout: SpeechSession.patience(for: Double(audio.samples.count) / max(audio.sampleRate, 1))) }
        // Cancelled (or interrupted) while waiting for the transcript.
        guard run == thisRun, phase == .finishing else { return }

        let recording = Recording(samples: audio.samples, sampleRate: audio.sampleRate, words: words, transcriptNote: transcriptNote, endedEarly: endedEarly)
        phase = .idle
        onFinish?(recording)
    }

    /// Ends the take before the user did, keeping what was recorded so far.
    func stopEarly() {
        guard phase == .recording else { return }
        endedEarly = true
        // Asked for now: once the app is in the background, the task below may not get to run first.
        let hold = BackgroundTime()
        Task {
            await stop()
            hold.end()
        }
    }

    /// Throws the take away, for example when the screen closes.
    func cancel() {
        run += 1
        capture?.stop()
        capture = nil
        speech?.cancel()
        speech = nil
        level = 0
        elapsed = 0
        phase = .idle
    }

    private func tick() {
        if let startedAt { elapsed = min(Date().timeIntervalSince(startedAt), maxSeconds) }
        let rms = Double(capture?.currentLevel ?? 0)
        let decibels = 20 * log10(max(rms, 0.000_001))
        // -55 dB shows as empty, -10 dB as full.
        level = min(1, max(0, (decibels + 55) / 45))
    }

    /// A phone call, Siri or an alarm took the microphone: keep the take up to here. One that was
    /// already stopped just carries on finishing.
    private func handleInterruption(_ note: Notification) {
        guard let raw = note.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt,
              AVAudioSession.InterruptionType(rawValue: raw) == .began,
              phase == .starting || phase == .recording else { return }
        if phase == .recording {
            stopEarly()
            return
        }
        cancel()
        phase = .failed("The recording was interrupted. Tap the button to try again.")
    }

    /// The microphone changed mid-take (for example headphones were plugged in). The engine has
    /// stopped, so the take ends here; what was recorded before the change is kept.
    private func handleConfigurationChange(run changedRun: Int) {
        guard run == changedRun else { return }
        stopEarly()
    }
}

/// Asks iOS for a little more time, so a take that was just stopped can be transcribed, scored and
/// saved when the user leaves the app.
@MainActor
final class BackgroundTime {
    private var id = UIBackgroundTaskIdentifier.invalid

    init() {
        id = UIApplication.shared.beginBackgroundTask { [weak self] in
            MainActor.assumeIsolated { self?.end() }
        }
    }

    func end() {
        guard id != .invalid else { return }
        UIApplication.shared.endBackgroundTask(id)
        id = .invalid
    }
}
