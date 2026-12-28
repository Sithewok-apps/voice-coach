import Foundation
@testable import VoiceCoach

/// A small repeatable random number generator (SplitMix64), so every "random" test can be re-run
/// with the same seed.
struct SeededGenerator: RandomNumberGenerator {
    private var state: UInt64
    init(seed: UInt64) { state = seed }
    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}

/// Made-up takes and room results for the tests.
enum Make {
    /// A fixed time (2027-01-15 18:00 UTC): 5 a.m. or later in every time zone, so no Late Rehearsal.
    static let baseDate = Date(timeIntervalSince1970: 1_800_036_000)

    static let utc: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }()

    static func villain(_ id: String, clips: [String] = [], reacted: Bool = false, wonOver: Bool = false,
                        setOffBy: [String]? = nil) -> RoomVillainResult {
        RoomVillainResult(id: id, name: id, reason: "", reacted: reacted, wonOver: wonOver, clips: clips, setOffBy: setOffBy)
    }

    static func entry(date: Date = baseDate, total: Int = 70, scores: [String: Int] = [:],
                      measures: Measures? = Measures(), piece: String? = nil,
                      villains: [RoomVillainResult]? = nil, duration: Double = 60) -> HistoryEntry {
        let take = measures.map {
            SavedTake(type: "steady", voiceprint: VoiceprintData(contour: [], loudness: []), measures: $0, skipNote: nil, spoken: nil)
        }
        var extras: TakeExtras?
        if let villains {
            var made = TakeExtras()
            made.room = RoomReport(mode: .hostile, pleased: 0, bored: 0, ordinary: 12 - villains.count,
                                   villains: villains, heardWords: true)
            extras = made
        }
        return HistoryEntry(id: UUID(), date: date, total: total, scores: scores, duration: duration,
                            take: take, piece: piece, extras: extras)
    }

    /// A scored take as the analysis would hand it to `HistoryStore.add`.
    static func analysis(total: Int = 72, longestPause: Double = 1.5) -> Analysis {
        var measures = Measures()
        measures.speakingSeconds = 40
        measures.wordCount = 110
        measures.wordsPerMinute = 150
        measures.fillerCount = 3
        measures.longestPause = longestPause
        return Analysis(total: total,
                        scores: [.pace: 70, .fillers: 80, .expression: 60, .steadiness: 75, .clarity: 72],
                        skipNote: nil, measures: measures, duration: 45,
                        voiceprint: VoiceprintData(contour: [0, 0.25, -0.5], loudness: [0.2, 0.9]), spoken: nil)
    }
}

/// The real cast list (`Content/room.json`) as bundled in the app. The video clips are not on
/// GitHub, so `RoomLibrary.people` (which needs the clips) is empty in CI; the director is fed the
/// manifest directly instead.
enum Manifest {
    private struct File: Decodable { let people: [RoomPerson] }
    static let people: [RoomPerson] = BundledFile.decode(File.self, named: "room")?.people ?? []
}
