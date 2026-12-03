import Foundation

/// Pure analysis: a `Recording` in, an `Analysis` out. No randomness, no clock, no network,
/// so the same recording always produces the same score.
enum Analyzer {
    static let minimumSeconds = 8.0
    /// Filler words and phrases from the spec. "umm", "uhm" and "uhh" are spellings of "um" and "uh".
    static let fillerWords: Set<String> = ["um", "umm", "uhm", "uh", "uhh", "like", "basically", "actually", "literally"]
    static let fillerPhrases: [[String]] = [["you", "know"], ["kind", "of"], ["sort", "of"]]
    /// The stretch from the first to the last speech sound must be at least this long.
    static let minimumSpeakingSeconds = 6.0
    /// Fewer recognised words than this can't give a fair Pace, Fillers or Clarity score.
    static let minimumWords = 8
    /// Pitch needs at least this many voiced 20 ms frames (1.5 seconds) to say anything. A take with
    /// neither this much voiced sound nor `minimumWords` words gets no score at all.
    static let minimumVoicedFrames = 75
    /// Pitch values further than this from the median are treated as octave slips and dropped.
    static let maxSemitonesFromMedian = 9.0

    static func analyze(_ recording: Recording) -> Result<Analysis, AnalysisFailure> {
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

        let minutes = max(envelope.speakingSpan, 1) / 60
        if tokens.count < minimumWords {
            let reason = recording.transcriptNote ?? "We couldn't make out enough words in this take."
            notes.append("Pace, Fillers and Clarity were skipped. \(reason)")
        } else {
            let fillerCount = countFillers(tokens)
            measures.wordCount = tokens.count
            measures.wordsPerMinute = Double(tokens.count) / minutes
            measures.fillerCount = fillerCount
            measures.fillersPerMinute = Double(fillerCount) / minutes
            scores[.pace] = Scoring.pace(wordsPerMinute: Double(tokens.count) / minutes)
            scores[.fillers] = Scoring.fillers(perMinute: Double(fillerCount) / minutes)
            if let confidence = averageConfidence(recording.words ?? []) {
                measures.confidence = confidence
                scores[.clarity] = Scoring.clarity(confidence: confidence)
            } else {
                notes.append("Clarity was skipped because this iPhone didn't report how sure it was of each word.")
            }
        }

        let levels = Envelope.frameLevels(samples: recording.samples, sampleRate: recording.sampleRate)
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
