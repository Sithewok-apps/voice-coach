import Foundation

/// The ways to raise the stakes of one take, chosen on the recording screen itself (the audience
/// row and the Options menu), never on another tab. The Room takes the place of the Mirror and the
/// portrait on screen and of Curveball cards.
struct Stakes: Equatable, Sendable {
    /// A 3-2-1 countdown, then no cancel and no retake.
    var oneTake = false
    /// A random "respond" prompt from the Library with 10 seconds to prepare. Set by "Surprise me".
    var surprise = false
    /// Short interruption cards during the take.
    var curveballs = false
    /// The front camera preview behind the live ribbons. Nothing from the camera is recorded.
    var mirror = false
    /// The wall of twelve fictional faces that react to the delivery. Off, friendly or hostile.
    var room: RoomMode = .off
    /// On a Library piece whose author has a portrait: the portrait, with the speaker's live eyes
    /// and mouth from the front camera. Nothing from the camera is recorded.
    var portrait = false

    enum Key {
        static let oneTake = "stakesOneTake"
        static let curveballs = "stakesCurveballs"
        /// Holds an `Audience` raw value: the last audience picked for a take without a portrait.
        static let audience = "audience"
        // Before build 21 these were switches on the Stage; read once to carry the choice over.
        static let oldMirror = "stakesMirror"
        static let oldRoom = "stakesRoom"
    }

    /// Seconds counted down before a One Take starts.
    static let oneTakeCountdown = 3
    /// Seconds to prepare for a Surprise Topic.
    static let surpriseCountdown = 10

    /// The Mirror as it will really be used: The Room has the same place on screen and wins.
    var showsMirror: Bool { mirror && room == .off }
    /// The portrait to show for a take of `piece`: the portrait is the audience and the piece's
    /// author has one.
    func portrait(for piece: Piece?) -> Portrait? {
        guard portrait, room == .off else { return nil }
        return Portraits.portrait(for: piece)
    }
    /// Curveball cards are text read over the script; with The Room on they are left out (the
    /// room is the interruption), and so is the Composure panel that measures them.
    var showsCurveballs: Bool { curveballs && room == .off }

    /// The audience on screen, as the stakes describe it.
    var audience: Audience {
        switch room {
        case .friendly: return .friendlyRoom
        case .hostile: return .hostileRoom
        case .off: return portrait ? .portrait : (mirror ? .mirror : .none)
        }
    }

    /// The same stakes with `audience` in front of the speaker.
    func with(_ audience: Audience) -> Stakes {
        var out = self
        out.mirror = audience == .mirror
        out.portrait = audience == .portrait
        switch audience {
        case .friendlyRoom: out.room = .friendly
        case .hostileRoom: out.room = .hostile
        default: out.room = .off
        }
        return out
    }

    /// The stakes a take of `piece` starts with: the saved options and the audience that suits it.
    static func starting(for piece: Piece?, surprise: Bool = false, _ defaults: UserDefaults = AppFolders.defaults) -> Stakes {
        var out = Stakes(
            oneTake: defaults.bool(forKey: Key.oneTake),
            surprise: surprise,
            curveballs: defaults.bool(forKey: Key.curveballs)
        )
        out = out.with(Audience.starting(for: piece, defaults))
        return out
    }

    /// "One take · Curveballs", for the Options button. Nil when neither is on.
    var optionsSummary: String? {
        var parts: [String] = []
        if oneTake { parts.append("One take") }
        if showsCurveballs { parts.append("Curveballs") }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }
}

/// Who or what is in front of the speaker during a take. One at a time.
enum Audience: String, CaseIterable, Identifiable, Sendable {
    case none
    case mirror
    case portrait
    case friendlyRoom
    case hostileRoom

    var id: String { rawValue }

    var title: String {
        switch self {
        case .none: return "No audience"
        case .mirror: return "Mirror"
        case .portrait: return "Portrait"
        case .friendlyRoom: return "Friendly room"
        case .hostileRoom: return "Hostile room"
        }
    }

    var usesCamera: Bool { self == .mirror || self == .portrait }

    /// What can be picked for a take of `piece`: the portrait only when its author has one, the
    /// rooms only when this build carries their clips.
    static func choices(for piece: Piece?) -> [Audience] {
        allCases.filter { $0.isOffered(for: piece) }
    }

    func isOffered(for piece: Piece?) -> Bool {
        switch self {
        case .none, .mirror: return true
        case .portrait: return Portraits.portrait(for: piece).flatMap { Portraits.image(for: $0) } != nil
        case .friendlyRoom, .hostileRoom: return RoomLibrary.isAvailable
        }
    }

    /// A speech with a portrait always opens on its portrait. Anything else opens on the last
    /// audience picked, when it can be used here.
    static func starting(for piece: Piece?, _ defaults: UserDefaults = AppFolders.defaults) -> Audience {
        if Audience.portrait.isOffered(for: piece) { return .portrait }
        let last = saved(defaults)
        return last.isOffered(for: piece) ? last : .none
    }

    /// Remembers `audience` as the last choice, except on a speech with a portrait: there the
    /// pick is for that take only.
    static func remember(_ audience: Audience, for piece: Piece?, _ defaults: UserDefaults = AppFolders.defaults) {
        guard !Audience.portrait.isOffered(for: piece), audience != .portrait else { return }
        defaults.set(audience.rawValue, forKey: Stakes.Key.audience)
    }

    /// The last choice. Before build 21 the Room and the Mirror were Stage switches; their old
    /// setting is carried over the first time.
    private static func saved(_ defaults: UserDefaults) -> Audience {
        if let raw = defaults.string(forKey: Stakes.Key.audience) { return Audience(rawValue: raw) ?? .none }
        switch defaults.string(forKey: Stakes.Key.oldRoom).flatMap(RoomMode.init(rawValue:)) {
        case .friendly: return .friendlyRoom
        case .hostile: return .hostileRoom
        default: return defaults.bool(forKey: Stakes.Key.oldMirror) ? .mirror : .none
        }
    }
}

/// One opening of the take flow: what to say (nil lets the flow choose), and whether it is a
/// Surprise Topic.
struct TakeLaunch: Identifiable {
    let id = UUID()
    let piece: Piece?
    var surprise = false
}

/// One curveball card and when it appeared, in seconds from the start of the take.
struct CurveballMoment: Codable, Equatable, Sendable, Identifiable {
    let text: String
    let time: Double

    var id: Double { time }

    enum CodingKeys: String, CodingKey {
        case text = "c"
        case time = "s"
    }
}

/// What is saved with a take about the stakes it was recorded under. Absent on ordinary takes
/// and on every take saved before the stakes existed.
struct TakeExtras: Codable, Equatable, Sendable {
    /// Recorded as One Take: no cancel, no retake.
    var oneTake = false
    /// The cards that appeared during the take, in order.
    var curveballs: [CurveballMoment] = []
    /// What happened around each card (see `Composure.assess`), in the same order.
    var composure: [ComposureResult] = []
    /// How The Room reacted, when a room was watching. Absent on takes saved before it was kept.
    var room: RoomReport?
    /// The user's own speech: the length they were aiming for, in seconds.
    var target: Double?
    /// The user's own speech: how much of the script showed (`ScriptFade` raw value), when not all of it.
    var fade: String?
    /// A check of the script the take was read from (`ScriptCheck`), so an old take is never laid
    /// over a speech that was edited since.
    var script: String?

    var isEmpty: Bool { !oneTake && curveballs.isEmpty && room == nil && target == nil && fade == nil && script == nil }
}

/// Picks the prompt for a Surprise Topic.
enum SurpriseTopic {
    /// Every "respond" piece in the Library.
    static var pool: [Piece] {
        Library.collections.flatMap { $0.pieces.filter { $0.kind == .respond } }
    }

    /// A random prompt, different from `last` when there is a choice. Nil if the Library carries
    /// no prompt.
    static func draw(avoiding last: String? = nil) -> Piece? {
        let all = SurpriseTopic.pool
        let fresh = all.filter { $0.id != last }
        return (fresh.isEmpty ? all : fresh).randomElement()
    }
}
