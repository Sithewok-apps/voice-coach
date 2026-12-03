import Foundation

/// How a take changes from start to finish and where its pauses fall. It is used to draw the print
/// and to pick the rarer voice types. None of it feeds a score.
struct TakeShape: Sendable, Equatable {
    /// The first and last 20 ms frame that count as speech.
    var first = 0
    var last = 0
    /// Pauses of `Envelope.minPauseSeconds` or more, as frame ranges between `first` and `last`.
    var pauses: [ClosedRange<Int>] = []
    /// Level of the loud frames (95th percentile) in dBFS.
    var loudDB = -120.0
    /// Stretches of speech between pauses.
    var phraseCount = 0
    /// Standard deviation of the phrase lengths divided by their mean. Nil under three phrases.
    var phraseSpread: Double?
    /// Speech level in the last third minus the first third, in dB.
    var loudnessRiseDB: Double?
    /// Mean pitch in the last third minus the first third, in semitones.
    var pitchRiseSemitones: Double?
    /// Pitch spread within the first and the last third, in semitones.
    var earlySemitoneSD: Double?
    var lateSemitoneSD: Double?

    var frames: ClosedRange<Int> { first...max(first, last) }
}

extension TakeShape {
    /// A third of the take needs this much speech (1 s) before its loudness is compared.
    static let minimumSpeechFrames = 50
    /// A third of the take needs this many pitch values (0.5 s) before its pitch is compared.
    static let minimumPitchFrames = 25

    /// Pure: the same levels and pitch track always give the same shape. Speech frames are found
    /// exactly as `Envelope.measure` finds them.
    static func measure(levels: [Double], track: PitchTrack, medianHz: Double?) -> TakeShape? {
        let count = levels.count
        guard count > 0 else { return nil }
        let loud = levels.sorted()[min(count - 1, Int(Double(count) * 0.95))]
        let threshold = loud - Envelope.speechRangeDB
        let speech = levels.map { $0 > threshold }
        guard let first = speech.firstIndex(of: true), let last = speech.lastIndex(of: true), last > first else { return nil }

        var shape = TakeShape()
        shape.first = first
        shape.last = last
        shape.loudDB = loud

        // Pauses, and the phrases between them.
        var phrases: [Double] = []
        var phraseStart = first
        var silenceStart: Int?
        for index in first...last {
            if speech[index] {
                if let start = silenceStart {
                    if Double(index - start) * Envelope.frameSeconds >= Envelope.minPauseSeconds {
                        shape.pauses.append(start...(index - 1))
                        phrases.append(Double(start - phraseStart) * Envelope.frameSeconds)
                        phraseStart = index
                    }
                    silenceStart = nil
                }
            } else if silenceStart == nil {
                silenceStart = index
            }
        }
        phrases.append(Double(last - phraseStart + 1) * Envelope.frameSeconds)
        shape.phraseCount = phrases.count
        if phrases.count >= 3 {
            let average = mean(phrases)
            if average > 0 { shape.phraseSpread = spread(phrases) / average }
        }

        // The first third against the last third.
        let third = (last - first + 1) / 3
        guard third > 0 else { return shape }
        let early = first...(first + third - 1)
        let late = (last - third + 1)...last
        if let before = speechLevel(levels, speech, early), let after = speechLevel(levels, speech, late) {
            shape.loudnessRiseDB = after - before
        }
        if let medianHz, medianHz > 0 {
            let before = semitones(track, medianHz, early)
            let after = semitones(track, medianHz, late)
            if before.count >= minimumPitchFrames, after.count >= minimumPitchFrames {
                shape.earlySemitoneSD = spread(before)
                shape.lateSemitoneSD = spread(after)
                shape.pitchRiseSemitones = mean(after) - mean(before)
            }
        }
        return shape
    }

    /// The envelope frame a pitch value belongs to.
    static func frame(ofPitchIndex index: Int, hop: Double) -> Int {
        Int((Double(index) * hop / Envelope.frameSeconds).rounded())
    }

    /// Average level, in dB, of the speech frames in `range`. Nil with under a second of speech.
    private static func speechLevel(_ levels: [Double], _ speech: [Bool], _ range: ClosedRange<Int>) -> Double? {
        var power = 0.0
        var frames = 0
        for index in range where speech[index] {
            power += pow(10, levels[index] / 10)
            frames += 1
        }
        guard frames >= minimumSpeechFrames, power > 0 else { return nil }
        return 10 * log10(power / Double(frames))
    }

    /// Pitch values inside `range` as semitones from the take's median, octave slips dropped.
    private static func semitones(_ track: PitchTrack, _ medianHz: Double, _ range: ClosedRange<Int>) -> [Double] {
        var out: [Double] = []
        for (index, hz) in track.f0.enumerated() where hz > 0 {
            guard range.contains(frame(ofPitchIndex: index, hop: track.hopSeconds)) else { continue }
            let distance = 12 * log2(hz / medianHz)
            if abs(distance) <= Analyzer.maxSemitonesFromMedian { out.append(distance) }
        }
        return out
    }

    private static func mean(_ values: [Double]) -> Double {
        values.isEmpty ? 0 : values.reduce(0, +) / Double(values.count)
    }

    /// Standard deviation.
    private static func spread(_ values: [Double]) -> Double {
        guard !values.isEmpty else { return 0 }
        let average = mean(values)
        let variance = values.reduce(0) { $0 + ($1 - average) * ($1 - average) } / Double(values.count)
        return variance.squareRoot()
    }
}
