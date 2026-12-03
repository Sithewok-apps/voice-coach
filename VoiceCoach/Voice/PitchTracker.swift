import Foundation

/// A pitch (F0) series: one value per hop, in Hz. 0 means that hop was unvoiced or silent.
struct PitchTrack: Sendable, Equatable {
    let hopSeconds: Double
    let f0: [Double]

    var voiced: [Double] { f0.filter { $0 > 0 } }
}

/// Pure-Swift pitch tracking with the YIN method (cumulative mean normalised difference).
/// No randomness: the same samples always give the same series.
enum PitchTracker {
    /// Results outside this range are thrown away; adult speaking voices sit well inside it.
    static let minHz = 60.0
    static let maxHz = 400.0
    /// The signal is averaged down to about this rate first, which is plenty for pitch and much faster.
    static let targetRate = 16_000.0
    static let hopSeconds = 0.02
    static let windowSeconds = 0.025
    /// YIN "aperiodicity" threshold. A frame is voiced only if its best dip is below this.
    static let threshold: Float = 0.15
    /// Frames quieter than this share of the loud frames (95th percentile RMS) are treated as unvoiced.
    static let relativeGate: Float = 0.1
    static let absoluteGate: Float = 0.0005

    static func track(samples: [Float], sampleRate: Double) -> PitchTrack {
        let empty = PitchTrack(hopSeconds: hopSeconds, f0: [])
        guard sampleRate >= 8_000, !samples.isEmpty else { return empty }

        let factor = max(1, Int((sampleRate / targetRate).rounded()))
        let x = decimate(samples, by: factor)
        let rate = sampleRate / Double(factor)

        let maxLag = Int(rate / minHz)
        let minLag = max(2, Int(rate / maxHz))
        let window = Int(rate * windowSeconds)
        let hop = max(1, Int(rate * hopSeconds))
        let frameLength = window + maxLag + 1
        guard window > 0, maxLag > minLag + 2, x.count >= frameLength else { return empty }

        let frames = (x.count - frameLength) / hop + 1
        let rms = frameRMS(x, frames: frames, hop: hop, window: window)
        let loud = rms.sorted()[min(frames - 1, Int(Double(frames) * 0.95))]
        let gate = max(loud * relativeGate, absoluteGate)

        var f0 = [Double](repeating: 0, count: frames)
        var d = [Float](repeating: 1, count: maxLag + 2)

        x.withUnsafeBufferPointer { p in
            for frame in 0..<frames where rms[frame] >= gate {
                let base = frame * hop

                // Difference function, normalised by its running mean (YIN steps 2 and 3).
                var running: Float = 0
                for tau in 1...(maxLag + 1) {
                    var sum: Float = 0
                    for i in 0..<window {
                        let diff = p[base + i] - p[base + i + tau]
                        sum += diff * diff
                    }
                    running += sum
                    d[tau] = running > 0 ? sum * Float(tau) / running : 1
                }

                // First dip under the threshold, followed down to its local minimum (step 4).
                var found = 0
                var tau = minLag
                while tau <= maxLag {
                    if d[tau] < threshold {
                        while tau < maxLag, d[tau + 1] < d[tau] { tau += 1 }
                        found = tau
                        break
                    }
                    tau += 1
                }
                guard found > 0 else { continue }

                // Parabolic interpolation around the dip for a finer estimate (step 5).
                var lag = Double(found)
                let a = Double(d[found - 1]), b = Double(d[found]), c = Double(d[found + 1])
                let curve = a - 2 * b + c
                if curve > 0 {
                    let shift = 0.5 * (a - c) / curve
                    if shift > -1, shift < 1 { lag += shift }
                }

                let hz = rate / lag
                if hz >= minHz, hz <= maxHz { f0[frame] = hz }
            }
        }
        return PitchTrack(hopSeconds: hopSeconds, f0: f0)
    }

    /// Averages each group of `factor` samples into one (a simple low-pass and downsample).
    static func decimate(_ samples: [Float], by factor: Int) -> [Float] {
        guard factor > 1 else { return samples }
        let count = samples.count / factor
        var out = [Float](repeating: 0, count: count)
        samples.withUnsafeBufferPointer { p in
            for i in 0..<count {
                var sum: Float = 0
                let base = i * factor
                for j in 0..<factor { sum += p[base + j] }
                out[i] = sum / Float(factor)
            }
        }
        return out
    }

    private static func frameRMS(_ x: [Float], frames: Int, hop: Int, window: Int) -> [Float] {
        var out = [Float](repeating: 0, count: frames)
        x.withUnsafeBufferPointer { p in
            for frame in 0..<frames {
                var sum: Float = 0
                let base = frame * hop
                for i in 0..<window { sum += p[base + i] * p[base + i] }
                out[frame] = (sum / Float(window)).squareRoot()
            }
        }
        return out
    }
}
