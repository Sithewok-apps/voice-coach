import Foundation

/// What happened around one curveball card. Saved with the take.
struct ComposureResult: Codable, Equatable, Sendable, Identifiable {
    enum Outcome: String, Codable, Sendable {
        case steady, spedUp, slowedDown, louder, quieter, paused, froze, unknown
    }

    /// What the verdict was worked out from.
    enum Basis: String, Codable, Sendable {
        /// Pace from the timed words.
        case words
        /// Pauses and loudness from the sound, when there were no usable timed words.
        case sound
        /// Too little to go on.
        case none
    }

    let card: String
    /// When the card appeared, in seconds from the start of the take.
    let time: Double
    let outcome: Outcome
    let basis: Basis
    /// The 4 seconds before and after the card: words a minute (`words`) or speech level in dB (`sound`).
    let before: Double?
    let after: Double?
    /// The length of the silence after the card, for `paused` and `froze`.
    let silence: Double?
    /// Seconds from the card until speaking was back (after a silence) or the pace was back near
    /// what it was before. Nil when that did not happen in the take or cannot be worked out.
    let recovery: Double?

    var id: Double { time }
}

/// Composure: compares the 4 seconds before each curveball card with the 4 seconds after it.
///
/// Pure: the same cards, words and levels always give the same results. Nothing is guessed: when
/// a window runs off either end of the take, or there was too little speech before the card,
/// the result is `unknown`.
///
/// For each card at time `t`:
/// 1. Both windows `[t − 4, t]` and `[t, t + 4]` must lie inside the take.
/// 2. With usable word timing and at least `minimumWords` words before the card, pace is used:
///    a silence of `pauseFrom` seconds or more that begins inside the after-window (measured from
///    the card if it began earlier) reads as `paused`, from `freezeFrom` as `froze`, and recovery
///    is the time from the card to the next word. Otherwise pace after ÷ pace before decides:
///    up by `paceChange` or more is `spedUp`, down by as much is `slowedDown`, else `steady`;
///    recovery is the start of the first `settleWindow`-second stretch, from one second after
///    the card, whose pace is within `settleWithin` of the pace before.
/// 3. Without that, the sound is used (20 ms frame levels; a frame is speech when it is within
///    `Envelope.speechRangeDB` of the take's loud level): speech must fill `minimumSpeechShare` of the
///    before-window; silences are read as above; otherwise the mean speech level decides
///    (`louder`/`quieter` from `levelChangeDB`, else `steady`). No recovery time is given for a
///    change of level.
///
/// All thresholds are first guesses and untuned.
enum Composure {
    static let window = 4.0
    static let minimumWords = 4
    static let paceChange = 0.25
    static let minimumWordChange = 3
    static let pauseFrom = 1.2
    static let freezeFrom = 2.0
    static let levelChangeDB = 3.0
    static let minimumSpeechShare = 0.3
    static let settleWindow = 3.0
    static let settleStep = 0.5
    static let settleWithin = 0.2

    /// `levels` are dBFS frame levels from `Envelope.frameLevels`, `frameSeconds` apart.
    /// `duration` is the length of the take in seconds.
    static func assess(cards: [CurveballMoment], words: [TimedWord], levels: [Double], frameSeconds: Double = Envelope.frameSeconds, duration: Double) -> [ComposureResult] {
        let timed = Markup.hasTiming(words) ? words : []
        let speech = speechFrames(levels)
        var results: [ComposureResult] = []
        for card in cards {
            let t = card.time
            var result = ComposureResult(card: card.text, time: t, outcome: .unknown, basis: .none, before: nil, after: nil, silence: nil, recovery: nil)
            if t - window >= 0, t + window <= duration {
                if let fromWords = byWords(card, words: timed, duration: duration) {
                    result = fromWords
                } else if let fromSound = bySound(card, levels: levels, speech: speech, frameSeconds: frameSeconds) {
                    result = fromSound
                }
            }
            results.append(result)
        }
        return results
    }

    // MARK: Words

    static func byWords(_ card: CurveballMoment, words: [TimedWord], duration: Double) -> ComposureResult? {
        let t = card.time
        let countBefore = wordCount(words, from: t - window, to: t)
        guard countBefore >= minimumWords else { return nil }
        // Words that stop before the card is over mean the transcript was cut short, not that the
        // speaker froze: leave this card to the sound.
        guard let lastWord = words.last, lastWord.end >= t + window else { return nil }
        let countAfter = wordCount(words, from: t, to: t + window)
        let before = pace(words, from: t - window, to: t)
        let after = pace(words, from: t, to: t + window)

        // The longest silence that begins inside the after-window, measured from the card at the earliest.
        var longest = 0.0
        var resumed: Double?
        for index in words.indices {
            let gapStart = max(words[index].end, t)
            let isLast = index == words.count - 1
            let gapEnd = isLast ? duration : words[index + 1].start
            guard gapEnd > t, gapStart < t + window, gapEnd - gapStart > longest else { continue }
            longest = gapEnd - gapStart
            resumed = isLast ? nil : gapEnd
        }
        if longest >= pauseFrom {
            return ComposureResult(card: card.text, time: t, outcome: longest >= freezeFrom ? .froze : .paused, basis: .words, before: before.rounded(), after: after.rounded(), silence: rounded(longest), recovery: resumed.map { rounded($0 - t) })
        }

        let ratio = before > 0 ? after / before : 1
        var outcome = ComposureResult.Outcome.steady
        // A window this short holds few words, so one word more or less must not change the verdict.
        let clearChange = abs(countAfter - countBefore) >= minimumWordChange
        if clearChange, ratio >= 1 + paceChange { outcome = .spedUp }
        if clearChange, ratio <= 1 - paceChange { outcome = .slowedDown }
        var recovery: Double?
        if outcome != .steady {
            var start = t + 1
            while start + settleWindow <= duration {
                let now = pace(words, from: start, to: start + settleWindow)
                if abs(now - before) <= settleWithin * before {
                    recovery = rounded(start - t)
                    break
                }
                start += settleStep
            }
        }
        return ComposureResult(card: card.text, time: t, outcome: outcome, basis: .words, before: before.rounded(), after: after.rounded(), silence: nil, recovery: recovery)
    }

    /// Words that start in `from..<to`. An entry holding several words counts each of them.
    static func wordCount(_ words: [TimedWord], from: Double, to: Double) -> Int {
        var count = 0
        for word in words where word.start >= from && word.start < to {
            count += max(1, word.text.split(separator: " ").count)
        }
        return count
    }

    /// Words a minute over `from..<to`.
    static func pace(_ words: [TimedWord], from: Double, to: Double) -> Double {
        guard to > from else { return 0 }
        return Double(wordCount(words, from: from, to: to)) / (to - from) * 60
    }

    // MARK: Sound

    /// True for each frame that counts as speech: within `Envelope.speechRangeDB` of the loud
    /// (95th percentile) frame level. All false when the take is silent.
    static func speechFrames(_ levels: [Double]) -> [Bool] {
        guard !levels.isEmpty else { return [] }
        let loud = levels.sorted()[min(levels.count - 1, Int(Double(levels.count) * 0.95))]
        guard loud > Envelope.silenceFloorDB else { return [Bool](repeating: false, count: levels.count) }
        let threshold = loud - Envelope.speechRangeDB
        return levels.map { $0 > threshold }
    }

    static func bySound(_ card: CurveballMoment, levels: [Double], speech: [Bool], frameSeconds: Double) -> ComposureResult? {
        guard frameSeconds > 0, speech.count == levels.count else { return nil }
        let t = card.time
        let first = Int(((t - window) / frameSeconds).rounded())
        let middle = Int((t / frameSeconds).rounded())
        let last = min(levels.count, Int(((t + window) / frameSeconds).rounded()))
        guard first >= 0, middle > first, last > middle, last <= levels.count else { return nil }

        let before = meanSpeechLevel(levels, speech, first..<middle)
        guard let beforeLevel = before.level, before.share >= minimumSpeechShare else { return nil }

        // The longest run of non-speech frames that begins inside the after-window.
        var longest = 0
        var resumedAt: Int?
        var index = middle
        while index < last {
            if speech[index] {
                index += 1
                continue
            }
            var end = index
            while end < speech.count, !speech[end] { end += 1 }
            if end - index > longest {
                longest = end - index
                resumedAt = end < speech.count ? end : nil
            }
            index = end
        }
        let silence = Double(longest) * frameSeconds
        let after = meanSpeechLevel(levels, speech, middle..<last)
        if silence >= pauseFrom {
            return ComposureResult(card: card.text, time: t, outcome: silence >= freezeFrom ? .froze : .paused, basis: .sound, before: rounded(beforeLevel), after: after.level.map { rounded($0) }, silence: rounded(silence), recovery: resumedAt.map { rounded(Double($0) * frameSeconds - t) })
        }
        guard let afterLevel = after.level else { return nil }
        var outcome = ComposureResult.Outcome.steady
        if afterLevel - beforeLevel >= levelChangeDB { outcome = .louder }
        if afterLevel - beforeLevel <= -levelChangeDB { outcome = .quieter }
        return ComposureResult(card: card.text, time: t, outcome: outcome, basis: .sound, before: rounded(beforeLevel), after: rounded(afterLevel), silence: nil, recovery: nil)
    }

    /// The mean level of the speech frames in `range`, and the share of the range that is speech.
    static func meanSpeechLevel(_ levels: [Double], _ speech: [Bool], _ range: Range<Int>) -> (level: Double?, share: Double) {
        var sum = 0.0
        var count = 0
        for index in range where speech[index] {
            sum += levels[index]
            count += 1
        }
        guard count > 0, !range.isEmpty else { return (nil, 0) }
        return (sum / Double(count), Double(count) / Double(range.count))
    }

    /// One decimal place.
    static func rounded(_ value: Double) -> Double {
        (value * 10).rounded() / 10
    }
}
