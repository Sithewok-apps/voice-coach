import AVFoundation
import Foundation
import SoundAnalysis

/// One stretch of the take as Apple's built-in sound classifier heard it (on the phone, nothing sent).
struct SoundWindow: Sendable, Equatable {
    let start: Double
    let end: Double
    /// How sure the classifier is that this stretch is speech, 0...1.
    let speech: Double
    var middle: Double { (start + end) / 2 }
}

/// Labels the take with Apple's built-in sound classifier, so music, humming, singing and machine
/// noise can be told apart from speech. Synchronous; call it off the main thread.
enum SoundCheck {
    /// A stretch counts as speech when the classifier is at least this sure.
    static let speechConfidence = 0.4

    /// Nil when the classifier can't run; the caller then scores on the other checks alone.
    static func windows(samples: [Float], sampleRate: Double) -> [SoundWindow]? {
        guard sampleRate > 0, !samples.isEmpty,
              let format = AVAudioFormat(commonFormat: .pcmFormatFloat32, sampleRate: sampleRate, channels: 1, interleaved: false),
              let request = try? SNClassifySoundRequest(classifierIdentifier: .version1) else { return nil }
        let analyzer = SNAudioStreamAnalyzer(format: format)
        let collector = Collector()
        guard (try? analyzer.add(request, withObserver: collector)) != nil else { return nil }
        let chunk = 8192
        var index = 0
        while index < samples.count {
            let count = min(chunk, samples.count - index)
            guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(count)),
                  let channel = buffer.floatChannelData?[0] else { return nil }
            buffer.frameLength = AVAudioFrameCount(count)
            samples.withUnsafeBufferPointer { channel.update(from: $0.baseAddress! + index, count: count) }
            analyzer.analyze(buffer, atAudioFramePosition: AVAudioFramePosition(index))
            index += count
        }
        analyzer.completeAnalysis()
        let found = collector.found
        return found.isEmpty || collector.failed ? nil : found
    }

    /// Share of the stretches between `from` and `to` (seconds) that sound like speech.
    /// Nil when no stretch is centred in that span.
    static func speechShare(_ windows: [SoundWindow], from: Double, to: Double) -> Double? {
        let inside = windows.filter { $0.middle >= from && $0.middle <= to }
        guard !inside.isEmpty else { return nil }
        return Double(inside.filter { $0.speech >= speechConfidence }.count) / Double(inside.count)
    }

    private final class Collector: NSObject, SNResultsObserving {
        private let lock = NSLock()
        private var windows: [SoundWindow] = []
        private var error = false

        var found: [SoundWindow] { lock.lock(); defer { lock.unlock() }; return windows }
        var failed: Bool { lock.lock(); defer { lock.unlock() }; return error }

        func request(_ request: SNRequest, didProduce result: SNResult) {
            guard let result = result as? SNClassificationResult else { return }
            let start = result.timeRange.start.seconds
            let window = SoundWindow(start: start, end: start + result.timeRange.duration.seconds,
                                     speech: result.classification(forIdentifier: "speech")?.confidence ?? 0)
            lock.lock(); windows.append(window); lock.unlock()
        }

        func request(_ request: SNRequest, didFailWithError error: Error) {
            lock.lock(); self.error = true; lock.unlock()
        }
    }
}
