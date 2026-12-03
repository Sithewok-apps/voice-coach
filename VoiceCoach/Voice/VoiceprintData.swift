import Foundation

/// The numbers one print is drawn from. Built once by the analysis and saved with the take, so the
/// same take always draws the same print. It holds no audio and no words.
/// How each value shows up in the drawing is in `Design/PrintGeometry.swift` and NOTES.md.
struct VoiceprintData: Sendable, Equatable, Codable {
    static let contourPoints = 180
    static let loudnessPoints = 120
    /// At most this many pauses are kept (the longest ones).
    static let maxGaps = 10

    /// A pause, placed where it happened: `start` and `end` are shares of the take (0...1).
    /// `depth` is how far in the break cuts: rings further out than this share of the print are broken.
    struct Gap: Sendable, Equatable, Codable {
        var start: Double
        var end: Double
        var depth: Double
    }

    /// Pitch contour from the first to the last speech sound: -1 (low for this speaker) to 1 (high),
    /// 0 at the speaker's median pitch.
    var contour: [Double]
    /// Loudness over the same stretch: 0 (silence) to 1 (the loud parts of this take).
    var loudness: [Double]
    /// Where the pauses fell.
    var gaps: [Gap] = []
    /// How many lobes the outline resolves into. From the speaking pace (or the phrase count).
    var lobes = 6
    /// Pitch movement, 0 (flat) to 1 (very wide): how far the outline pushes in and out.
    var movement = 0.5
    /// Loudness, 0 (soft) to 1 (strong): line weight and the number of rings.
    var weight = 0.5
    /// Loudness swings, 0 (level) to 1 (large): how unevenly the rings are spaced.
    var swing = 0.0
    /// Steadiness, 0 to 1: how smooth the lines are.
    var steadiness = 0.5
}

extension VoiceprintData {
    /// Builds the print data for a finished take. Pure: no randomness and no clock.
    static func make(track: PitchTrack, levels: [Double], measures: Measures, scores: [Metric: Int], shape: TakeShape?) -> VoiceprintData {
        let span = shape?.frames ?? (0...max(0, levels.count - 1))
        let inSpan = levels.isEmpty ? [] : Array(levels[max(0, span.lowerBound)...min(levels.count - 1, span.upperBound)])
        let loudness = envelope(inSpan)
        var contour = pitchContour(track, medianHz: measures.medianPitchHz, span: span)
        // No usable pitch: let the loudness shape the outline instead, so there is still a print.
        if contour.isEmpty { contour = resample(loudness, to: contourPoints).map { $0 * 2 - 1 } }

        let total = Double(max(span.count, 1))
        var gaps: [Gap] = []
        for pause in shape?.pauses ?? [] {
            let seconds = Double(pause.count) * Envelope.frameSeconds
            // A 0.3 s pause nicks the outer quarter of the print; 1.5 s or more cuts through three quarters.
            let depth = 0.75 - 0.5 * min(1, max(0, (seconds - Envelope.minPauseSeconds) / 1.2))
            gaps.append(Gap(
                start: rounded(Double(pause.lowerBound - span.lowerBound) / total),
                end: rounded(Double(pause.upperBound + 1 - span.lowerBound) / total),
                depth: rounded(depth)
            ))
        }
        // Keep the longest pauses (earliest first when two are the same length), then put them in order.
        gaps.sort { first, second in
            let a = first.end - first.start
            let b = second.end - second.start
            return a == b ? first.start < second.start : a > b
        }
        gaps = Array(gaps.prefix(maxGaps)).sorted { $0.start < $1.start }

        return VoiceprintData(
            contour: contour.map { rounded($0) },
            loudness: loudness.map { rounded($0) },
            gaps: gaps,
            lobes: lobes(wordsPerMinute: measures.wordsPerMinute, phraseCount: shape?.phraseCount ?? 0),
            movement: rounded(unit(measures.pitchSemitoneSD, from: 0.5, to: 4.5) ?? 0.3),
            weight: rounded(unit(shape?.loudDB, from: -50, to: -15) ?? 0.5),
            swing: rounded(unit(measures.loudnessSD, from: 2, to: 8) ?? 0),
            steadiness: rounded(Double(scores[.steadiness] ?? 50) / 100)
        )
    }

    /// A fixed, made-up print for decoration (the welcome page). It is not anyone's voice.
    static let sample: VoiceprintData = {
        var contour: [Double] = []
        for index in 0..<contourPoints {
            let t = Double(index) / Double(contourPoints) * 2 * Double.pi
            contour.append(0.52 * sin(3 * t + 0.9) + 0.32 * sin(7 * t + 1.9) + 0.18 * sin(13 * t + 0.6))
        }
        var loudness: [Double] = []
        for index in 0..<loudnessPoints {
            let t = Double(index) / Double(loudnessPoints) * 2 * Double.pi
            loudness.append(0.55 + 0.3 * sin(5 * t + 0.8) + 0.15 * sin(17 * t))
        }
        return VoiceprintData(contour: contour, loudness: loudness, lobes: 7, movement: 0.6, weight: 0.75, swing: 0, steadiness: 0.55)
    }()

    /// 2 lobes at 90 words a minute or slower, one more for every 15 after that, 10 from 210.
    /// With no word count, one lobe per phrase (3 to 8).
    static func lobes(wordsPerMinute: Double?, phraseCount: Int) -> Int {
        guard let wordsPerMinute else { return min(8, max(3, phraseCount)) }
        return min(10, max(2, 2 + Int((wordsPerMinute - 90) / 15)))
    }

    /// The pitch series across `span` (20 ms envelope frames) as semitones from the speaker's median:
    /// unvoiced gaps are filled in a straight line, the ends hold the nearest value, and the result is
    /// scaled by the take's own spread to -1...1 and averaged down to `contourPoints` values.
    /// Empty when there is too little pitch to draw.
    static func pitchContour(_ track: PitchTrack, medianHz: Double?, span: ClosedRange<Int>) -> [Double] {
        guard let medianHz, medianHz > 0 else { return [] }
        var known: [(frame: Int, value: Double)] = []
        for (index, hz) in track.f0.enumerated() where hz > 0 {
            let frame = TakeShape.frame(ofPitchIndex: index, hop: track.hopSeconds)
            guard span.contains(frame) else { continue }
            let distance = 12 * log2(hz / medianHz)
            // Further than this is an octave slip of the tracker, not the voice: treat it as a gap.
            if abs(distance) <= Analyzer.maxSemitonesFromMedian { known.append((frame: frame, value: distance)) }
        }
        guard known.count >= Analyzer.minimumVoicedFrames else { return [] }

        var filled: [Double] = []
        filled.reserveCapacity(span.count)
        var next = 0
        for frame in span {
            while next < known.count, known[next].frame < frame { next += 1 }
            if next == 0 {
                filled.append(known[0].value)
            } else if next >= known.count {
                filled.append(known[known.count - 1].value)
            } else {
                let before = known[next - 1]
                let after = known[next]
                let width = Double(after.frame - before.frame)
                let t = width > 0 ? Double(frame - before.frame) / width : 0
                filled.append(before.value + (after.value - before.value) * t)
            }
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

    /// Where `value` sits between `low` (0) and `high` (1), clamped. Nil stays nil.
    private static func unit(_ value: Double?, from low: Double, to high: Double) -> Double? {
        guard let value, value.isFinite, high != low else { return nil }
        return min(1, max(0, (value - low) / (high - low)))
    }

    /// Three decimal places: plenty for drawing, and it keeps the saved history small.
    private static func rounded(_ value: Double) -> Double {
        (value * 1000).rounded() / 1000
    }
}
