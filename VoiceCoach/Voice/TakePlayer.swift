import AVFoundation
import Combine
import Foundation

/// Plays a saved take through the speaker or headphones, one at a time.
/// Takes the audio session only while something is playing and gives it back afterwards.
@MainActor
final class TakePlayer: ObservableObject {
    /// The take that is playing now. Nil when silent.
    @Published private(set) var playing: UUID?
    /// Set when a recording couldn't be played, in words the user can read.
    @Published var problem: String?

    private var player: AVAudioPlayer?
    /// Goes up each time playback starts or stops, so an old watcher loop can tell it is stale.
    private var run = 0
    private var cancellables = Set<AnyCancellable>()

    init() {
        NotificationCenter.default.publisher(for: AVAudioSession.interruptionNotification)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] note in self?.handleInterruption(note) }
            .store(in: &cancellables)
        NotificationCenter.default.publisher(for: AVAudioSession.routeChangeNotification)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] note in self?.handleRouteChange(note) }
            .store(in: &cancellables)
    }

    /// Starts this take, or stops it if it is the one playing. Starting one stops the other.
    func toggle(_ id: UUID) {
        if playing == id {
            stop()
            return
        }
        stop()
        problem = nil
        guard TakeAudio.exists(id), let url = TakeAudio.url(for: id) else {
            problem = "That recording is no longer on this iPhone."
            return
        }
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .default)
            try session.setActive(true)
            let player = try AVAudioPlayer(contentsOf: url)
            player.prepareToPlay()
            self.player = player
            guard player.play() else {
                stop()
                problem = "That recording couldn't be played."
                return
            }
            playing = id
            watch(run)
        } catch {
            stop()
            problem = "That recording couldn't be played."
        }
    }

    /// Stops playback and gives the audio session back. Safe to call when nothing is playing.
    func stop() {
        run += 1
        playing = nil
        guard let player else { return }
        player.stop()
        self.player = nil
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }

    /// Notices when the recording has played to its end.
    private func watch(_ thisRun: Int) {
        Task { [weak self] in
            while true {
                try? await Task.sleep(nanoseconds: 200_000_000)
                guard let self, self.run == thisRun, let player = self.player else { return }
                if !player.isPlaying {
                    self.stop()
                    return
                }
            }
        }
    }

    /// A phone call, Siri or an alarm took the sound: stop rather than start again by surprise.
    private func handleInterruption(_ note: Notification) {
        guard let raw = note.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt,
              AVAudioSession.InterruptionType(rawValue: raw) == .began else { return }
        stop()
    }

    /// Headphones were unplugged or disconnected: don't carry on out loud through the speaker.
    private func handleRouteChange(_ note: Notification) {
        guard let raw = note.userInfo?[AVAudioSessionRouteChangeReasonKey] as? UInt,
              AVAudioSession.RouteChangeReason(rawValue: raw) == .oldDeviceUnavailable else { return }
        stop()
    }
}
