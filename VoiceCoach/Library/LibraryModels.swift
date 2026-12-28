import Foundation

/// Decodes one element of a list, or nothing when that element is malformed, so one bad entry in
/// a bundled file doesn't lose the rest.
struct Lossy<Value: Decodable>: Decodable {
    let value: Value?

    init(from decoder: Decoder) throws {
        value = try? Value(from: decoder)
    }
}

/// Forgiving readers for the bundled JSON files: a missing, null or wrongly typed field gives nil.
enum Flexible {
    /// Text with the white space trimmed off its ends. Nil when missing or empty.
    static func text<Key: CodingKey>(_ container: KeyedDecodingContainer<Key>, _ key: Key) -> String? {
        guard let raw = try? container.decodeIfPresent(String.self, forKey: key) else { return nil }
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    /// A whole number written as a number or as text.
    static func int<Key: CodingKey>(_ container: KeyedDecodingContainer<Key>, _ key: Key) -> Int? {
        if let value = try? container.decodeIfPresent(Int.self, forKey: key) { return value }
        if let value = try? container.decodeIfPresent(Double.self, forKey: key) { return Int(exactly: value.rounded()) }
        if let text = try? container.decodeIfPresent(String.self, forKey: key) { return Int(text) }
        return nil
    }
}

extension Metric {
    /// The sub-score a piece's "focus" or a lesson's "skill" is about. The files say "pauses"
    /// where the score is called Steadiness. Nil for a word the app does not score.
    init?(skill: String) {
        switch skill.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() {
        case "pace": self = .pace
        case "fillers", "filler": self = .fillers
        case "expression", "pitch": self = .expression
        case "pauses", "pause", "steadiness": self = .steadiness
        case "clarity", "articulation": self = .clarity
        default: return nil
        }
    }
}

/// One thing to record a take of: a text to read aloud, or a prompt to answer in your own words.
struct Piece: Identifiable, Hashable, Sendable {
    enum Kind: String, Sendable {
        case respond, read
    }

    let id: String
    let title: String
    let kind: Kind
    /// For `read`: the text, with "\n" between the lines of a poem.
    /// For `respond`: the prompt on the first line and its guidance on the lines after it.
    let text: String
    let author: String?
    let year: Int?
    let source: String?
    /// What the piece is good practice for, as the file words it ("pace", "pauses", …).
    let focus: String?
    /// 1 (easy) to 3 (hard).
    let level: Int
    /// The longest a take of it may run: the Library's hard limit, longer for the user's own speeches.
    var longest: Double = Recorder.hardLimit
    /// The user's own speech: how long they want it to last, in seconds.
    var target: Double? = nil

    /// The question or task of a `respond` piece.
    var prompt: String {
        text.split(separator: "\n", omittingEmptySubsequences: true).first.map { String($0) } ?? text
    }

    /// How to go about answering a `respond` piece. Nil when the file gives none.
    var guidance: String? {
        let lines = text.split(separator: "\n", omittingEmptySubsequences: true).dropFirst().map { String($0) }
        return lines.isEmpty ? nil : lines.joined(separator: "\n")
    }

    /// How long a take of this piece may last. A text to read gets time to read all of it at an
    /// easy pace (130 words a minute) with a little to spare, in steps of five seconds, from the
    /// Stage's 30 seconds up to the hard limit. A prompt to answer is a 20-to-30-second answer.
    var takeSeconds: Double {
        guard kind == .read else { return Recorder.stageLimit }
        let words = text.split(whereSeparator: { $0.isWhitespace }).count
        let needed = Double(words) / 130 * 60 + 8
        // With a target, room for running a little over it.
        let wanted = max(needed, (target ?? 0) * 1.25)
        let stepped = (wanted / 5).rounded(.up) * 5
        return min(max(stepped, Recorder.stageLimit), longest)
    }

    /// "Abraham Lincoln · 1863", or whichever of the two the file gives.
    var byline: String? {
        var parts: [String] = []
        if let author { parts.append(author) }
        if let year { parts.append(String(year)) }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }

    /// The label line under the title in a list: byline where there is one, then the level.
    var detailLine: String {
        var parts: [String] = []
        if let byline { parts.append(byline) }
        parts.append("Level \(level)")
        return parts.joined(separator: " · ")
    }
}

extension Piece: Decodable {
    enum CodingKeys: String, CodingKey {
        case id, title, kind, text, author, year, source, focus, level
    }

    /// A piece needs an id, a title and a text. Everything else has a safe default.
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        guard let id = Flexible.text(container, .id),
              let title = Flexible.text(container, .title),
              let text = Flexible.text(container, .text) else {
            throw DecodingError.dataCorruptedError(forKey: .id, in: container, debugDescription: "A piece needs an id, a title and a text.")
        }
        let kindName = Flexible.text(container, .kind) ?? ""
        let level = Flexible.int(container, .level) ?? 1
        self.init(
            id: id,
            title: title,
            kind: Kind(rawValue: kindName.lowercased()) ?? .read,
            text: text,
            author: Flexible.text(container, .author),
            year: Flexible.int(container, .year),
            source: Flexible.text(container, .source),
            focus: Flexible.text(container, .focus),
            level: min(max(level, 1), 3)
        )
    }
}

/// A collection of pieces on one theme.
struct PieceCollection: Identifiable, Hashable, Sendable {
    let id: String
    let title: String
    let blurb: String
    let pieces: [Piece]
}

extension PieceCollection: Decodable {
    enum CodingKeys: String, CodingKey {
        case id, title, blurb, pieces
    }

    /// A collection needs an id, a title and at least one readable piece.
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let pieces = try container.decode([Lossy<Piece>].self, forKey: .pieces).compactMap { $0.value }
        guard let id = Flexible.text(container, .id),
              let title = Flexible.text(container, .title),
              !pieces.isEmpty else {
            throw DecodingError.dataCorruptedError(forKey: .pieces, in: container, debugDescription: "A collection needs an id, a title and a piece.")
        }
        self.init(id: id, title: title, blurb: Flexible.text(container, .blurb) ?? "", pieces: pieces)
    }
}

/// The shape of `collections.json`: { "version": 1, "collections": [ … ] }.
struct LibraryFile: Decodable {
    let collections: [PieceCollection]

    enum CodingKeys: String, CodingKey {
        case collections
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        collections = try container.decode([Lossy<PieceCollection>].self, forKey: .collections).compactMap { $0.value }
    }
}
