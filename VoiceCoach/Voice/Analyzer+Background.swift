import Foundation

extension Analyzer {
    /// Runs the analysis off the main thread so the screen stays responsive. Same input, same output.
    static func analyzeInBackground(_ recording: Recording, script: String? = nil) async -> Result<Analysis, AnalysisFailure> {
        await Task.detached(priority: .userInitiated) {
            Analyzer.analyze(recording, script: script)
        }.value
    }
}
