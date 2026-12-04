import Foundation

/// One line the simulated chat can show, from `room-chat.json`.
struct RoomChatLine: Decodable, Equatable, Sendable {
    let text: String
    /// Gentle enough for a friendly room.
    let mild: Bool
}

/// One message as it appears in the chat strip.
struct RoomChatMessage: Identifiable, Equatable, Sendable {
    let id: Int
    let handle: String
    let text: String
    /// When it appeared, in seconds from the start of the take.
    let time: Double
}

/// The lines of the simulated chat, read once from `room-chat.json` (written by
/// `scripts/make_room_manifest.py`), and the made-up names they are shown under.
enum RoomChatLibrary {
    private struct File: Decodable {
        let lines: [String: [RoomChatLine]]
    }

    /// Lines by what they are about: a `RoomProblem` raw value, "mumble" or "approve".
    /// ("mumble" is carried but never shown: mumbling is not measured live.)
    static let lines: [String: [RoomChatLine]] = BundledFile.decode(File.self, named: "room-chat")?.lines ?? [:]

    static let approve = "approve"

    /// Thirty invented, harmless handles. Nobody real.
    static let handles = [
        "backrow_ben", "quietcoder", "third_row_left", "tea_and_biscuits", "aisle_seat_9", "notes_app_nina",
        "just_listening", "window_seat", "latebus42", "pencil_tapper", "foldingchair", "mild_applause",
        "lanyard_lou", "coffee_first", "row_k_seat_4", "plain_bagel", "second_slide", "umbrella_stand",
        "handout_harry", "muted_mic", "seat_by_the_door", "paperclip_pat", "raincoat_ray", "name_badge",
        "spare_pen", "cardigan_club", "overhead_light", "tuesday_regular", "snack_table", "program_reader"
    ]
}

/// Chooses what the simulated chat says and when. Pure: the caller supplies the signals and the time.
/// A line is never repeated within a take.
struct RoomChat {
    /// Seconds between messages in a hostile room. A friendly room talks at half the rate.
    static let hostileGap: ClosedRange<Double> = 3...5
    static let friendlyGap: ClosedRange<Double> = 6...10
    /// A problem must have lasted this long before the chat mentions it.
    static let noticeAfter = 1.0

    let mode: RoomMode
    let lines: [String: [RoomChatLine]]
    private var used: Set<String> = []
    private var nextAt = RoomTuning.grace + 1
    private var sent = 0
    private var lastHandle = ""

    init(mode: RoomMode, lines: [String: [RoomChatLine]] = RoomChatLibrary.lines) {
        self.mode = mode
        self.lines = lines
    }

    /// The next message, if it is time for one and there is something to say: a line about an
    /// active problem, an approving line when the take is going well, nothing in between.
    mutating func message<G: RandomNumberGenerator>(signals: RoomSignals, at time: Double, using generator: inout G) -> RoomChatMessage? {
        guard mode != .off, time >= nextAt else { return nil }

        let noticed = signals.audienceProblems.filter { signals.duration(of: $0) >= RoomChat.noticeAfter }
        var group: String?
        var mildOnly = false
        if let problem = noticed.sorted(by: { $0.rawValue < $1.rawValue }).randomElement(using: &generator) {
            group = problem.rawValue
            // A friendly room only ever nudges.
            mildOnly = mode == .friendly
        } else if signals.audienceProblems.isEmpty, signals.goingWell >= 1 {
            group = RoomChatLibrary.approve
        }
        guard let group else { return nil }

        let fresh = (lines[group] ?? []).filter { !used.contains($0.text) && (!mildOnly || $0.mild) }
        guard let line = fresh.randomElement(using: &generator) else { return nil }

        var handle = RoomChatLibrary.handles.randomElement(using: &generator) ?? "back_row"
        if handle == lastHandle {
            handle = RoomChatLibrary.handles.randomElement(using: &generator) ?? handle
        }
        lastHandle = handle
        used.insert(line.text)
        sent += 1
        let gap = mode == .friendly ? RoomChat.friendlyGap : RoomChat.hostileGap
        nextAt = time + Double.random(in: gap, using: &generator)
        return RoomChatMessage(id: sent, handle: handle, text: line.text, time: time)
    }
}
