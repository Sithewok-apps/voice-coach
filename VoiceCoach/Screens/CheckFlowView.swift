import SwiftUI

/// Recording a take: choose what to say (or take a piece from the Library), record, wait for the
/// analysis, see the print. The stakes, when any are on, add the Surprise Topic preparation
/// countdown, the One Take lock, curveball cards, the Mirror and The Room.
@MainActor
struct CheckFlowView: View {
    enum Mode: String, CaseIterable, Identifiable {
        case read = "Read aloud"
        case talk = "Free talk"
        var id: String { rawValue }
    }

    enum Stage: Equatable {
        /// Surprise Topic: the prompt and the countdown to prepare.
        case prepare
        case record
        case analyzing
        case result(Analysis)
        /// A One Take that could not be measured: nothing more to do here but close.
        case ended
    }

    /// A piece from the Library to take, or the drawn Surprise Topic. Nil on the Stage, where the
    /// app picks what to say.
    let piece: Piece?
    let stakes: Stakes

    @EnvironmentObject private var history: HistoryStore
    @EnvironmentObject private var streak: Streak
    @EnvironmentObject private var router: Router
    @Environment(\.dismiss) private var dismiss
    @State private var mode: Mode = .read
    @State private var stage: Stage
    @State private var problem: String?
    /// When the take on screen was recorded, for its label.
    @State private var takenAt = Date()
    /// One Take and curveball details of the take on screen.
    @State private var extras: TakeExtras?
    /// One Take: the take is under way, so there is no way out until it ends.
    @State private var takeLocked = false
    /// True while a take or its countdown is running on the record page.
    @State private var takeLive = false
    /// Surprise Topic: recording starts by itself when the record page appears.
    @State private var autoStarts = false
    /// How The Room stood at the end of the take on screen. Not saved with the take.
    @State private var roomReport: RoomReport?

    private var palette: Palette { Theme.nerve }

    init(piece: Piece? = nil, stakes: Stakes = Stakes()) {
        self.piece = piece
        self.stakes = stakes
        _stage = State(initialValue: (stakes.surprise && piece != nil) ? .prepare : .record)
    }

    private var isSurprise: Bool { stakes.surprise && piece != nil }

    /// Changes with each saved take, so people don't read the same passage every time. Never random.
    private var script: String {
        switch mode {
        case .read: return Passages.pick(Passages.reading, history.entries.count)
        case .talk: return Passages.pick(Passages.talkPrompts, history.entries.count)
        }
    }

    private var takeLabel: String { "Take \(LabelText.number(history.entries.count + 1))" }

    /// The cards for the next take. Seeded by the take's number, so the schedule is fixed for a take.
    private var curveballs: [CurveballMoment] {
        stakes.curveballs ? Curveballs.schedule(seed: history.entries.count + 1, maxSeconds: Recorder.hardLimit) : []
    }

    /// "Record another take" on the result. Not offered after a One Take (no retakes) or a
    /// Surprise Topic (step up again for a new one).
    private var again: (() -> Void)? {
        if stakes.oneTake || isSurprise { return nil }
        return {
            roomReport = nil
            stage = .record
        }
    }

    /// One Take has no way out between the start of the take and its result.
    private var canClose: Bool {
        guard stakes.oneTake else { return true }
        switch stage {
        case .prepare, .analyzing: return false
        case .record: return !takeLocked
        case .result, .ended: return true
        }
    }

    var body: some View {
        NavigationStack {
            Group {
                switch stage {
                case .prepare:
                    if let piece {
                        PrepCountdownPage(piece: piece, oneTake: stakes.oneTake) {
                            autoStarts = true
                            takeLocked = stakes.oneTake
                            stage = .record
                        }
                    }
                case .record:
                    if let piece {
                        PieceRecordPage(piece: piece, label: takeLabel, desk: desk, onLockChange: { takeLocked = $0 }, onRoomReport: { roomReport = $0 }) { recording in handle(recording) }
                    } else {
                        recordPage
                    }
                case .analyzing:
                    ProgressView {
                        Text("Drawing your print…").capsLabel(color: palette.soft)
                    }
                    .tint(palette.accent)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                case .ended:
                    Color.clear
                case .result(let analysis):
                    ResultView(
                        analysis: analysis,
                        voiceType: analysis.voiceType,
                        number: history.entries.count,
                        date: takenAt,
                        extras: extras,
                        room: roomReport,
                        onAgain: again,
                        onPractise: {
                            dismiss()
                            router.tab = .practice
                        }
                    )
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .stageBackground()
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if canClose {
                    ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } }
                }
            }
            .alert(stage == .ended ? "No print this time" : "Let's try that again", isPresented: .init(get: { problem != nil }, set: { if !$0 { problem = nil } })) {
                Button("OK", role: .cancel) {
                    if stage == .ended { dismiss() }
                }
            } message: {
                Text(problem ?? "")
            }
        }
    }

    /// How the record panel is set up for the stakes in play.
    private var desk: DeskSetup {
        DeskSetup(
            countdown: (stakes.oneTake && !autoStarts) ? Stakes.oneTakeCountdown : 0,
            autoStart: autoStarts,
            locked: stakes.oneTake,
            curveballs: curveballs,
            mirror: stakes.showsMirror,
            room: stakes.room
        )
    }

    /// The top panel and the stop control stay put; only the text to read scrolls between them.
    private var recordPage: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Put away while speaking, so the text to read gets the space.
            if !takeLive {
                PillSwitch(options: Mode.allCases, title: { $0.rawValue }, selection: $mode)
                    .accessibilityElement(children: .contain)
                    .accessibilityLabel("What to say")
                    .disabled(takeLocked)
                Text(mode == .read ? "Read this aloud in your normal voice" : "Talk about this for 20 to 30 seconds")
                    .capsLabel(size: 11, tracking: 1.5, color: palette.muted)
            }
            if let summary = stakes.summary {
                Text(summary).capsLabel(size: 11, tracking: 1.5, bold: true, color: palette.pink)
            }
            RecordPanel(
                maxSeconds: Recorder.hardLimit,
                label: takeLabel,
                script: script,
                countdown: desk.countdown,
                autoStart: desk.autoStart,
                locked: desk.locked,
                curveballs: desk.curveballs,
                mirror: desk.mirror,
                room: desk.room,
                pinned: true,
                middle: AnyView(
                    Text("Your take is measured on this iPhone. The recording is kept on this iPhone only, so you can play it back later, and never leaves it. You can delete recordings in Settings.")
                        .font(Theme.body(13, relativeTo: .footnote))
                        .foregroundStyle(palette.muted)
                ),
                onLockChange: { takeLocked = $0 },
                onRoomReport: { roomReport = $0 },
                onLiveChange: { live in withAnimation(.easeOut(duration: 0.2)) { takeLive = live } }
            ) { recording in handle(recording) }
        }
        .padding(.horizontal, 20)
        .padding(.top, 12)
        .padding(.bottom, 12)
    }

    private func handle(_ recording: Recording) {
        // Worked out before the take is saved, while the schedule still belongs to this take.
        let shown = Curveballs.shown(curveballs, duration: recording.duration)
        let oneTake = stakes.oneTake
        let script = piece?.kind == .read ? piece?.text : nil
        stage = .analyzing
        autoStarts = false
        Task {
            switch await Analyzer.analyzeInBackground(recording, script: script) {
            case .success(let analysis):
                var kept = TakeExtras(oneTake: oneTake, curveballs: shown)
                if !shown.isEmpty {
                    let words = analysis.spoken?.words ?? []
                    kept.composure = await Task.detached(priority: .userInitiated) {
                        let levels = Envelope.frameLevels(samples: recording.samples, sampleRate: recording.sampleRate)
                        return Composure.assess(cards: shown, words: words, levels: levels, duration: recording.duration)
                    }.value
                }
                let entry = history.add(analysis, piece: piece?.id, extras: kept)
                // The sound is kept on the phone for "Before and after"; older audio is cleared out.
                TakeAudio.keepInBackground(samples: recording.samples, sampleRate: recording.sampleRate, id: entry.id, dropping: history.audioLeavers)
                streak.markToday()
                takenAt = Date()
                extras = kept.isEmpty ? nil : kept
                takeLocked = false
                stage = .result(analysis)
            case .failure(let failure):
                takeLocked = false
                roomReport = nil
                if oneTake {
                    // No retake: there is nothing measurable to keep, so the flow can only close.
                    problem = failure.message + " A One Take has no second go, so there is no print to keep this time."
                    stage = .ended
                } else {
                    problem = failure.message
                    stage = .record
                }
            }
        }
    }
}

/// How a record panel is set up for the stakes in play. All off by default.
struct DeskSetup {
    var countdown = 0
    var autoStart = false
    var locked = false
    var curveballs: [CurveballMoment] = []
    var mirror = false
    var room: RoomMode = .off
}
