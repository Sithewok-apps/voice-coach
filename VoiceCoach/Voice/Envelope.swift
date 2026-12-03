import Foundation

/// Pause and loudness measurements taken from the loudness envelope of a recording.
struct EnvelopeStats: Sendable, Equatable {
    /// Seconds from the first speech to the last speech.
    let speakingSpan: Double
    let pauseCount: Int
    let longPauseCount: Int
    let longestPause: Double
    /// Share of the speaking span spent in pauses, 0...1.
    let pauseShare: Double
    /// How much the loudness moves from second to second, in dB. Nil when there is under 3 seconds of speech.
    let loudnessSD: Double?
}

/// Pure functions over raw samples. No randomness.
enum Envelope {
    static let frameSeconds = 0.02
    /// A frame counts as speech when it is within this many dB of the loud frames (95th percentile).
    static let speechRangeDB = 25.0
    /// Recordings whose loud frames are below this level (dBFS) are treated as silence.
    static let silenceFloorDB = -60.0
    /// Silence at least this long, between speech, is a pause. Shorter gaps are normal gaps inside words.
    static let minPauseSeconds = 0.3
    /// A pause this long sounds like losing the thread.
    static let longPauseSeconds = 2.0
    /// Loudness is compared across windows of this many frames (1 second).
    static let loudnessWindowFrames = 50
    static let minimumSpeechFrames = 50

    static func measure(samples: [Float], sampleRate: Double) -> EnvelopeStats? {
        let levels = frameLevels(samples: samples, sampleRate: sampleRate)
        let count = levels.count
        guard count >= minimumSpeechFrames else { return nil }

        let loud = levels.sorted()[min(count - 1, Int(Double(count) * 0.95))]
        guard loud > silenceFloorDB else { return nil }
        let threshold = loud - speechRangeDB
        let speech = levels.map { $0 > threshold }

        guard let first = speech.firstIndex(of: true), let last = speech.lastIndex(of: true) else { return nil }
        var speechFrames = 0
        for flag in speech where flag { speechFrames += 1 }
        guard speechFrames >= minimumSpeechFrames else { return nil }

        // Pauses: runs of silence between the first and last speech frame.
        var pauseCount = 0, longPauseCount = 0
        var pauseTime = 0.0, longest = 0.0
        var run = 0
        for index in first...last {
            if speech[index] {
                let seconds = Double(run) * frameSeconds
                if seconds >= minPauseSeconds {
                    pauseCount += 1
                    pauseTime += seconds
                    longest = max(longest, seconds)
                    if seconds >= longPauseSeconds { longPauseCount += 1 }
                }
                run = 0
            } else {
                run += 1
            }
        }
        let span = Double(last - first + 1) * frameSeconds

        return EnvelopeStats(
            speakingSpan: span,
            pauseCount: pauseCount,
            longPauseCount: longPauseCount,
            longestPause: longest,
            pauseShare: span > 0 ? pauseTime / span : 0,
            loudnessSD: loudnessSD(levels: levels, speech: speech, first: first, last: last)
        )
    }

    /// Level of each 20 ms frame in dBFS (-120 for digital silence).
    static func frameLevels(samples: [Float], sampleRate: Double) -> [Double] {
        let frame = Int(sampleRate * frameSeconds)
        guard frame > 0 else { return [] }
        let count = samples.count / frame
        var levels = [Double](repeating: -120, count: count)
        samples.withUnsafeBufferPointer { p in
            for index in 0..<count {
                var sum: Float = 0
                let base = index * frame
                for i in 0..<frame { sum += p[base + i] * p[base + i] }
                let power = Double(sum) / Double(frame)
                if power > 1e-12 { levels[index] = 10 * log10(power) }
            }
        }
        return levels
    }

    /// Standard deviation, in dB, of the average speech level in each 1-second window.
    private static func loudnessSD(levels: [Double], speech: [Bool], first: Int, last: Int) -> Double? {
        var windowLevels: [Double] = []
        var start = first
        while start <= last {
            let end = min(start + loudnessWindowFrames - 1, last)
            var power = 0.0
            var frames = 0
            for index in start...end where speech[index] {
                power += pow(10, levels[index] / 10)
                frames += 1
            }
            // Only windows that are at least 30% speech say anything about loudness.
            if frames * 10 >= loudnessWindowFrames * 3, power > 0 {
                windowLevels.append(10 * log10(power / Double(frames)))
            }
            start += loudnessWindowFrames
        }
        guard windowLevels.count >= 3 else { return nil }
        let mean = windowLevels.reduce(0, +) / Double(windowLevels.count)
        let variance = windowLevels.reduce(0) { $0 + ($1 - mean) * ($1 - mean) } / Double(windowLevels.count)
        return variance.squareRoot()
    }
}
