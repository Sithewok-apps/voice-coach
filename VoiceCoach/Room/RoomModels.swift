import Foundation

/// The Room: an opt-in stake. A wall of twelve fictional, AI-generated audience members who react
/// to how the user is speaking. Off unless the user chooses a room.
enum RoomMode: String, CaseIterable, Identifiable, Sendable {
    case off
    /// Ordinary people only.
    case friendly
    /// Ordinary people and between one and six villains. The only place villains appear.
    case hostile

    var id: String { rawValue }

    /// For the picker on the Stage.
    var title: String {
        switch self {
        case .off: return "Off"
        case .friendly: return "Friendly"
        case .hostile: return "Hostile"
        }
    }

    /// For the small line that lists the stakes in play. Nil when off.
    var summary: String? {
        switch self {
        case .off: return nil
        case .friendly: return "Friendly room"
        case .hostile: return "Hostile room"
        }
    }
}

/// What the app can notice about the delivery WHILE the take is being recorded.
enum RoomProblem: String, CaseIterable, Sendable {
    case quiet
    /// A long pause, or a slow pace.
    case slow
    case fast
    case fillers
    /// Little movement in loudness. (Pitch is not measured live.)
    case flat
    /// Very large swings in loudness. Only one villain minds; the rest of the room does not.
    case swings

    /// The problems the ordinary audience and the chat react to.
    static let audience: Set<RoomProblem> = [.quiet, .slow, .fast, .fillers, .flat]
}

/// One member of the cast, as listed in `room.json` (written by `scripts/make_room_manifest.py`).
struct RoomPerson: Decodable, Equatable, Identifiable, Sendable {
    /// Also the start of the person's clip names: "<id>-<reaction>.mp4".
    let id: String
    /// One of the ten ordinary roles, or "villain".
    let role: String
    /// Every reaction this person has a clip for. Always includes "idle".
    let reactions: [String]
    // Villains only.
    let name: String?
    /// The problems that set a villain off, as `RoomProblem` raw values.
    let trigger: [String]?
    /// True for the one villain who enjoys failure and sours at success.
    let reverse: Bool?
    /// The clips a villain plays when set off.
    let hostile: [String]?
    /// The clip a villain plays once when the user has clearly been doing well.
    let beaten: String?
    /// One short line on what this villain is hard on. Shown after the take.
    let reason: String?

    static let villainRole = "villain"
    static let idle = "idle"

    var isVillain: Bool { role == RoomPerson.villainRole }

    var triggers: Set<RoomProblem> {
        Set((trigger ?? []).compactMap { RoomProblem(rawValue: $0) })
    }

    func has(_ reaction: String) -> Bool { reactions.contains(reaction) }
}

/// The cast and their clips as they are in this build of the app.
enum RoomLibrary {
    /// The folder of clips inside the app bundle (a folder reference in the project).
    static let folder = "RoomClips"
    static let seats = 12
    /// The ten ordinary roles, in the order of the brief.
    static let roles = [
        "nodder", "note-taker", "poker-face", "phone-checker", "yawner",
        "snacker", "latecomer", "whisperer", "eye-roller", "interrupter"
    ]

    private struct File: Decodable {
        let people: [RoomPerson]
    }

    /// Everyone in the manifest whose idle clip is really in the bundle. Empty when the manifest
    /// or the clips folder is missing.
    static let people: [RoomPerson] = {
        let listed = BundledFile.decode(File.self, named: "room")?.people ?? []
        return listed.filter { clipURL(person: $0.id, reaction: RoomPerson.idle) != nil }
    }()

    /// False when this build can't fill a wall (no clips, or too few). The Room then behaves as
    /// if it were off and is not offered.
    static let isAvailable: Bool = people.filter { !$0.isVillain }.count >= seats

    /// Where a clip is in the bundle. Nil when the file is not there.
    static func clipURL(person: String, reaction: String) -> URL? {
        Bundle.main.url(forResource: "\(person)-\(reaction)", withExtension: "mp4", subdirectory: folder)
    }

    /// The clip to play for a reaction: the one asked for, or the person's idle if it is missing.
    static func playableURL(person: String, reaction: String) -> URL? {
        clipURL(person: person, reaction: reaction) ?? clipURL(person: person, reaction: RoomPerson.idle)
    }
}

/// One villain's part in a take, for the card on the result.
struct RoomVillainResult: Equatable, Identifiable, Sendable {
    let id: String
    let name: String
    let reason: String
    /// The villain turned on the user at least once.
    let reacted: Bool
    /// The "beaten" clip played and nothing set the villain off after it.
    let wonOver: Bool
}

/// How a room ended, for the card on the result. Only kept for the take on screen; not saved.
struct RoomReport: Equatable, Sendable {
    let mode: RoomMode
    /// Ordinary people whose last reaction was a pleased one.
    let pleased: Int
    /// Ordinary people whose last reaction was a bored one.
    let bored: Int
    /// Ordinary people in the room.
    let ordinary: Int
    let villains: [RoomVillainResult]
    /// False when no words could be heard live, so pace and fillers played no part.
    let heardWords: Bool
}
