import Foundation

/// Pure analysis: a `Recording` in, an `Analysis` out. No randomness, no clock, no network,
/// so the same recording always produces the same score.
enum Analyzer {
    static let minimumSeconds = 8.0
    /// Filler sounds that are almost never real words: "um" and "uh" in their spellings, and "er"/"erm".
    /// "Like", "actually", "kind of" and "you know" were dropped: they are real words far more often than
    /// a string match can tell, and counting them marked good speakers down.
    static let fillerWords: Set<String> = ["um", "umm", "uhm", "uh", "uhh", "er", "erm"]
    static let fillerPhrases: [[String]] = []
    /// The first filler of a take is free, so one "um" in a short take doesn't cost a dozen points.
    static let freeFillers = 1
    /// A total needs roughly this many recognised words per second of speaking time, and at least
    /// `minimumScoredWords`. Humming, music and a far-off TV rarely give that many.
    static let scoredWordsPerSecond = 0.8
    static let minimumScoredWords = 6
    /// Between the first and last recognised word, at least this share of the sound classifier's
    /// stretches must sound like speech.
    static let speechShareNeeded = 0.5
    /// The parts a total is made from. If any is missing there is no total: the score is never
    /// re-weighted from whatever happened to be measured. Clarity is shown but not counted.
    static let requiredForTotal: [Metric] = [.pace, .fillers, .expression, .steadiness]
    /// Speech less than this many dB above the room gets a "noisy room, rough score" note.
    static let roomNoteBelowDB = 12.0
    /// The stretch from the first to the last speech sound must be at least this long.
    static let minimumSpeakingSeconds = 6.0
    /// Fewer recognised words than this can't give a fair Pace, Fillers or Clarity score.
    static let minimumWords = 8
    /// Words covering less than this share of the speaking time count as a cut-short transcript.
    static let transcriptCoverage = 0.7
    /// Pitch needs at least this many voiced 20 ms frames (1.5 seconds) to say anything. A take with
    /// neither this much voiced sound nor `minimumWords` words gets no score at all.
    static let minimumVoicedFrames = 75
    /// Pitch values further than this from the median are treated as octave slips and dropped.
    static let maxSemitonesFromMedian = 9.0

    /// `script` is the text being read aloud, when there is one: filler words printed in it are not
    /// counted against the reader.
    static func analyze(_ recording: Recording, script: String? = nil) -> Result<Analysis, AnalysisFailure> {
        guard recording.duration >= minimumSeconds else { return .failure(.tooShort) }
        guard let envelope = Envelope.measure(samples: recording.samples, sampleRate: recording.sampleRate) else {
            return .failure(.noSpeech)
        }
        guard envelope.speakingSpan >= minimumSpeakingSeconds else { return .failure(.tooShort) }

        var measures = Measures()
        var scores: [Metric: Int] = [:]
        var notes: [String] = []

        measures.speakingSeconds = envelope.speakingSpan
        measures.pauseCount = envelope.pauseCount
        measures.longPauseCount = envelope.longPauseCount
        measures.longestPause = envelope.longestPause
        measures.pauseShare = envelope.pauseShare
        measures.loudnessSD = envelope.loudnessSD
        scores[.steadiness] = Scoring.steadiness(pauseShare: envelope.pauseShare, longPauses: envelope.longPauseCount, loudnessSD: envelope.loudnessSD)

        let track = PitchTracker.track(samples: recording.samples, sampleRate: recording.sampleRate)
        let tokens = words(in: recording.words ?? [])
        // Silence, room noise or a one-second take: nothing here is worth a score.
        guard tokens.count >= minimumWords || track.voiced.count >= minimumVoicedFrames else {
            return .failure(.noSpeech)
        }
        if let pitch = pitchSpread(track.voiced) {
            measures.pitchSemitoneSD = pitch.spread
            measures.medianPitchHz = pitch.median
            scores[.expression] = Scoring.expression(semitoneSD: pitch.spread)
        } else {
            notes.append("Expression was skipped because we couldn't follow your pitch clearly. A quieter room usually helps.")
        }

        var minutes = max(envelope.speakingSpan, 1) / 60
        // Pace and fillers are measured over the stretch the recognised words cover. When that stops well
        // short of the speech (the recogniser gave up early), the user is told.
        if let first = recording.words?.first, let last = recording.words?.last {
            let covered = last.start + last.duration - first.start
            // Pace is timed from the first word to the last, so room noise before or after the talking
            // can't stretch the time and make a quick speaker look slow.
            if tokens.count >= minimumWords, covered >= 1 {
                minutes = min(covered, envelope.speakingSpan) / 60
                if covered < envelope.speakingSpan * transcriptCoverage {
                    notes.append("The transcript stopped before you did, so Pace and Fillers cover only the part we could follow.")
                }
            }
        }
        if tokens.count < minimumWords {
            let reason = recording.transcriptNote ?? "We couldn't make out enough words in this take."
            notes.append("Pace, Fillers and Clarity were skipped. \(reason)")
        } else {
            let scripted = script.map { countFillers(Analyzer.tokens(of: $0)) } ?? 0
            let fillerCount = max(0, countFillers(tokens) - scripted)
            let counted = max(0, fillerCount - freeFillers)
            measures.wordCount = tokens.count
            measures.wordsPerMinute = Double(tokens.count) / minutes
            measures.fillerCount = fillerCount
            measures.fillersPerMinute = Double(fillerCount) / minutes
            scores[.pace] = Scoring.pace(wordsPerMinute: Double(tokens.count) / minutes)
            scores[.fillers] = Scoring.fillers(perMinute: Double(counted) / minutes)
            if let confidence = averageConfidence(recording.words ?? []) {
                measures.confidence = confidence
                scores[.clarity] = Scoring.clarity(confidence: confidence)
            } else {
                notes.append("Clarity was skipped because this iPhone didn't report how sure it was of each word.")
            }
        }

        let levels = Envelope.frameLevels(samples: recording.samples, sampleRate: recording.sampleRate)
        if tokens.count >= minimumWords, let margin = speechAboveRoom(levels: levels, words: recording.words ?? []), margin < roomNoteBelowDB {
            notes.append("Your room was quite noisy compared with your voice, so treat this score as rough. A quieter spot gives a fairer one.")
        }
        // The shape of the take over time. It draws the print and picks the rarer types; it scores nothing.
        let shape = TakeShape.measure(levels: levels, track: track, medianHz: measures.medianPitchHz)
        if let shape {
            measures.loudLevelDB = shape.loudDB
            measures.phraseCount = shape.phraseCount
            measures.phraseSpread = shape.phraseSpread
            measures.loudnessRiseDB = shape.loudnessRiseDB
            measures.pitchRiseSemitones = shape.pitchRiseSemitones
            measures.earlySemitoneSD = shape.earlySemitoneSD
            measures.lateSemitoneSD = shape.lateSemitoneSD
        }
        return .success(Analysis(
            total: Scoring.total(scores),
            scores: scores,
            skipNote: notes.isEmpty ? nil : notes.joined(separator: " "),
            measures: measures,
            duration: recording.duration,
            voiceprint: VoiceprintData.make(track: track, levels: levels, measures: measures, scores: scores, shape: shape),
            spoken: TakeWords.make(words: recording.words, note: recording.transcriptNote)
        ))
    }

    /// The Voice Score for a full take: `analyze`, plus the checks a total needs. `sound` is the
    /// classifier's view of the take (nil when it couldn't run; the other checks still apply).
    /// Drills call `analyze` alone, because some of them (pitch glides) are hummed on purpose.
    static func score(_ recording: Recording, script: String? = nil, sound: [SoundWindow]?) -> Result<Analysis, AnalysisFailure> {
        let result = analyze(recording, script: script)
        guard case .success(let analysis) = result else { return result }
        let spoken = recording.words ?? []
        // Timed over the stretch the words cover (when shorter than the sound), so a TV or fan that
        // keeps going after the speaker stops can't raise the bar.
        var seconds = analysis.measures.speakingSeconds
        if let first = spoken.first, let last = spoken.last {
            let covered = last.start + last.duration - first.start
            if covered >= 1 { seconds = min(seconds, covered) }
        }
        let needed = max(minimumScoredWords, Int(seconds * scoredWordsPerSecond))
        guard words(in: spoken).count >= needed else { return .failure(.fewWords(recording.transcriptNote)) }
        if let sound, let first = spoken.first, let last = spoken.last,
           let share = SoundCheck.speechShare(sound, from: first.start, to: last.start + last.duration),
           share < speechShareNeeded {
            return .failure(.notSpeech)
        }
        guard requiredForTotal.allSatisfy({ analysis.scores[$0] != nil }) else { return .failure(.cantFollowVoice) }
        return .success(analysis)
    }

    /// How far, in dB, the voice stands above the room: the median level while words were being said
    /// against the median level well away from any word. Nil when there isn't half a second of each.
    static func speechAboveRoom(levels: [Double], words: [SpokenWord]) -> Double? {
        let frame = Envelope.frameSeconds
        guard !levels.isEmpty, !words.isEmpty else { return nil }
        var inWord = [Bool](repeating: false, count: levels.count)
        var nearWord = [Bool](repeating: false, count: levels.count)
        for word in words {
            let from = max(0, Int(word.start / frame)), to = min(levels.count - 1, Int((word.start + word.duration) / frame))
            if from <= to { for index in from...to { inWord[index] = true } }
            // Keep 0.25 s either side out of the room's share: word timings are approximate.
            let padFrom = max(0, from - 12), padTo = min(levels.count - 1, to + 12)
            if padFrom <= padTo { for index in padFrom...padTo { nearWord[index] = true } }
        }
        var speech: [Double] = [], room: [Double] = []
        for index in levels.indices {
            if inWord[index] { speech.append(levels[index]) } else if !nearWord[index], levels[index] > -119 { room.append(levels[index]) }
        }
        guard speech.count >= 25, room.count >= 25 else { return nil }
        func median(_ values: [Double]) -> Double { values.sorted()[values.count / 2] }
        return median(speech) - median(room)
    }

    /// Lower-case words with punctuation removed. A recogniser segment can hold more than one word.
    static func words(in spoken: [SpokenWord]) -> [String] {
        var out: [String] = []
        for word in spoken { out.append(contentsOf: tokens(of: word.text)) }
        return out
    }

    /// The lower-case words in one piece of recognised text, with punctuation removed.
    static func tokens(of text: String) -> [String] {
        let pieces = text.lowercased().split(whereSeparator: { !($0.isLetter || $0.isNumber || $0 == "'" || $0 == "’") })
        return pieces.map { String($0) }
    }

    /// Counts filler words and two-word filler phrases. A word is counted once.
    static func countFillers(_ tokens: [String]) -> Int {
        fillerRanges(tokens).count
    }

    /// Where the fillers are: one range of token positions per filler word or two-word phrase.
    /// The marked-up view uses the same ranges, so it highlights exactly what was counted.
    static func fillerRanges(_ tokens: [String]) -> [Range<Int>] {
        var found: [Range<Int>] = []
        var index = 0
        while index < tokens.count {
            if index + 1 < tokens.count, fillerPhrases.contains([tokens[index], tokens[index + 1]]) {
                found.append(index..<(index + 2))
                index += 2
            } else {
                if fillerWords.contains(tokens[index]) { found.append(index..<(index + 1)) }
                index += 1
            }
        }
        return found
    }

    /// Mean confidence over the words that have one. Nil when the recogniser reported none.
    static func averageConfidence(_ spoken: [SpokenWord]) -> Double? {
        var sum = 0.0
        var count = 0
        for word in spoken where word.confidence > 0 {
            sum += min(word.confidence, 1)
            count += 1
        }
        return count > 0 ? sum / Double(count) : nil
    }

    /// Standard deviation of pitch in semitones around the median, and the median itself in Hz.
    static func pitchSpread(_ voiced: [Double]) -> (spread: Double, median: Double)? {
        guard voiced.count >= minimumVoicedFrames else { return nil }
        let median = voiced.sorted()[voiced.count / 2]
        guard median > 0 else { return nil }
        var semitones: [Double] = []
        semitones.reserveCapacity(voiced.count)
        for hz in voiced where hz > 0 {
            let distance = 12 * log2(hz / median)
            if abs(distance) <= maxSemitonesFromMedian { semitones.append(distance) }
        }
        guard semitones.count >= minimumVoicedFrames else { return nil }
        let mean = semitones.reduce(0, +) / Double(semitones.count)
        let variance = semitones.reduce(0) { $0 + ($1 - mean) * ($1 - mean) } / Double(semitones.count)
        return (variance.squareRoot(), median)
    }
}
