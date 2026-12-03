import SwiftUI

/// Recording a take: choose what to say (or press a piece from the Library), record, wait for the
/// pressing, see the print.
/// The recording pages are always the dark studio; the result follows the phone's appearance.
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

    /// A piece from the Library to press. Nil in the Studio, where the app picks what to say.
    var piece: Piece? = nil

    @EnvironmentObject private var history: HistoryStore
    @EnvironmentObject private var streak: Streak
    @EnvironmentObject private var router: Router
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    @State private var mode: Mode = .read
    @State private var stage: Stage = .record
    @State private var problem: String?
    /// When the take on screen was pressed, for its label.
    @State private var pressedAt = Date()
    /// The phone's own appearance, read when a result is about to show (this cover is dark until then).
    @State private var systemScheme: ColorScheme = .light

    private var palette: Palette { Theme.studio }

    /// Changes with each saved take, so people don't read the same passage every time. Never random.
    private var script: String {
        switch mode {
        case .read: return Passages.pick(Passages.reading, history.entries.count)
        case .talk: return Passages.pick(Passages.talkPrompts, history.entries.count)
        }
    }

    private var takeLabel: String { "Take \(LabelText.number(history.entries.count + 1))" }

    private var showingResult: Bool {
        if case .result = stage { return true }
        return false
    }

    var body: some View {
        NavigationStack {
            Group {
                switch stage {
                case .record:
                    Group {
                        if let piece {
                            PieceRecordPage(piece: piece, label: takeLabel) { recording in handle(recording) }
                        } else {
                            recordPage
                        }
                    }
                    .studioBackground(centerY: 0.3)
                    .environment(\.colorScheme, .dark)
                case .analyzing:
                    ProgressView {
                        Text("Pressing your print…").capsLabel(color: palette.soft)
                    }
                    .tint(palette.accent)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .studioBackground(centerY: 0.3)
                case .result(let analysis):
                    ResultView(
                        analysis: analysis,
                        voiceType: analysis.voiceType,
                        number: history.entries.count,
                        date: pressedAt,
                        onAgain: { stage = .record },
                        onPractise: {
                            dismiss()
                            router.tab = .practice
                        }
                    )
                }
            }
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
        .preferredColorScheme(showingResult ? systemScheme : .dark)
        .onAppear { systemScheme = Theme.systemScheme() }
        .onChange(of: scenePhase) { systemScheme = Theme.systemScheme() }
    }

    private var recordPage: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                SquareSwitch(options: Mode.allCases, title: { $0.rawValue }, selection: $mode)
                    .accessibilityElement(children: .contain)
                    .accessibilityLabel("What to say")
                Text(mode == .read ? "Read this aloud in your normal voice" : "Talk about this for 20 to 30 seconds")
                    .capsLabel(size: 11, tracking: 1.5, color: palette.muted)
                RecordPanel(
                    maxSeconds: Recorder.hardLimit,
                    label: takeLabel,
                    script: script,
                    stopHint: "Tap to press"
                ) { recording in handle(recording) }
                Text("Your take is measured on this iPhone. The recording is kept on this iPhone only, so you can play it back later, and never leaves it. You can delete recordings in Settings.")
                    .font(Theme.body(13, relativeTo: .footnote))
                    .foregroundStyle(palette.muted)
            }
            .padding(20)
        }
    }

    private func handle(_ recording: Recording) {
        stage = .analyzing
        Task {
            switch await Analyzer.analyzeInBackground(recording) {
            case .success(let analysis):
                let entry = history.add(analysis, piece: piece?.id)
                // The sound is kept on the phone for "Before and after"; older audio is cleared out.
                TakeAudio.keepInBackground(samples: recording.samples, sampleRate: recording.sampleRate, id: entry.id, dropping: history.audioLeavers)
                streak.markToday()
                pressedAt = Date()
                systemScheme = Theme.systemScheme()
                stage = .result(analysis)
            case .failure(let failure):
                problem = failure.message
                stage = .record
            }
        }
    }
}
