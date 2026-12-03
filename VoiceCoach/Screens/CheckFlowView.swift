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
                        .tint(Theme.pink)
                        .foregroundStyle(Theme.soft)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                case .result(let analysis):
                    ResultView(analysis: analysis, number: history.entries.count) { stage = .record }
                }
            }
            .glowBackground()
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
            VStack(alignment: .leading, spacing: 18) {
                modeSwitch

                Text(mode == .read ? "Read this aloud in your normal voice:" : "Talk about this for 20 to 30 seconds:")
                    .capsLabel(tracking: 1.5)
                Text(script)
                    .font(.title3)
                    .lineSpacing(5)
                    .foregroundStyle(Theme.ink)
                    .themeCard()

                RecordPanel(maxSeconds: Recorder.hardLimit) { recording in handle(recording) }

                Label("Your recording is measured on this iPhone. It isn't saved and never leaves the phone.", systemImage: "lock.shield")
                    .font(.footnote)
                    .foregroundStyle(Theme.muted)
            }
            .padding(20)
        }
    }

    /// Two pills in place of the system segmented control: read a passage, or talk freely.
    private var modeSwitch: some View {
        HStack(spacing: 8) {
            ForEach(Mode.allCases) { option in
                let chosen = option == mode
                Button {
                    mode = option
                } label: {
                    Text(option.rawValue)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(chosen ? Theme.background : Theme.soft)
                        .padding(.vertical, 10)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background(chosen ? Theme.lilac : Theme.card.opacity(0.6), in: Capsule())
                        .overlay(Capsule().stroke(Theme.line, lineWidth: chosen ? 0 : 1))
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(chosen ? .isSelected : [])
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("What to say")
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
