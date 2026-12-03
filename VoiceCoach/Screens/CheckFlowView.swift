import SwiftUI

/// The Voice Score check: choose what to say, record, wait for the analysis, see the result.
@MainActor
struct CheckFlowView: View {
    enum Mode: String, CaseIterable, Identifiable {
        case read = "Read aloud"
        case talk = "Free talk"

        var id: String { rawValue }
    }

    enum Stage: Equatable {
        case record
        case analyzing
        case result(Analysis)
    }

    @EnvironmentObject private var history: HistoryStore
    @EnvironmentObject private var streak: Streak
    @Environment(\.dismiss) private var dismiss
    @State private var mode: Mode = .read
    @State private var stage: Stage = .record
    @State private var problem: String?

    /// Changes with each saved score, so people don't read the same passage every time. Never random.
    private var script: String {
        switch mode {
        case .read: return Passages.pick(Passages.reading, history.entries.count)
        case .talk: return Passages.pick(Passages.talkPrompts, history.entries.count)
        }
    }

    var body: some View {
        NavigationStack {
            Group {
                switch stage {
                case .record:
                    recordPage
                case .analyzing:
                    ProgressView("Measuring your voice…")
                case .result(let analysis):
                    ResultView(analysis: analysis) { stage = .record }
                }
            }
            .navigationTitle("Voice Score")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } }
            }
            .alert("Let's try that again", isPresented: .init(get: { problem != nil }, set: { if !$0 { problem = nil } })) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(problem ?? "")
            }
        }
    }

    private var recordPage: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Picker("What to say", selection: $mode) {
                    ForEach(Mode.allCases) { option in Text(option.rawValue).tag(option) }
                }
                .pickerStyle(.segmented)

                Text(mode == .read ? "Read this aloud in your normal voice:" : "Talk about this for 20 to 30 seconds:")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Text(script)
                    .font(.title3)
                    .padding()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(uiColor: .secondarySystemBackground), in: RoundedRectangle(cornerRadius: 14))

                RecordPanel(maxSeconds: Recorder.hardLimit) { recording in handle(recording) }

                Label("Your recording is measured on this iPhone. It isn't saved and never leaves the phone.", systemImage: "lock.shield")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .padding()
        }
    }

    private func handle(_ recording: Recording) {
        stage = .analyzing
        Task {
            switch await Analyzer.analyzeInBackground(recording) {
            case .success(let analysis):
                history.add(analysis)
                streak.markToday()
                stage = .result(analysis)
            case .failure(let failure):
                problem = failure.message
                stage = .record
            }
        }
    }
}
