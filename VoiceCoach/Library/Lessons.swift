import Foundation

/// A short read about one speaking skill, with something to try afterwards.
struct Lesson: Identifiable, Hashable, Sendable {
    let id: String
    let title: String
    /// The skill in the file's own word: "pace", "pauses", "breath", "structure", …
    let skill: String
    /// Reading time in whole minutes.
    let minutes: Int
    let summary: String
    /// The paragraphs, in order.
    let body: [String]
    /// What to try after reading. Empty when the file gives nothing.
    let tryIt: String
    /// The id of a Library piece that suits the lesson. Nil when there is none.
    let piece: String?

    /// The sub-score the lesson is about. Nil for skills the app does not score (breath, nerves, …).
    var metric: Metric? { Metric(skill: skill) }

    /// "Pace · 1 min"
    var detailLine: String {
        (skill.isEmpty ? "Lesson" : skill) + " · \(minutes) min"
    }
}

extension Lesson: Decodable {
    enum CodingKeys: String, CodingKey {
        case id, title, skill, minutes, summary, body, piece
        case tryIt = "try"
    }

    /// A lesson needs an id, a title and at least one paragraph. Everything else has a safe default.
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        var paragraphs: [String] = []
        if let list = try? container.decodeIfPresent([Lossy<String>].self, forKey: .body) {
            paragraphs = list.compactMap { $0.value }
        } else if let whole = Flexible.text(container, .body) {
            // One string instead of a list: blank lines separate the paragraphs.
            paragraphs = whole.components(separatedBy: "\n\n")
        }
        paragraphs = paragraphs
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        guard let id = Flexible.text(container, .id),
              let title = Flexible.text(container, .title),
              !paragraphs.isEmpty else {
            throw DecodingError.dataCorruptedError(forKey: .body, in: container, debugDescription: "A lesson needs an id, a title and a body.")
        }
        // About 200 words a minute when the file gives no reading time.
        let words = paragraphs.reduce(0) { $0 + $1.split(separator: " ").count }
        let minutes = Flexible.int(container, .minutes) ?? ((words + 199) / 200)
        self.init(
            id: id,
            title: title,
            skill: Flexible.text(container, .skill) ?? "",
            minutes: max(1, minutes),
            summary: Flexible.text(container, .summary) ?? "",
            body: paragraphs,
            tryIt: Flexible.text(container, .tryIt) ?? "",
            piece: Flexible.text(container, .piece)
        )
    }
}

/// The shape of `lessons.json`: { "version": 1, "lessons": [ … ] }.
struct LessonsFile: Decodable {
    let lessons: [Lesson]

    enum CodingKeys: String, CodingKey {
        case lessons
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        lessons = try container.decode([Lossy<Lesson>].self, forKey: .lessons).compactMap { $0.value }
    }
}

/// The lessons, read once from `lessons.json`. Empty when the file is missing or invalid.
enum Lessons {
    /// The first lessons are free; the rest open with the purchase.
    static let freeCount = 4

    static let all: [Lesson] = {
        var seen = Set<String>()
        let loaded = BundledFile.decode(LessonsFile.self, named: "lessons")?.lessons ?? []
        // The first use of an id wins, so read marks can't be shared by two lessons.
        return loaded.filter { seen.insert($0.id).inserted }
    }()

    static func isFree(_ lesson: Lesson) -> Bool {
        guard let index = all.firstIndex(where: { $0.id == lesson.id }) else { return false }
        return index < freeCount
    }

    /// A lesson about the given sub-score: the first one not yet read, or the first one of all
    /// when every one has been read. Nil when no lesson is about that sub-score.
    static func suggested(for metric: Metric, read: Set<String>) -> Lesson? {
        let matching = all.filter { $0.metric == metric }
        return matching.first { !read.contains($0.id) } ?? matching.first
    }
}

/// Which lessons have been read, kept in UserDefaults on this iPhone.
@MainActor
final class LessonMarks: ObservableObject {
    @Published private(set) var read: Set<String>

    private let key: String
    private let defaults: UserDefaults

    init(key: String = "lessonsRead", defaults: UserDefaults = .standard) {
        self.key = key
        self.defaults = defaults
        read = Set(defaults.stringArray(forKey: key) ?? [])
    }

    func isRead(_ lesson: Lesson) -> Bool {
        read.contains(lesson.id)
    }

    func markRead(_ lesson: Lesson) {
        guard !read.contains(lesson.id) else { return }
        read.insert(lesson.id)
        defaults.set(read.sorted(), forKey: key)
    }
}
