import Foundation

/// The rules that pick a voice type. Very rare types are checked first, then rare, then common; the
/// first rule that fits wins. A measurement that was skipped (nil) never satisfies a rule, so a take
/// with no transcript can only be a Kraken, Phoenix, Metronome, Rollercoaster, Sphinx, Storyteller,
/// Velvet, Anchor or Diplomat.
///
/// Every rare rule compares the speaker with themselves (pitch in semitones from their own median,
/// loudness against the start of their own take), so none of them needs a naturally deep or high voice.
/// All thresholds are first guesses. They have not been tuned on real recordings.
extension VoiceType {
    // MARK: Very rare: several extremes at once

    /// Siren: very melodic, steady, and not one filler word.
    static let sirenSemitones = 3.5
    static let sirenSteadinessScore = 85
    /// Oracle: slow, at least a quarter of the take in pauses, no filler words, very clear.
    static let oracleWordsPerMinute = 110.0
    static let oraclePauseShare = 0.25
    static let oracleClarityScore = 90
    /// Kraken: the last third is this much louder than the first, and the pitch has climbed this far.
    static let krakenRiseDB = 10.0
    static let krakenPitchRiseSemitones = 3.0
    /// Phoenix: a level, softer first third, then a clearly louder last third with wide pitch movement.
    static let phoenixRiseDB = 6.0
    static let phoenixEarlySemitones = 1.5
    static let phoenixLateSemitones = 3.0

    // MARK: Rare: one measurement at an extreme

    /// Auctioneer: this fast, with a Clarity score still this high.
    static let auctioneerWordsPerMinute = 200.0
    static let auctioneerClarityScore = 80
    /// Metronome: phrase lengths within this spread (standard deviation ÷ mean) over at least this
    /// many phrases, with loudness moving this little from second to second.
    static let metronomePhraseSpread = 0.20
    static let metronomeMinimumPhrases = 5
    static let metronomeLoudnessSD = 2.0
    /// Rollercoaster: pitch spread well past the top of the Expression scale (which is 3.0).
    static let rollercoasterSemitones = 4.5
    /// Sphinx: at least this many pauses of two seconds or more, and this share of the take in pauses.
    static let sphinxLongPauses = 2
    static let sphinxPauseShare = 0.30

    // MARK: Common

    /// Pitch spread (standard deviation in semitones) from which a voice counts as lively.
    static let livelySemitones = 2.5
    /// Pitch spread under which a voice counts as even.
    static let evenSemitones = 1.5
    static let fastWordsPerMinute = 165.0
    static let slowWordsPerMinute = 120.0
    static let gentleWordsPerMinute = 140.0
    /// Share of speaking time spent in pauses from which a slow speaker counts as deliberate.
    static let roomyPauseShare = 0.15
    static let steadyScore = 75
    static let fewFillersPerMinute = 2.0

    static func assign(measures: Measures, scores: [Metric: Int]) -> VoiceType {
        if let type = veryRare(measures, scores) { return type }
        if let type = rare(measures, scores) { return type }
        return common(measures, scores)
    }

    /// 1. Siren, 2. Oracle, 3. Kraken, 4. Phoenix.
    private static func veryRare(_ measures: Measures, _ scores: [Metric: Int]) -> VoiceType? {
        let noFillers = measures.fillerCount == 0
        if let spread = measures.pitchSemitoneSD, spread >= sirenSemitones,
           let steadiness = scores[.steadiness], steadiness >= sirenSteadinessScore, noFillers {
            return .siren
        }
        if let pace = measures.wordsPerMinute, pace <= oracleWordsPerMinute,
           measures.pauseShare >= oraclePauseShare, noFillers,
           let clarity = scores[.clarity], clarity >= oracleClarityScore {
            return .oracle
        }
        if let rise = measures.loudnessRiseDB, rise >= krakenRiseDB,
           let climb = measures.pitchRiseSemitones, climb >= krakenPitchRiseSemitones {
            return .kraken
        }
        if let rise = measures.loudnessRiseDB, rise >= phoenixRiseDB,
           let early = measures.earlySemitoneSD, early <= phoenixEarlySemitones,
           let late = measures.lateSemitoneSD, late >= phoenixLateSemitones {
            return .phoenix
        }
        return nil
    }

    /// 5. Auctioneer, 6. Metronome, 7. Rollercoaster, 8. Sphinx.
    private static func rare(_ measures: Measures, _ scores: [Metric: Int]) -> VoiceType? {
        if let pace = measures.wordsPerMinute, pace >= auctioneerWordsPerMinute,
           let clarity = scores[.clarity], clarity >= auctioneerClarityScore {
            return .auctioneer
        }
        if let spread = measures.phraseSpread, spread <= metronomePhraseSpread,
           let phrases = measures.phraseCount, phrases >= metronomeMinimumPhrases,
           let loudness = measures.loudnessSD, loudness <= metronomeLoudnessSD {
            return .metronome
        }
        if let spread = measures.pitchSemitoneSD, spread >= rollercoasterSemitones { return .rollercoaster }
        if measures.longPauseCount >= sphinxLongPauses, measures.pauseShare >= sphinxPauseShare { return .sphinx }
        return nil
    }

    /// 9. Firecracker: lively pitch (≥ 2.5 st) and fast (≥ 165 wpm).
    /// 10. Storyteller: lively pitch.
    /// 11. Spark: fast.
    /// 12. Sage: slow (< 120 wpm) with at least 15% of the time in pauses.
    /// 13. Velvet: even pitch (< 1.5 st) and not quick (< 140 wpm, or pace unknown).
    /// 14. Anchor: Steadiness score of 75 or more.
    /// 15. Navigator: 2 fillers a minute or fewer.
    /// 16. Diplomat: everything else.
    private static func common(_ measures: Measures, _ scores: [Metric: Int]) -> VoiceType {
        let spread = measures.pitchSemitoneSD
        let pace = measures.wordsPerMinute
        let lively = spread.map { $0 >= livelySemitones } ?? false
        let fast = pace.map { $0 >= fastWordsPerMinute } ?? false

        if lively && fast { return .firecracker }
        if lively { return .storyteller }
        if fast { return .spark }
        if let pace, pace < slowWordsPerMinute, measures.pauseShare >= roomyPauseShare { return .sage }
        if let spread, spread < evenSemitones, (pace ?? 0) < gentleWordsPerMinute { return .velvet }
        if let steadiness = scores[.steadiness], steadiness >= steadyScore { return .anchor }
        if let fillers = measures.fillersPerMinute, fillers <= fewFillersPerMinute { return .navigator }
        return .diplomat
    }
}
