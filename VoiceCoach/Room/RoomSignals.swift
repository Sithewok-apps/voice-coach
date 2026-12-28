import Foundation

/// Every number The Room is steered by, in one place.
/// ALL OF THESE ARE UNTUNED GUESSES: nothing here has been tried against real takes yet.
enum RoomTuning {
    // Loudness, on the recorder's 0...1 level scale (0 is -55 dB, 1 is -10 dB).
    /// At or above this the user counts as speaking.
    static let speakingLevel = 0.30
    /// A recent speaking level under this counts as quiet.
    static let quietLevel = 0.48
    /// Seconds of recent level that "quiet" looks at.
    static let quietWindow = 4.0
    /// Seconds of recent level that "flat" and "swings" look at.
    static let spreadWindow = 6.0
    /// Speaking samples needed in a window before loudness is judged (the recorder gives about 20 a second).
    static let minimumQuietSamples = 15
    static let minimumSpreadSamples = 50
    /// Spread (standard deviation) of the speaking level under which the voice counts as flat.
    static let flatSpread = 0.06
    /// Spread over which the loudness counts as swinging wildly.
    static let swingSpread = 0.20

    // Pauses and pace.
    /// A silence this long counts as a long pause.
    static let longPause = 2.0
    /// Seconds of recent words that the pace is worked out over.
    static let paceWindow = 6.0
    /// The shortest stretch a pace is worked out over, early in a take.
    static let minimumPaceSpan = 4.0
    static let slowWordsPerMinute = 95.0
    static let fastWordsPerMinute = 190.0

    // Fillers.
    static let fillerWindow = 8.0
    /// This many fillers inside the window counts as a problem.
    static let fillerLimit = 2

    // Timing.
    /// Nothing counts as a problem in the first seconds of a take.
    static let grace = 3.0
    /// Seconds without a problem before the take counts as going well.
    static let wellSeconds = 5.0
    /// Seconds without a problem before a villain gives in.
    static let beatenSeconds = 8.0
    /// Clean seconds after which a villain who has given in and has a "bored" clip plays it.
    static let boredSeconds = 16.0
    /// How often the signals are worked out again.
    static let updateEvery = 1.0
}

/// What The Room knows about the take so far, worked out about once a second from the live
/// level and, when the iPhone is turning speech into text, the words heard so far.
/// Pure: no clocks, no audio, no randomness. Times are seconds from the start of the take.
struct RoomSignals: Equatable, Sendable {
    /// The problems active now.
    private(set) var problems: Set<RoomProblem> = []
    /// When each active problem began.
    private(set) var since: [RoomProblem: Double] = [:]
    /// Seconds since the audience last had something to mind (not counting the grace at the start).
    private(set) var cleanSeconds: Double = 0
    /// The time of the latest update.
    private(set) var time: Double = 0
    /// The mean level of recent speech, 0...1. Nil before there is enough speech.
    private(set) var recentLevel: Double?
    /// Seconds since the user was last heard speaking.
    private(set) var silence: Double = 0
    /// Words per minute over the last few seconds. Nil when no words are heard live.
    private(set) var wordsPerMinute: Double?
    /// Fillers heard in the last few seconds.
    private(set) var recentFillers = 0
    /// True once any word has arrived live, so pace and fillers can play a part.
    private(set) var heardWords = false

    private struct LevelSample: Equatable, Sendable {
        let time: Double
        let level: Double
    }

    private struct WordMark: Equatable, Sendable {
        let time: Double
        let words: Int
        let fillers: Int
    }

    private var levels: [LevelSample] = []
    private var marks: [WordMark] = [WordMark(time: 0, words: 0, fillers: 0)]
    private var lastSpeech: Double = 0
    private var lastProblem: Double = 0

    /// A take that has just begun: nothing heard, nothing wrong.
    init() {}

    /// 0...1: how settled the take is. 1 after a few seconds with no problem.
    var goingWell: Double {
        min(1, max(0, cleanSeconds / RoomTuning.wellSeconds))
    }

    /// The problems the ordinary audience minds, active now.
    var audienceProblems: Set<RoomProblem> { problems.intersection(RoomProblem.audience) }

    /// How long a problem has been active. 0 when it is not.
    func duration(of problem: RoomProblem) -> Double {
        guard let began = since[problem] else { return 0 }
        return max(0, time - began)
    }

    /// The longest any of these problems has been active. 0 when none is.
    func longest(of wanted: Set<RoomProblem>) -> Double {
        var longest = 0.0
        for problem in wanted { longest = max(longest, duration(of: problem)) }
        return longest
    }

    /// One reading of the live level (0...1). Call for every reading the recorder gives.
    mutating func addLevel(_ level: Double, at time: Double) {
        levels.append(LevelSample(time: time, level: level))
        if level >= RoomTuning.speakingLevel { lastSpeech = time }
        let oldest = time - max(RoomTuning.quietWindow, RoomTuning.spreadWindow)
        if let first = levels.first, first.time < oldest - 1 {
            levels.removeAll { $0.time < oldest }
        }
    }

    /// Works the signals out again. `wordCount` and `fillerCount` are totals for the take so far,
    /// or nil when no words are available live.
    mutating func update(at now: Double, wordCount: Int?, fillerCount: Int?) {
        time = now
        silence = max(0, now - lastSpeech)

        if let wordCount {
            if wordCount > 0 { heardWords = true }
            marks.append(WordMark(time: now, words: wordCount, fillers: fillerCount ?? 0))
            let keepFrom = now - max(RoomTuning.paceWindow, RoomTuning.fillerWindow) - 2
            while marks.count > 2, marks[1].time < keepFrom { marks.removeFirst() }
        }

        var found: Set<RoomProblem> = []
        if now >= RoomTuning.grace {
            // Loudness.
            let quietFrom = now - RoomTuning.quietWindow
            let recent = levels.filter { $0.time >= quietFrom && $0.level >= RoomTuning.speakingLevel }.map { $0.level }
            if recent.count >= RoomTuning.minimumQuietSamples {
                let mean = recent.reduce(0, +) / Double(recent.count)
                recentLevel = mean
                if mean < RoomTuning.quietLevel { found.insert(.quiet) }
            }
            let spreadFrom = now - RoomTuning.spreadWindow
            let spoken = levels.filter { $0.time >= spreadFrom && $0.level >= RoomTuning.speakingLevel }.map { $0.level }
            if spoken.count >= RoomTuning.minimumSpreadSamples {
                let spread = RoomSignals.spread(spoken)
                if spread < RoomTuning.flatSpread { found.insert(.flat) }
                if spread > RoomTuning.swingSpread { found.insert(.swings) }
            }

            // Pauses.
            if silence >= RoomTuning.longPause { found.insert(.slow) }

            // Pace and fillers, only when words are being heard live.
            wordsPerMinute = nil
            recentFillers = 0
            if heardWords, let latest = marks.last {
                let paceBase = RoomSignals.mark(in: marks, atOrBefore: now - RoomTuning.paceWindow)
                let span = latest.time - paceBase.time
                if span >= RoomTuning.minimumPaceSpan {
                    let gained = max(0, latest.words - paceBase.words)
                    let pace = Double(gained) / span * 60
                    wordsPerMinute = pace
                    // No new words at all is left to the pause rule: the recogniser may simply be behind.
                    if gained > 0, pace < RoomTuning.slowWordsPerMinute { found.insert(.slow) }
                    if pace > RoomTuning.fastWordsPerMinute { found.insert(.fast) }
                }
                let fillerBase = RoomSignals.mark(in: marks, atOrBefore: now - RoomTuning.fillerWindow)
                recentFillers = max(0, latest.fillers - fillerBase.fillers)
                if recentFillers >= RoomTuning.fillerLimit { found.insert(.fillers) }
            }
        }

        var began: [RoomProblem: Double] = [:]
        for problem in found { began[problem] = since[problem] ?? now }
        since = began
        problems = found

        if !found.intersection(RoomProblem.audience).isEmpty { lastProblem = now }
        cleanSeconds = max(0, now - max(lastProblem, RoomTuning.grace))
    }

    /// The latest mark at or before `time`, or the earliest there is.
    private static func mark(in marks: [WordMark], atOrBefore time: Double) -> WordMark {
        var chosen = marks[0]
        for mark in marks where mark.time <= time { chosen = mark }
        return chosen
    }

    /// Standard deviation.
    private static func spread(_ values: [Double]) -> Double {
        guard values.count > 1 else { return 0 }
        let mean = values.reduce(0, +) / Double(values.count)
        var total = 0.0
        for value in values { total += (value - mean) * (value - mean) }
        return (total / Double(values.count)).squareRoot()
    }
}
