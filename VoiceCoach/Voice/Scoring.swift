import Foundation

/// Turns measurements into 0–100 sub-scores and combines them into the Voice Score.
/// Every threshold is here, in one place, so it can be tuned against real recordings.
enum Scoring {
    /// A sub-score under this is "weak" and gets a tip.
    static let weakBelow = 70

    /// Weights of the sub-scores (they add up to 1). Clarity is 0: the recogniser's confidence says as
    /// much about accents, names and the microphone as about the speaker, so it is shown but not counted.
    /// A full take only gets a total when every weighted part was measured (`Analyzer.score`).
    static func weight(_ metric: Metric) -> Double {
        switch metric {
        case .pace: return 0.30
        case .fillers: return 0.20
        case .expression: return 0.25
        case .steadiness: return 0.25
        case .clarity: return 0
        }
    }

    /// Pace: 100 from 110 to 175 words per minute. Falls in a straight line to 0 at 60 (slow) and at 240 (fast).
    /// The slow end is wide because great speeches are often read at 100 to 130.
    static func pace(wordsPerMinute wpm: Double) -> Int {
        if wpm < 110 { return whole(ramp(wpm, zeroAt: 60, fullAt: 110)) }
        if wpm > 175 { return whole(ramp(wpm, zeroAt: 240, fullAt: 175)) }
        return 100
    }

    /// Fillers: 100 at one filler a minute or fewer, falling in a straight line to 0 at twelve a minute.
    static func fillers(perMinute: Double) -> Int {
        whole(ramp(perMinute, zeroAt: 12, fullAt: 1))
    }

    /// Expression: spread (standard deviation) of pitch in semitones. 0 at 0.5 (flat), 100 at 3.0 or more.
    static func expression(semitoneSD: Double) -> Int {
        whole(ramp(semitoneSD, zeroAt: 0.5, fullAt: 3.0))
    }

    /// Long pauses (2 s or more) that cost nothing: a speaker may hold a dramatic pause or two.
    static let freeLongPauses = 2

    /// Pauses: 100 when 8–30% of the speaking time is pauses. With fewer pauses it eases down to 60 at none
    /// (rushed). With more it falls to 0 at 60%. After the first two, each pause of 2 seconds or more
    /// costs 10 points (at most 30).
    static func pauses(share: Double, longPauses: Int) -> Double {
        var score: Double
        if share < 0.08 {
            score = 60 + 0.4 * ramp(share, zeroAt: 0, fullAt: 0.08)
        } else if share > 0.30 {
            score = ramp(share, zeroAt: 0.60, fullAt: 0.30)
        } else {
            score = 100
        }
        score -= 10 * Double(min(max(longPauses - freeLongPauses, 0), 3))
        return max(0, score)
    }

    /// Loudness: second-to-second spread in dB. 100 at 6 dB or less, 0 at 12 dB or more. Natural emphasis
    /// moves loudness a few dB; only big swings (drifting away from the phone, shouting then trailing off) count.
    static func loudness(spreadDB: Double) -> Double {
        ramp(spreadDB, zeroAt: 12, fullAt: 6)
    }

    /// Steadiness: half pauses, half loudness. Pauses only, when the take is too short to compare loudness.
    static func steadiness(pauseShare: Double, longPauses: Int, loudnessSD: Double?) -> Int {
        let pauseScore = pauses(share: pauseShare, longPauses: longPauses)
        guard let loudnessSD else { return whole(pauseScore) }
        return whole(0.5 * pauseScore + 0.5 * loudness(spreadDB: loudnessSD))
    }

    /// Clarity: average recogniser confidence per word. 0 at 0.55 or less, 100 at 0.92 or more.
    static func clarity(confidence: Double) -> Int {
        whole(ramp(confidence, zeroAt: 0.55, fullAt: 0.92))
    }

    /// Weighted average of the measured sub-scores. Summed in a fixed order so the result never varies.
    static func total(_ scores: [Metric: Int]) -> Int {
        var sum = 0.0
        var weights = 0.0
        for metric in Metric.allCases {
            guard let score = scores[metric] else { continue }
            sum += weight(metric) * Double(score)
            weights += weight(metric)
        }
        guard weights > 0 else { return 0 }
        return whole(sum / weights)
    }

    /// 0 at `zeroAt`, 100 at `fullAt`, a straight line between, flat outside. Works in either direction.
    static func ramp(_ value: Double, zeroAt: Double, fullAt: Double) -> Double {
        guard value.isFinite, zeroAt != fullAt else { return 0 }
        let t = (value - zeroAt) / (fullAt - zeroAt)
        return 100 * min(1, max(0, t))
    }

    private static func whole(_ value: Double) -> Int {
        guard value.isFinite else { return 0 }
        return Int(min(100, max(0, value)).rounded())
    }
}
