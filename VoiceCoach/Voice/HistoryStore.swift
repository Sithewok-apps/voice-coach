import Foundation

/// One saved Voice Score. Only numbers are kept: no audio and no transcript.
struct HistoryEntry: Codable, Identifiable, Equatable {
    let id: UUID
    let date: Date
    let total: Int
    /// Sub-scores by metric name. Skipped metrics are absent.
    let scores: [String: Int]
    let duration: Double

    func score(_ metric: Metric) -> Int? { scores[metric.rawValue] }
}

/// Score history as a JSON file in Application Support. Stays on the device.
@MainActor
final class HistoryStore: ObservableObject {
    @Published private(set) var entries: [HistoryEntry] = []
    /// Set when the history file couldn't be written, so the app can say so.
    @Published private(set) var saveFailed = false

    private let fileURL: URL?

    init(filename: String = "history.json") {
        let folder = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
        fileURL = folder?.appendingPathComponent(filename)
        load()
    }

    var latest: HistoryEntry? { entries.last }

    func add(_ analysis: Analysis, date: Date = Date()) {
        var scores: [String: Int] = [:]
        for metric in analysis.available {
            if let score = analysis.scores[metric] { scores[metric.rawValue] = score }
        }
        entries.append(HistoryEntry(id: UUID(), date: date, total: analysis.total, scores: scores, duration: analysis.duration))
        save()
    }

    private func load() {
        guard let fileURL, let data = try? Data(contentsOf: fileURL) else { return }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        if let saved = try? decoder.decode([HistoryEntry].self, from: data) {
            entries = saved.sorted { $0.date < $1.date }
        } else {
            // Unreadable file: keep it as history.bad.json so the next save can't overwrite it.
            let backup = fileURL.deletingLastPathComponent().appendingPathComponent("history.bad.json")
            try? FileManager.default.removeItem(at: backup)
            try? FileManager.default.moveItem(at: fileURL, to: backup)
        }
    }

    private func save() {
        guard let fileURL else {
            saveFailed = true
            return
        }
        do {
            try FileManager.default.createDirectory(at: fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)
            let encoder = JSONEncoder()
            encoder.dateEncodingStrategy = .iso8601
            try encoder.encode(entries).write(to: fileURL, options: .atomic)
            saveFailed = false
        } catch {
            saveFailed = true
        }
    }
}
