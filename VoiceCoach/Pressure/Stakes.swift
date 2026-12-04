import Foundation

/// The five opt-in ways to raise the stakes of a take. All off by default; any mix can be on,
/// except that The Room takes the Mirror's place on screen.
/// Chosen on the STAGE tab and remembered in `UserDefaults` under the keys in `Stakes.Key`.
struct Stakes: Equatable, Sendable {
    /// A 3-2-1 countdown, then no cancel and no retake.
    var oneTake = false
    /// A random "respond" prompt from the Library with 10 seconds to prepare.
    var surprise = false
    /// Short interruption cards during the take.
    var curveballs = false
    /// The front camera preview behind the live ribbons. Nothing from the camera is recorded.
    var mirror = false
    /// The wall of twelve fictional faces that react to the delivery. Off, friendly or hostile.
    var room: RoomMode = .off

    enum Key {
        static let oneTake = "stakesOneTake"
        static let surprise = "stakesSurprise"
        static let curveballs = "stakesCurveballs"
        static let mirror = "stakesMirror"
        /// Holds a `RoomMode` raw value.
        static let room = "stakesRoom"
    }

    /// Seconds counted down before a One Take starts.
    static let oneTakeCountdown = 3
    /// Seconds to prepare for a Surprise Topic.
    static let surpriseCountdown = 10

    var anyOn: Bool { oneTake || surprise || curveballs || mirror || room != .off }

    /// The Mirror as it will really be used: The Room has the same place on screen and wins.
    var showsMirror: Bool { mirror && room == .off }

    /// The settings as they are saved now.
    static func saved(_ defaults: UserDefaults = .standard) -> Stakes {
        Stakes(
            oneTake: defaults.bool(forKey: Key.oneTake),
            surprise: defaults.bool(forKey: Key.surprise),
            curveballs: defaults.bool(forKey: Key.curveballs),
            mirror: defaults.bool(forKey: Key.mirror),
            room: savedRoom(defaults)
        )
    }

    /// The room as saved, or off when this build carries no clips to show one with.
    private static func savedRoom(_ defaults: UserDefaults) -> RoomMode {
        guard RoomLibrary.isAvailable, let raw = defaults.string(forKey: Key.room) else { return .off }
        return RoomMode(rawValue: raw) ?? .off
    }

    /// "One take · Curveballs", for a small label. Nil when nothing is on.
    var summary: String? {
        var parts: [String] = []
        if oneTake { parts.append("One take") }
        if surprise { parts.append("Surprise topic") }
        if curveballs { parts.append("Curveballs") }
        if showsMirror { parts.append("Mirror") }
        if let roomPart = room.summary { parts.append(roomPart) }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }
}

/// One opening of the take flow: what to say (nil lets the flow choose) and the stakes, fixed at
/// the moment the user stepped up.
struct TakeLaunch: Identifiable {
    let id = UUID()
    let piece: Piece?
    let stakes: Stakes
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

    var isEmpty: Bool { !oneTake && curveballs.isEmpty }
}

/// Picks the prompt for a Surprise Topic.
enum SurpriseTopic {
    /// Every "respond" piece the user may draw from: all of them with the purchase, otherwise
    /// only the free pieces of each collection.
    static func pool(unlocked: Bool) -> [Piece] {
        var pool: [Piece] = []
        for collection in Library.collections {
            for piece in collection.pieces where piece.kind == .respond {
                if unlocked || Library.isFree(piece) { pool.append(piece) }
            }
        }
        return pool
    }

    /// A random prompt, different from `last` when there is a choice. Nil if the Library carries
    /// no prompt this user may draw.
    static func draw(unlocked: Bool, avoiding last: String? = nil) -> Piece? {
        let all = SurpriseTopic.pool(unlocked: unlocked)
        let fresh = all.filter { $0.id != last }
        return (fresh.isEmpty ? all : fresh).randomElement()
    }
}
