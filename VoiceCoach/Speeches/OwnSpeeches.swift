import Combine
import Foundation

/// A speech the user wrote or pasted in (a toast, a talk). Kept only in a file on this iPhone,
/// left out of backups; never sent anywhere.
struct OwnSpeech: Codable, Identifiable, Equatable {
    var id: UUID
    var title: String
    var text: String
    /// How long the user wants it to last, in seconds. Nil for no target.
    var target: Double?
    /// The day the speech will be given, for the countdown plan. Nil for no date.
    var day: Date?
    var created: Date
    var updated: Date

    /// Every take of an own speech is saved under this id, so its takes stay together.
    var pieceID: String { OwnSpeech.prefix + id.uuidString }
    static let prefix = "own-"
    /// The longest length to aim for: a take may run a quarter over its target, and takes stop at 3:00.
    static let longestTarget = 135.0

    var wordCount: Int { text.split(whereSeparator: \.isWhitespace).count }

    /// The speech as a piece to read aloud, so the recording screen, the audiences and the
    /// scoring treat it like any text in the Library.
    var piece: Piece {
        Piece(id: pieceID, title: title, kind: .read, text: text, author: nil, year: nil, source: nil,
              focus: nil, level: 1, longest: Recorder.speechLimit, target: target)
    }

    /// The time an easy reading would take (130 words a minute), for the editor's hint.
    var easySeconds: Double { Double(wordCount) / 130 * 60 }
}

/// The user's own speeches, newest change first.
@MainActor
final class OwnSpeechStore: ObservableObject {
    /// One store for the app: views get it from the environment; code that only has a piece id
    /// (a print on the wall) asks this one.
    static let shared = OwnSpeechStore()

    @Published private(set) var speeches: [OwnSpeech] = []
    @Published private(set) var saveFailed = false

    private let fileURL: URL?
    /// The file is there but couldn't be read; it is never written over in that state.
    private var unread = false
    private var cancellables = Set<AnyCancellable>()

    init(filename: String = "own-speeches.json") {
        let folder = AppFolders.support
        fileURL = folder?.appendingPathComponent(filename)
        load()
        SavedData.mayBeReadable
            .sink { [weak self] in
                guard let self, self.unread else { return }
                if self.speeches.isEmpty { self.load() } else { self.write() }
            }
            .store(in: &cancellables)
    }

    func speech(_ pieceID: String?) -> OwnSpeech? {
        guard let pieceID, pieceID.hasPrefix(OwnSpeech.prefix) else { return nil }
        return speeches.first { $0.pieceID == pieceID }
    }

    /// Adds a new speech or replaces the one with the same id.
    func save(_ speech: OwnSpeech) {
        var changed = speech
        changed.updated = Date()
        if let index = speeches.firstIndex(where: { $0.id == speech.id }) {
            speeches[index] = changed
        } else {
            speeches.append(changed)
        }
        speeches.sort { $0.updated > $1.updated }
        write()
    }

    /// Takes of a deleted speech stay on the wall, without its title.
    func delete(_ speech: OwnSpeech) {
        speeches.removeAll { $0.id == speech.id }
        write()
        if !saveFailed { deleteCopies() }
    }

    private func load() {
        guard let fileURL else { return }
        guard let data = try? Data(contentsOf: fileURL) else {
            unread = FileManager.default.fileExists(atPath: fileURL.path)
            return
        }
        unread = false
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let decoded = try? decoder.decode([Lossy<OwnSpeech>].self, from: data)
        let saved = decoded ?? []
        let readable = saved.compactMap { $0.value }
        speeches = readable.sorted { $0.updated > $1.updated }
        if readable.count < saved.count || decoded == nil {
            // Something could not be read: keep a copy the next save can't overwrite.
            let stamp = Int(Date().timeIntervalSince1970)
            let copy = fileURL.deletingLastPathComponent().appendingPathComponent("own-speeches.bad-\(stamp).json")
            try? FileManager.default.copyItem(at: fileURL, to: copy)
            var values = URLResourceValues()
            values.isExcludedFromBackup = true
            var url = copy
            try? url.setResourceValues(values)
        }
    }

    /// Copies set aside by `load` can hold the words of a speech the user has now deleted.
    private func deleteCopies() {
        guard let folder = fileURL?.deletingLastPathComponent(),
              let names = try? FileManager.default.contentsOfDirectory(atPath: folder.path) else { return }
        for name in names where name.hasPrefix("own-speeches.bad-") {
            try? FileManager.default.removeItem(at: folder.appendingPathComponent(name))
        }
    }

    private func write() {
        guard var fileURL else {
            saveFailed = true
            return
        }
        if unread {
            let made = speeches
            load()
            guard !unread else {
                saveFailed = true
                return
            }
            speeches = made + speeches.filter { old in !made.contains { $0.id == old.id } }
        }
        do {
            try FileManager.default.createDirectory(at: fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)
            let encoder = JSONEncoder()
            encoder.dateEncodingStrategy = .iso8601
            try encoder.encode(speeches).write(to: fileURL, options: .atomic)
            // The words stay on this iPhone: not in iCloud or computer backups.
            var values = URLResourceValues()
            values.isExcludedFromBackup = true
            try? fileURL.setResourceValues(values)
            saveFailed = false
        } catch {
            saveFailed = true
        }
    }
}

/// Any piece by id: the Library's, or one of the user's own speeches.
@MainActor
enum Pieces {
    static func find(_ id: String?) -> Piece? {
        Library.piece(id) ?? OwnSpeechStore.shared.speech(id)?.piece
    }
}

/// How much of the script shows on the recording screen, for learning a speech by heart.
enum ScriptFade: String, CaseIterable, Identifiable, Sendable {
    case full, some, firstWords, none

    var id: String { rawValue }

    var title: String {
        switch self {
        case .full: return "Full script"
        case .some: return "Some words hidden"
        case .firstWords: return "First words only"
        case .none: return "From memory"
        }
    }

    var short: String {
        switch self {
        case .full: return "Full"
        case .some: return "Some"
        case .firstWords: return "First words"
        case .none: return "None"
        }
    }

    /// The text as it shows for this step. The take is still measured against the whole text.
    func apply(_ text: String) -> String {
        switch self {
        case .full:
            return text
        case .none:
            return ""
        case .some:
            return text.components(separatedBy: "\n").map { line in
                var position = 0
                return line.split(separator: " ", omittingEmptySubsequences: false).map { raw -> String in
                    let word = String(raw)
                    guard word.contains(where: \.isLetter) else { return word }
                    let index = position
                    position += 1
                    if ScriptFade.endsSentence(word) { position = 0 }
                    // Every other word goes, but never the first word of a sentence.
                    return index % 2 == 0 ? word : ScriptFade.blank(word)
                }.joined(separator: " ")
            }.joined(separator: "\n")
        case .firstWords:
            // A sentence can run over a line break (text pasted from an email): it carries on.
            var startOfSentence = true
            return text.components(separatedBy: "\n").compactMap { line -> String? in
                var out: [String] = []
                for raw in line.split(separator: " ") {
                    let word = String(raw)
                    if startOfSentence && word.contains(where: \.isLetter) {
                        out.append(word.trimmingCharacters(in: CharacterSet(charactersIn: ".!?")) + " …")
                        startOfSentence = false
                    }
                    if ScriptFade.endsSentence(word) { startOfSentence = true }
                }
                if out.isEmpty && !line.trimmingCharacters(in: .whitespaces).isEmpty { return nil }
                return out.joined(separator: "  ")
            }.joined(separator: "\n")
        }
    }

    /// Whether a word ends a sentence, past any closing quote or bracket: `said."` does.
    static func endsSentence(_ word: String) -> Bool {
        let closers = CharacterSet(charactersIn: "\"'”’)]}»")
        let core = word.trimmingCharacters(in: closers)
        return core.last.map { ".!?…".contains($0) } == true
    }

    /// A hidden word: a line as long as the word (up to eight), keeping its punctuation.
    static func blank(_ word: String) -> String {
        let letters = word.filter { $0.isLetter || $0.isNumber || $0 == "'" || $0 == "’" }
        let tail = String(word.reversed().prefix { !($0.isLetter || $0.isNumber) }.reversed())
        let head = String(word.prefix { !($0.isLetter || $0.isNumber) })
        return head + String(repeating: "_", count: min(max(letters.count, 2), 8)) + tail
    }
}

/// "I have a speech on Friday": what to practise today, getting tougher as the day nears.
struct SpeechDayStep: Equatable {
    let daysLeft: Int
    let title: String
    let detail: String
    let fade: ScriptFade
    let audience: Audience

    /// The countdown line: "3 days to go", "Tomorrow", "Today".
    var countdown: String {
        switch daysLeft {
        case 0: return "Today"
        case 1: return "Tomorrow"
        default: return "\(daysLeft) days to go"
        }
    }

    /// Today's step for a speech given on `day`. Nil without a day, or once the day has passed.
    static func today(for day: Date?, now: Date = Date(), calendar: Calendar = .current) -> SpeechDayStep? {
        guard let day else { return nil }
        let left = calendar.dateComponents([.day], from: calendar.startOfDay(for: now), to: calendar.startOfDay(for: day)).day ?? -1
        guard left >= 0 else { return nil }
        let step: (String, String, ScriptFade, Audience)
        switch left {
        case 0:
            step = ("One calm run", "Read it through once with the whole script in front of a friendly room. Then stop practising and go and give it.", .full, .friendlyRoom)
        case 1:
            step = ("Dress rehearsal", "From memory, in front of the hostile room. Get through it without stopping, whatever they do.", .none, .hostileRoom)
        case 2:
            step = ("First words only", "Only the first word of each sentence shows. The hostile room is watching.", .firstWords, .hostileRoom)
        case 3, 4:
            step = ("Some words hidden", "Every other word is hidden. A friendly room listens.", .some, .friendlyRoom)
        default:
            step = ("Get to know it", "Read it aloud with the whole script, no audience yet. Aim for your target time.", .full, .none)
        }
        return SpeechDayStep(daysLeft: left, title: step.0, detail: step.1, fade: step.2, audience: step.3)
    }
}

/// How a take's length compares with the speech's target: "2:48 · target 3:00 · on target".
enum TargetTime {
    /// Within this many seconds (or a tenth of the target, if more) counts as on target.
    static let slack = 10.0

    static func line(duration: Double, target: Double) -> String {
        let allowed = max(slack, target * 0.1)
        let gap = duration - target
        let verdict: String
        if abs(gap) <= allowed {
            verdict = "on target"
        } else if gap < 0 {
            verdict = "\(clock(-gap)) short"
        } else {
            verdict = "\(clock(gap)) over"
        }
        return "\(clock(duration)) · target \(clock(target)) · \(verdict)"
    }

    static func clock(_ seconds: Double) -> String {
        let whole = Int(seconds.rounded())
        return String(format: "%d:%02d", whole / 60, whole % 60)
    }

    /// Live pace against the target while speaking: words recognised so far against the words
    /// the speaker should have reached by now. Nil too early in the take to say.
    static func pace(elapsed: Double, spoken: Int, target: Double, words: Int) -> String? {
        guard elapsed >= 8, target > 0, words > 0 else { return nil }
        let expected = Double(words) * min(elapsed / target, 1)
        let lead = Double(spoken) - expected
        let band = max(4, Double(words) * 0.06)
        if lead > band { return "Ahead of time · slow down a little" }
        if lead < -band { return "Behind time · pick it up a little" }
        return "On pace for your target"
    }
}

/// A short check of a script's words that stays the same from launch to launch (unlike
/// `hashValue`): FNV-1a over the text with its spacing tidied.
enum ScriptCheck {
    static func of(_ text: String) -> String {
        let tidy = text.split(whereSeparator: \.isWhitespace).joined(separator: " ")
        var hash: UInt64 = 0xcbf29ce484222325
        for byte in tidy.utf8 {
            hash ^= UInt64(byte)
            hash = hash &* 0x100000001b3
        }
        return String(hash, radix: 16)
    }
}
