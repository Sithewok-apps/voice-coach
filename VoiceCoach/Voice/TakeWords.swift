import Foundation

/// One recognised word (or short run of words) with when it was said, in seconds from the start of
/// the take. Short keys keep the history file small.
struct TimedWord: Codable, Equatable, Sendable {
    let text: String
    let start: Double
    let duration: Double

    enum CodingKeys: String, CodingKey {
        case text = "t"
        case start = "s"
        case duration = "d"
    }

    var end: Double { start + max(duration, 0) }
}

/// The words of one take, kept with the take on this iPhone so it can be shown marked up later.
struct TakeWords: Codable, Equatable, Sendable {
    /// Empty when nothing was recognised.
    let words: [TimedWord]
    /// Why there are no words, when on-device recognition could not run for this take.
    let note: String?

    /// `words` is nil when recognition did not run; `note` then says why.
    static func make(words spoken: [SpokenWord]?, note: String?) -> TakeWords {
        guard let spoken else { return TakeWords(words: [], note: note ?? "Speech recognition did not run for this take.") }
        var timed: [TimedWord] = []
        timed.reserveCapacity(spoken.count)
        for word in spoken {
            let text = word.text.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !text.isEmpty else { continue }
            timed.append(TimedWord(text: text, start: rounded(word.start), duration: rounded(word.duration)))
        }
        return TakeWords(words: timed, note: nil)
    }

    /// Two decimals (10 ms) is finer than the recogniser's timing and keeps the saved file short.
    private static func rounded(_ value: Double) -> Double {
        guard value.isFinite, value > 0 else { return 0 }
        return (value * 100).rounded() / 100
    }
}
