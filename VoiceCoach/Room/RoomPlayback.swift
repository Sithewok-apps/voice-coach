import AVFoundation
import SwiftUI
import UIKit

/// One tile's video: a muted queue player that plays one person's clips back to back. Every clip
/// of a person starts and ends on the same frame, so the joins don't show.
/// The player never touches the app's audio session: it is muted, the clips are silent, and no
/// session is set or activated here. The take is being recorded by the audio engine meanwhile.
@MainActor
final class RoomTilePlayer {
    /// The seat number, 0...11.
    let id: Int
    let personID: String
    let player: AVQueuePlayer
    /// How this seat moves on top of its clips (still, fidgety or restless), drawn when cast.
    let motion: RoomMotion

    /// Seconds before the end of the current clip at which the next one is chosen.
    static let lead = 1.0
    /// Used when a clip's own length is not known yet.
    static let clipSeconds = 5.0

    init(id: Int, personID: String, startOffset: Double, motion: RoomMotion) {
        self.id = id
        self.personID = personID
        self.motion = motion
        let player = AVQueuePlayer()
        player.isMuted = true
        player.volume = 0
        player.preventsDisplaySleepDuringVideoPlayback = false
        player.automaticallyWaitsToMinimizeStalling = false
        player.allowsExternalPlayback = false
        player.actionAtItemEnd = .advance
        self.player = player
        // Start part-way through the first idle clip, so twelve tiles don't all turn together.
        enqueue(RoomPerson.idle)
        if startOffset > 0 {
            player.seek(to: CMTime(seconds: startOffset, preferredTimescale: 600))
        }
        player.play()
    }

    /// True when the current clip is about to end (or has ended) and nothing is queued behind it.
    var needsNext: Bool {
        let items = player.items()
        guard let current = items.first else { return true }
        guard items.count < 2 else { return false }
        let position = current.currentTime().seconds
        guard position.isFinite else { return false }
        let length = current.duration.seconds
        let end = (length.isFinite && length > 0) ? length : RoomTilePlayer.clipSeconds
        return end - position <= RoomTilePlayer.lead
    }

    /// Queues one of this person's clips after whatever is playing. A missing clip falls back to
    /// the person's idle; with no idle either, nothing is queued.
    func enqueue(_ reaction: String) {
        guard let url = RoomLibrary.playableURL(person: personID, reaction: reaction) else { return }
        let item = AVPlayerItem(url: url)
        if player.canInsert(item, after: nil) { player.insert(item, after: nil) }
    }

    /// Picks playback up again after the app was away or the queue ran dry.
    func resumeIfNeeded() {
        if player.timeControlStatus == .paused, !player.items().isEmpty { player.play() }
    }

    /// Drops whatever is queued behind the clip now playing, so the next pick is made afresh.
    func dropQueued() {
        for item in player.items().dropFirst() { player.remove(item) }
    }

    func stop() {
        player.pause()
        player.removeAllItems()
    }
}

/// A UIKit view whose layer is a player layer.
final class RoomPlayerView: UIView {
    override class var layerClass: AnyClass { AVPlayerLayer.self }

    var playerLayer: AVPlayerLayer? { layer as? AVPlayerLayer }
}

/// One tile's moving picture, filling its frame.
struct RoomTileView: UIViewRepresentable {
    let player: AVQueuePlayer

    func makeUIView(context: Context) -> RoomPlayerView {
        let view = RoomPlayerView()
        view.backgroundColor = UIColor.black
        view.isUserInteractionEnabled = false
        view.playerLayer?.videoGravity = .resizeAspectFill
        view.playerLayer?.player = player
        return view
    }

    func updateUIView(_ uiView: RoomPlayerView, context: Context) {
        if uiView.playerLayer?.player !== player { uiView.playerLayer?.player = player }
    }
}

/// The room for one visit to the record screen: the cast, their players, the live signals and
/// the chat. Opened when the screen appears, fed by the record panel during the take, closed
/// when the screen goes.
@MainActor
final class RoomModel: ObservableObject {
    /// The twelve tiles in wall order. Empty when no room is open.
    @Published private(set) var tiles: [RoomTilePlayer] = []
    /// The latest chat messages, oldest first. At most `chatLines`.
    @Published private(set) var messages: [RoomChatMessage] = []
    /// True once the user's voice has been heard in the current take. Until then, and between
    /// takes, the faces only play their waiting clips and the wall adds no sway of its own.
    @Published private(set) var stirred = false

    /// How many chat messages stay on screen.
    static let chatLines = 2
    /// A chat message leaves after this many seconds.
    static let chatSeconds = 9.0

    private(set) var mode: RoomMode = .off
    /// How the room stood at the end of the last take. Nil until a take ends, and once it is dropped.
    private(set) var report: RoomReport?
    private var director: RoomDirector?
    private var signals = RoomSignals()
    private var chat = RoomChat(mode: .off)
    /// Repeatable with `-roomSeed` in DEBUG builds; the system generator otherwise.
    private var generator = RoomRandom()
    private var loop: Task<Void, Never>?
    /// True between the start and the end of the take.
    private var live = false
    private var takeTime: Double = 0
    private var lastUpdate: Double = 0
    /// Filler words printed in the text being read, which are not counted against the reader.
    private var scripted: Set<String> = []

    var isOpen: Bool { !tiles.isEmpty }

    /// Casts a room and starts everyone waiting. Does nothing when the clips are not in this
    /// build, so the screen carries on as if The Room were off.
    func open(mode wanted: RoomMode, script: String?) {
        guard wanted != .off, !isOpen, RoomLibrary.isAvailable else { return }
        guard let made = RoomDirector(mode: wanted, people: RoomLibrary.people, using: &generator) else { return }
        mode = wanted
        director = made
        chat = RoomChat(mode: wanted)
        signals = RoomSignals()
        scripted = Set(script.map { Analyzer.tokens(of: $0) } ?? []).intersection(Analyzer.fillerWords)
        messages = []
        live = false
        stirred = false
        var made12: [RoomTilePlayer] = []
        let moods = RoomMotion.moods(seats: made.seats.count, using: &generator)
        for (index, seat) in made.seats.enumerated() {
            let offset = Double.random(in: 0...(RoomTilePlayer.clipSeconds - RoomTilePlayer.lead - 0.5), using: &generator)
            let motion = RoomMotion(mood: moods[index], using: &generator)
            made12.append(RoomTilePlayer(id: seat.id, personID: seat.person.id, startOffset: offset, motion: motion))
        }
        tiles = made12
        loop?.cancel()
        loop = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 250_000_000)
                guard let self, !Task.isCancelled else { return }
                self.step()
            }
        }
    }

    /// The take has started: forget everything about any earlier one.
    func takeStarted() {
        guard isOpen else { return }
        signals = RoomSignals()
        chat = RoomChat(mode: mode)
        messages = []
        takeTime = 0
        lastUpdate = 0
        report = nil
        stirred = false
        live = true
        director?.resetTake()
        // A busy clip queued while the room was waiting would play into the take; pick again.
        for tile in tiles { tile.dropQueued() }
    }

    /// One reading of the recorder's live level, with the take's elapsed time.
    func feed(level: Double, at time: Double) {
        guard live else { return }
        takeTime = time
        signals.addLevel(level, at: time)
        if !stirred, level >= RoomTuning.speakingLevel { stirred = true }
    }

    /// True about once a second: time to hand over the words heard so far with `update`.
    func isDue(at time: Double) -> Bool {
        live && time - lastUpdate >= RoomTuning.updateEvery
    }

    /// Works the signals out again. `words` is everything recognised so far in this take, or nil
    /// when the iPhone is not turning speech into text.
    func update(at time: Double, words: [SpokenWord]?) {
        guard live else { return }
        lastUpdate = time
        takeTime = time
        var wordCount: Int?
        var fillerCount: Int?
        if let words {
            let tokens = Analyzer.words(in: words)
            wordCount = tokens.count
            // Fillers that are printed in the text being read are the text's, not the reader's.
            fillerCount = Analyzer.countFillers(tokens.filter { !scripted.contains($0) })
        }
        signals.update(at: time, wordCount: wordCount, fillerCount: fillerCount)
    }

    /// The take is over: everyone goes back to waiting, and `report` says how the room stood.
    /// Safe to call twice.
    func takeEnded() {
        guard live else { return }
        live = false
        stirred = false
        messages = []
        report = director?.report(heardWords: signals.heardWords)
    }

    /// The take fell through (cancelled, interrupted) or has been handed on: back to waiting,
    /// nothing to report.
    func takeDropped() {
        live = false
        stirred = false
        report = nil
        if !messages.isEmpty { messages = [] }
    }

    /// Stops every player and lets go of them.
    func close() {
        loop?.cancel()
        loop = nil
        live = false
        stirred = false
        for tile in tiles { tile.stop() }
        tiles = []
        messages = []
        director = nil
        report = nil
        mode = .off
    }

    /// Four times a second: give each tile whose clip is about to end its next clip, and let the
    /// chat speak when it is due.
    private func step() {
        guard isOpen else { return }
        for tile in tiles {
            if tile.needsNext {
                let reaction = director?.next(seat: tile.id, signals: signals, live: live, using: &generator) ?? RoomPerson.idle
                tile.enqueue(reaction)
            }
            tile.resumeIfNeeded()
        }
        guard live else { return }
        var shown = messages.filter { takeTime - $0.time < RoomModel.chatSeconds }
        if let message = chat.message(signals: signals, at: takeTime, using: &generator) {
            shown.append(message)
        }
        if shown.count > RoomModel.chatLines { shown.removeFirst(shown.count - RoomModel.chatLines) }
        if shown != messages { messages = shown }
    }
}
