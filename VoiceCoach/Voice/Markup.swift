import Foundation

/// A take's words with its fillers, rushed stretches and pauses marked. Built from `TakeWords`.
struct MarkedTake: Equatable {
    enum PauseKind: Equatable {
        /// About 0.4 to 1.5 seconds: long enough to breathe and let a point land.
        case useful
        /// Between a useful pause and a freeze.
        case longer
        /// Over about 2.5 seconds.
        case freeze
    }

    enum Piece: Equatable {
        case word(text: String, filler: Bool, rushed: Bool)
        case pause(seconds: Double, kind: PauseKind)
    }

    let pieces: [Piece]
    /// When each piece happened in the take, in seconds from the start: a word's start, a pause's
    /// start. Empty when the take has no usable word timing.
    var times: [Double] = []
    let fillerCount: Int
    /// Separate stretches of rushed words.
    let rushedCount: Int
    let usefulPauses: Int
    let longerPauses: Int
    let freezes: Int
    /// False when the recogniser gave no usable word timing: fillers are marked, pace and pauses are not.
    let hasTiming: Bool

    var pauseCount: Int { usefulPauses + longerPauses + freezes }
    var isEmpty: Bool { pieces.isEmpty }
}

/// Pure marking rules. The same words always give the same marks. All thresholds are here; none has
/// been tuned on real takes yet.
enum Markup {
    /// Gaps between words shorter than this are not shown.
    static let shortestPause = 0.4
    /// A pause up to this long counts as useful.
    static let usefulUpTo = 1.5
    /// A pause longer than this is a freeze.
    static let freezeOver = 2.5
    /// Local pace is measured over this many words in a row. Twelve words (about four seconds) is
    /// long enough that an ordinary quick phrase between two breaths is not called rushed.
    static let window = 12
    /// A stretch is rushed at this many words a minute or more…
    static let rushedAbove = 190.0
    /// …or when it is this many times the speaker's own average, and at least `rushedFloor`.
    static let rushedRatio = 1.4
    static let rushedFloor = 150.0

    static func mark(_ words: [TimedWord]) -> MarkedTake {
        // Which recognised pieces hold a filler, using the same rule as the Fillers score.
        var tokens: [String] = []
        var owner: [Int] = []
        var tokenCounts: [Int] = []
        for (index, word) in words.enumerated() {
            let found = Analyzer.tokens(of: word.text)
            tokenCounts.append(max(found.count, 1))
            for token in found {
                tokens.append(token)
                owner.append(index)
            }
        }
        var isFiller = [Bool](repeating: false, count: words.count)
        let fillers = Analyzer.fillerRanges(tokens)
        for range in fillers {
            for position in range { isFiller[owner[position]] = true }
        }

        let timed = hasTiming(words)
        let isRushed = timed ? rushed(words, tokenCounts: tokenCounts) : [Bool](repeating: false, count: words.count)

        var pieces: [MarkedTake.Piece] = []
        var times: [Double] = []
        var useful = 0
        var longer = 0
        var freezes = 0
        var stretches = 0
        for (index, word) in words.enumerated() {
            if isRushed[index], index == 0 || !isRushed[index - 1] { stretches += 1 }
            pieces.append(.word(text: word.text, filler: isFiller[index], rushed: isRushed[index]))
            times.append(word.start)
            guard timed, index + 1 < words.count else { continue }
            let gap = words[index + 1].start - word.end
            guard gap >= shortestPause else { continue }
            let kind: MarkedTake.PauseKind
            if gap > freezeOver {
                kind = .freeze
                freezes += 1
            } else if gap <= usefulUpTo {
                kind = .useful
                useful += 1
            } else {
                kind = .longer
                longer += 1
            }
            pieces.append(.pause(seconds: gap, kind: kind))
            times.append(word.end)
        }
        return MarkedTake(pieces: pieces, times: timed ? times : [], fillerCount: fillers.count, rushedCount: stretches,
                          usefulPauses: useful, longerPauses: longer, freezes: freezes, hasTiming: timed)
    }

    /// Word timing is usable when the words run forward in time. Some takes only get a partial
    /// result from the recogniser, which can report every word at 0 seconds.
    static func hasTiming(_ words: [TimedWord]) -> Bool {
        guard words.count >= 2, let first = words.first, let last = words.last, last.start > first.start else { return false }
        for index in 1..<words.count where words[index].start < words[index - 1].start { return false }
        return true
    }

    /// Marks every word that sits in a run of `window` words spoken at a rushed pace.
    static func rushed(_ words: [TimedWord], tokenCounts: [Int]) -> [Bool] {
        var marks = [Bool](repeating: false, count: words.count)
        guard words.count >= window, tokenCounts.count == words.count,
              let first = words.first, let last = words.last else { return marks }
        let wholeSpan = last.end - first.start
        guard wholeSpan > 1 else { return marks }
        let total = tokenCounts.reduce(0, +)
        let average = Double(total) / wholeSpan * 60
        let limit = min(rushedAbove, max(rushedFloor, average * rushedRatio))
        for startIndex in 0...(words.count - window) {
            let endIndex = startIndex + window - 1
            let span = words[endIndex].end - words[startIndex].start
            guard span > 0.5 else { continue }
            var count = 0
            for index in startIndex...endIndex { count += tokenCounts[index] }
            let pace = Double(count) / span * 60
            if pace >= limit {
                for index in startIndex...endIndex { marks[index] = true }
            }
        }
        return marks
    }
}
