import Combine
import Foundation
import UIKit

/// What is kept of a take besides its scores, so its print and result can be shown again:
/// measurements, and the recognised words with their timing. The audio is a separate file (`TakeAudio`).
struct SavedTake: Codable, Equatable {
    /// `VoiceType` raw value at the time of the take. Kept as text so a type that is renamed or
    /// removed later still decodes (see `VoiceType.init(saved:)`).
    let type: String
    let voiceprint: VoiceprintData
    let measures: Measures
    let skipNote: String?
    /// Nil for takes saved before words were kept. Optional, so those takes still decode.
    let spoken: TakeWords?
}

/// One saved take: its scores, and what is needed to show its result again.
struct HistoryEntry: Codable, Identifiable, Equatable {
    let id: UUID
    let date: Date
    let total: Int
    /// Sub-scores by metric name. Skipped metrics are absent.
    let scores: [String: Int]
    let duration: Double
    /// Nil for takes saved before prints were kept.
    let take: SavedTake?
    /// The id of the Library piece this take was of. Nil for a take from the Stage or
    /// a drill, and for takes saved before the Library existed.
    let piece: String?
    /// One Take and curveball details. Nil for an ordinary take and for takes saved before the
    /// stakes existed.
    let extras: TakeExtras?
    /// The user's very first take, whose sound is kept for good. Marked on the take, not worked out
    /// from dates, which move when the phone's clock is changed.
    var isFirst: Bool? = nil

    enum CodingKeys: String, CodingKey {
        case id, date, total, scores, duration, take, piece, extras, isFirst
    }

    func score(_ metric: Metric) -> Int? { scores[metric.rawValue] }

    /// The voice type saved with the take. Nil for takes saved before prints were kept.
    var voiceType: VoiceType? { take.map { VoiceType(saved: $0.type) } }

    /// The take's result, rebuilt from what was saved. Nil for takes saved before prints were kept.
    var analysis: Analysis? {
        guard let take else { return nil }
        var measured: [Metric: Int] = [:]
        for metric in Metric.allCases {
            if let score = scores[metric.rawValue] { measured[metric] = score }
        }
        return Analysis(total: total, scores: measured, skipNote: take.skipNote, measures: take.measures, duration: duration, voiceprint: take.voiceprint, spoken: take.spoken)
    }
}

extension HistoryEntry {
    /// Decodes by hand so that an entry from an older version (no `take`), or one whose saved print
    /// can't be read, still loads with its scores.
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        date = try container.decode(Date.self, forKey: .date)
        total = try container.decode(Int.self, forKey: .total)
        scores = try container.decode([String: Int].self, forKey: .scores)
        duration = try container.decode(Double.self, forKey: .duration)
        take = try? container.decodeIfPresent(SavedTake.self, forKey: .take)
        piece = try? container.decodeIfPresent(String.self, forKey: .piece)
        extras = try? container.decodeIfPresent(TakeExtras.self, forKey: .extras)
        isFirst = try? container.decodeIfPresent(Bool.self, forKey: .isFirst)
    }
}

/// iOS can start the app before the phone's first unlock, when nothing saved can be read yet.
@MainActor
enum SavedData {
    static var isReadable: Bool { UIApplication.shared.isProtectedDataAvailable }

    /// Fires when saved files and settings may have become readable.
    static var mayBeReadable: AnyPublisher<Void, Never> {
        NotificationCenter.default.publisher(for: UIApplication.protectedDataDidBecomeAvailableNotification)
            .merge(with: NotificationCenter.default.publisher(for: UIApplication.didBecomeActiveNotification))
            .map { _ in () }
            .receive(on: DispatchQueue.main)
            .eraseToAnyPublisher()
    }
}

/// Score history as a JSON file in Application Support. Stays on the device.
@MainActor
final class HistoryStore: ObservableObject {
    @Published private(set) var entries: [HistoryEntry] = []
    /// Set when the history file couldn't be written, so the app can say so.
    @Published private(set) var saveFailed = false

    private let fileURL: URL?
    /// The file is there but couldn't be read (for example, the phone has not been unlocked since it
    /// restarted). Nothing is written over it until it has been read.
    private var unread = false
    private var cancellables = Set<AnyCancellable>()

    init(filename: String = "history.json") {
        let folder = AppFolders.support
        fileURL = folder?.appendingPathComponent(filename)
        load()
        SavedData.mayBeReadable
            .sink { [weak self] in self?.retryLoad() }
            .store(in: &cancellables)
    }

    /// Reads a history file that couldn't be read before, and saves any takes made meanwhile with it.
    func retryLoad() {
        guard unread else { return }
        let made = entries
        load()
        guard !unread else { return }
        guard !made.isEmpty else {
            saveFailed = false
            return
        }
        entries += made.filter { new in !entries.contains { $0.id == new.id } }.map { entry in
            var entry = entry
            if entries.contains(where: { $0.isFirst == true }) { entry.isFirst = nil }
            return entry
        }
        save()
    }

    var latest: HistoryEntry? { entries.last }

    /// The take's place in the history, counting from 1 (the Nº on its print). 0 if it isn't saved.
    func number(of entry: HistoryEntry) -> Int {
        (entries.firstIndex { $0.id == entry.id } ?? -1) + 1
    }

    /// The ids of the Library pieces that have at least one take.
    var takenPieces: Set<String> {
        Set(entries.compactMap { $0.piece })
    }

    /// Saves a take and returns its entry (its `id` names the take's audio file).
    /// `piece` is the id of the Library piece it was of, if any. `extras` carries One Take and
    /// curveball details; an empty one is not stored.
    @discardableResult
    func add(_ analysis: Analysis, date: Date = Date(), piece: String? = nil, extras: TakeExtras? = nil) -> HistoryEntry {
        var scores: [String: Int] = [:]
        for metric in analysis.available {
            if let score = analysis.scores[metric] { scores[metric.rawValue] = score }
        }
        let take = SavedTake(type: analysis.voiceType.rawValue, voiceprint: analysis.voiceprint, measures: analysis.measures, skipNote: analysis.skipNote, spoken: analysis.spoken)
        let entry = HistoryEntry(id: UUID(), date: date, total: analysis.total, scores: scores, duration: analysis.duration, take: take, piece: piece, extras: (extras?.isEmpty ?? true) ? nil : extras, isFirst: entries.isEmpty ? true : nil)
        entries.append(entry)
        save()
        return entry
    }

    /// The takes whose audio is no longer kept: every take except the first one (kept for good) and
    /// the most recent `TakeAudio.keepLatest`. Their prints, words and scores stay.
    var audioLeavers: [UUID] {
        guard entries.count > TakeAudio.keepLatest + 1 else { return [] }
        let first = entries.first { $0.isFirst == true } ?? entries.first
        return entries.dropLast(TakeAudio.keepLatest).filter { $0.id != first?.id }.map { $0.id }
    }

    private func load() {
        guard let fileURL else { return }
        guard let data = try? Data(contentsOf: fileURL) else {
            unread = FileManager.default.fileExists(atPath: fileURL.path)
            if unread { saveFailed = true }
            return
        }
        unread = false
        let decoder = JSONDecoder()
        decoder.nonConformingFloatDecodingStrategy = .convertFromString(positiveInfinity: "inf", negativeInfinity: "-inf", nan: "nan")
        decoder.dateDecodingStrategy = .iso8601
        // One damaged entry is skipped; it must not hide every other take.
        let saved = (try? decoder.decode([Lossy<HistoryEntry>].self, from: data)) ?? []
        let readable = saved.compactMap { $0.value }
        entries = readable.sorted { $0.date < $1.date }
        // Takes from before the first one was marked: the oldest is it.
        if !entries.isEmpty, !entries.contains(where: { $0.isFirst == true }) { entries[0].isFirst = true }
        if saved.isEmpty || readable.count < saved.count {
            // Something could not be read: keep a copy the next save can't overwrite. Older copies stay.
            let stamp = Int(Date().timeIntervalSince1970)
            let backup = fileURL.deletingLastPathComponent().appendingPathComponent("history.bad-\(stamp).json")
            try? FileManager.default.copyItem(at: fileURL, to: backup)
        }
    }

    private func save() {
        guard let fileURL else {
            saveFailed = true
            return
        }
        if unread {
            retryLoad()
            if unread { saveFailed = true }
            return
        }
        do {
            try FileManager.default.createDirectory(at: fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)
            let encoder = JSONEncoder()
            encoder.dateEncodingStrategy = .iso8601
            // One number that isn't a number must not stop every later take from being saved.
            encoder.nonConformingFloatEncodingStrategy = .convertToString(positiveInfinity: "inf", negativeInfinity: "-inf", nan: "nan")
            try encoder.encode(entries).write(to: fileURL, options: .atomic)
            saveFailed = false
        } catch {
            saveFailed = true
        }
    }
}
