import Foundation

/// The numbers behind one voiceprint drawing. Built once by the analysis, so the same take always
/// draws the same print. It holds no audio and no words.
struct VoiceprintData: Sendable, Equatable {
    static let contourPoints = 180
    static let loudnessPoints = 120

    /// Pitch contour: values from -1 (low for this speaker) to 1 (high); 0 is the median pitch.
    var contour: [Double]
    /// Loudness envelope: values from 0 (silence) to 1 (the loud parts of this take).
    var loudness: [Double]
    /// How many lobes the print has. It comes from the speaking pace.
    var lobes = 6
    /// Sub-scores as 0...1. 0.5 stands in for a score that couldn't be measured.
    var expression = 0.5
    var steadiness = 0.5
    var fillers = 0.5
    var clarity = 0.5
}

extension VoiceprintData {
    /// Builds the print data for a finished take. Pure: no randomness and no clock.
    static func make(track: PitchTrack, levels: [Double], measures: Measures, scores: [Metric: Int]) -> VoiceprintData {
        let loudness = envelope(levels)
        var contour = pitchContour(track.f0, medianHz: measures.medianPitchHz)
        // No usable pitch: let the loudness shape the outline instead, so there is still a print.
        if contour.isEmpty { contour = resample(loudness, to: contourPoints).map { $0 * 2 - 1 } }
        return VoiceprintData(
            contour: contour,
            loudness: loudness,
            lobes: lobes(wordsPerMinute: measures.wordsPerMinute),
            expression: unit(scores[.expression]),
            steadiness: unit(scores[.steadiness]),
            fillers: unit(scores[.fillers]),
            clarity: unit(scores[.clarity])
        )
    }

    /// A print in progress, from the live microphone levels so far (0...1, oldest first).
    /// `progress` is how far through the take we are; the part of the circle after it stays empty.
    static func live(levels: [Double], progress: Double) -> VoiceprintData {
        func spread(_ count: Int) -> [Double] {
            var out = [Double](repeating: 0, count: count)
            guard !levels.isEmpty, progress > 0 else { return out }
            for index in 0..<count {
                let fraction = Double(index) / Double(count)
                guard fraction < progress else { break }
                let source = Int(fraction / progress * Double(levels.count - 1))
                out[index] = levels[min(max(source, 0), levels.count - 1)]
            }
            return out
        }
        return VoiceprintData(
            contour: spread(contourPoints).map { $0 * 2 - 1 },
            loudness: spread(loudnessPoints),
            expression: 0.7
        )
    }

    /// A fixed, made-up print for decoration (the welcome page). It is not anyone's voice.
    static let sample: VoiceprintData = {
        var contour: [Double] = []
        for index in 0..<contourPoints {
            let t = Double(index) / Double(contourPoints) * 2 * Double.pi
            contour.append(0.55 * sin(3 * t + 0.4) + 0.3 * sin(11 * t + 1.3) + 0.15 * sin(23 * t))
        }
        var loudness: [Double] = []
        for index in 0..<loudnessPoints {
            let t = Double(index) / Double(loudnessPoints) * 2 * Double.pi
            loudness.append(0.55 + 0.3 * sin(5 * t + 0.8) + 0.15 * sin(17 * t))
        }
        return VoiceprintData(contour: contour, loudness: loudness, lobes: 7, expression: 0.85, steadiness: 0.7, fillers: 0.8, clarity: 0.8)
    }()

    /// 4 lobes under 100 words a minute, one more for every 20 after that, 9 from 180. 6 when pace is unknown.
    static func lobes(wordsPerMinute: Double?) -> Int {
        guard let wordsPerMinute else { return 6 }
        return min(9, max(4, 4 + Int((wordsPerMinute - 80) / 20)))
    }

    /// The pitch series as semitones from the speaker's median, with unvoiced gaps filled in a straight
    /// line, scaled by the speaker's own spread to -1...1 and averaged down to `contourPoints` values.
    /// Empty when there is too little pitch to draw.
    static func pitchContour(_ f0: [Double], medianHz: Double?) -> [Double] {
        guard let medianHz, medianHz > 0 else { return [] }
        var known: [(index: Int, value: Double)] = []
        for (index, hz) in f0.enumerated() where hz > 0 {
            let distance = 12 * log2(hz / medianHz)
            // Further than this is an octave slip of the tracker, not the voice: treat it as a gap.
            if abs(distance) <= Analyzer.maxSemitonesFromMedian { known.append((index: index, value: distance)) }
        }
        guard known.count >= Analyzer.minimumVoicedFrames, let first = known.first, let last = known.last else { return [] }

        var filled: [Double] = []
        filled.reserveCapacity(last.index - first.index + 1)
        var next = 1
        for index in first.index...last.index {
            while next < known.count - 1, known[next].index < index { next += 1 }
            let before = known[next - 1]
            let after = known[next]
            let span = Double(after.index - before.index)
            let t = span > 0 ? min(max(Double(index - before.index) / span, 0), 1) : 0
            filled.append(before.value + (after.value - before.value) * t)
        }

        let variance = filled.reduce(0) { $0 + $1 * $1 } / Double(filled.count)
        let scale = max(2 * variance.squareRoot(), 0.5)
        return resample(filled.map { min(max($0 / scale, -1), 1) }, to: contourPoints)
    }

    /// Frame levels in dB mapped to 0...1 over the top 40 dB of this take, averaged down to `loudnessPoints`.
    static func envelope(_ levels: [Double]) -> [Double] {
        guard !levels.isEmpty else { return [Double](repeating: 0, count: loudnessPoints) }
        let loud = levels.sorted()[min(levels.count - 1, Int(Double(levels.count) * 0.95))]
        let quiet = loud - 40
        return resample(levels.map { min(max(($0 - quiet) / 40, 0), 1) }, to: loudnessPoints)
    }

    /// Averages `values` into `count` equal bins (or repeats values when there are fewer than `count`).
    static func resample(_ values: [Double], to count: Int) -> [Double] {
        guard !values.isEmpty, count > 0 else { return [] }
        var out = [Double](repeating: 0, count: count)
        let ratio = Double(values.count) / Double(count)
        for index in 0..<count {
            let start = min(values.count - 1, Int(Double(index) * ratio))
            let end = min(values.count, max(start + 1, Int(Double(index + 1) * ratio)))
            var sum = 0.0
            for position in start..<end { sum += values[position] }
            out[index] = sum / Double(end - start)
        }
        return out
    }

    private static func unit(_ score: Int?) -> Double {
        guard let score else { return 0.5 }
        return min(max(Double(score) / 100, 0), 1)
    }
}
