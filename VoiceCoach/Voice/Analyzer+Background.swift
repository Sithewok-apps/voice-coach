import Foundation

extension Analyzer {
    /// Runs the analysis off the main thread so the screen stays responsive. Same input, same output.
    static func analyzeInBackground(_ recording: Recording, script: String? = nil) async -> Result<Analysis, AnalysisFailure> {
        await Task.detached(priority: .userInitiated) {
            Analyzer.analyze(recording, script: script)
        }.value
    }

    /// The Voice Score for a full take, off the main thread: Apple's sound classifier first, then `score`.
    static func scoreInBackground(_ recording: Recording, script: String? = nil) async -> Result<Analysis, AnalysisFailure> {
        await Task.detached(priority: .userInitiated) {
            let sound = SoundCheck.windows(samples: recording.samples, sampleRate: recording.sampleRate)
            return Analyzer.score(recording, script: script, sound: sound)
        }.value
    }
}
