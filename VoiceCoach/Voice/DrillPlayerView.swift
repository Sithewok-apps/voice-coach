import SwiftUI

/// Plays one drill: shows what to do, records it (or runs the breathing timer), and scores it
/// with the same analysis as the Voice Score, against the drill's target.
@MainActor
struct DrillPlayerView: View {
    let drill: Drill
    let onDone: () -> Void

    enum Outcome: Equatable {
        case scored(Int, String?)
        case unscored(String)
        case problem(String)
    }

    @Environment(\.dismiss) private var dismiss
    @State private var analyzing = false
    @State private var outcome: Outcome?
    @State private var breathingDone = false

    private var canFinish: Bool {
        if breathingDone { return true }
        switch outcome {
        case .some(.scored), .some(.unscored): return true
        case .some(.problem), .none: return false
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Text(drill.instruction)
                    if let metric = drill.metric {
                        Text("Target: \(metric.title) score of \(drill.target) or more")
                            .capsLabel(size: 11, tracking: 1.5)
                    }
                    if let script = drill.script {
                        Text(script)
                            .font(Theme.body(20, relativeTo: .title3))
                            .lineSpacing(5)
                            .themeCard()
                    }
                    if let beats = drill.beatsPerMinute { MetronomeDot(beatsPerMinute: beats) }

                    if drill.metric == nil {
                        BreathingGuide(seconds: drill.seconds) { breathingDone = true }
                    } else if analyzing {
                        ProgressView("Measuring…").tint(Theme.accent).frame(maxWidth: .infinity)
                    } else {
                        RecordPanel(maxSeconds: Double(drill.seconds), label: "Drill take", boxed: true, onRecording: { recording in handle(recording) })
                    }

                    if let outcome { outcomeView(outcome) }

                    Button {
                        onDone()
                        dismiss()
                    } label: {
                        Text("Mark as done")
                    }
                    .buttonStyle(.voicePrimary)
                    .disabled(!canFinish)
                }
                .padding(20)
                .font(Theme.body(17))
                .foregroundStyle(Theme.ink)
            }
            .stageBackground()
            .navigationTitle(drill.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } }
            }
        }
    }

    @ViewBuilder
    private func outcomeView(_ outcome: Outcome) -> some View {
        switch outcome {
        case .scored(let score, let tip):
            let verdict: String = score >= drill.target ? "You hit the target." : "Under the target of \(drill.target) this time. You can try again or move on."
            VStack(alignment: .leading, spacing: 8) {
                if let metric = drill.metric { SubScoreRow(metric: metric, score: score) }
                Text(verdict)
                    .font(Theme.body(15, relativeTo: .subheadline, semibold: true))
                if let tip { Text(tip).font(Theme.body(15, relativeTo: .subheadline)) }
            }
        case .unscored(let reason):
            Text("This drill couldn't be scored, but the practice still counts. \(reason)")
                .font(Theme.body(15, relativeTo: .subheadline))
                .foregroundStyle(Theme.muted)
        case .problem(let message):
            Text(message).font(Theme.body(15, relativeTo: .subheadline)).foregroundStyle(Theme.warning)
        }
    }

    private func handle(_ recording: Recording) {
        analyzing = true
        outcome = nil
        Task {
            if recording.endedEarly {
                analyzing = false
                outcome = .problem("The recording was interrupted. Tap the button to try again.")
                return
            }
            let result = await Analyzer.analyzeInBackground(recording)
            analyzing = false
            switch result {
            case .failure(let failure):
                outcome = .problem(failure.message)
            case .success(let analysis):
                guard let metric = drill.metric else { return }
                if let score = analysis.scores[metric] {
                    let tip = score < drill.target ? Tips.tip(for: metric, measures: analysis.measures) : nil
                    outcome = .scored(score, tip)
                } else {
                    outcome = .unscored(analysis.skipNote ?? "")
                }
            }
        }
    }
}
