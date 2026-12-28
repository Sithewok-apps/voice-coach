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
        /// A One Take that could not be measured: its own end screen, with a new take or Close.
        case ended
    }

    /// A piece from the Library to take, or the drawn Surprise Topic. Nil on the Stage, where the
    /// app picks what to say.
    let piece: Piece?
    /// How much of a speech's script shows while it is taken (learning it by heart).
    let fade: ScriptFade


    @EnvironmentObject private var history: HistoryStore
    @EnvironmentObject private var streak: Streak
    @EnvironmentObject private var trophies: TrophyStore
    @EnvironmentObject private var router: Router
    @Environment(\.dismiss) private var dismiss
    @State private var mode: Mode = .read
    @State private var stage: Stage
    @State private var problem: String?
    /// When the take on screen was recorded, for its label.
    @State private var takenAt = Date()
    /// One Take and curveball details of the take on screen.
    @State private var extras: TakeExtras?
    /// The id the latest take was saved under (its recording's name).
    @State private var savedID: UUID?
    @State private var warmingUp = false
    /// What the last take earned, for its result.
    @State private var awards: TakeAwards?
    /// One Take: the take is under way, so there is no way out until it ends.
    @State private var takeLocked = false
    /// A One Take that was lost on the record page (left the app, say): no second go, so
    /// nothing may set up a fresh panel until the flow is closed.
    @State private var takeSpent = false
    /// Camera access as last seen, so the panel is set up afresh once it is allowed.
    @State private var cameraAllowed = MirrorCamera.isAllowed
    /// True while a take or its countdown is running on the record page.
    @State private var takeLive = false
    /// Surprise Topic: recording starts by itself when the record page appears.
    @State private var autoStarts = false
    /// How The Room stood at the end of the take on screen. Not saved with the take.
    @State private var roomReport: RoomReport?
    /// Why a One Take could not be measured, for its end screen.
    @State private var endedReason = ""
    /// The audience and options for the next take, chosen at the top of the record page.
    @State private var stakes: Stakes

    private var palette: Palette { Theme.nerve }

    /// `audience` replaces the usual starting audience (the speech-day plan picks one).
    init(piece: Piece? = nil, surprise: Bool = false, fade: ScriptFade = .full, audience: Audience? = nil) {
        self.piece = piece
        self.fade = fade
        var starting = Stakes.starting(for: piece, surprise: surprise)
        if let audience, audience.isOffered(for: piece) { starting = starting.with(audience) }
        _stakes = State(initialValue: starting)
        _stage = State(initialValue: (surprise && piece != nil) ? .prepare : .record)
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

    /// How long the next take may last: fitted to a Library piece, the Stage's 30 seconds otherwise.
    private var takeSeconds: Double { piece?.takeSeconds ?? Recorder.stageLimit }

    /// The cards for the next take. Seeded by the take's number, so the schedule is fixed for a take.
    private var curveballs: [CurveballMoment] {
        stakes.showsCurveballs ? Curveballs.schedule(seed: history.entries.count + 1, maxSeconds: takeSeconds) : []
    }

    /// "Record again" on the result. Not offered after a One Take (no retakes) or a
    /// Surprise Topic (Surprise me again for a new one).
    private var again: (() -> Void)? {
        if stakes.oneTake || isSurprise { return nil }
        return {
            roomReport = nil
            takeLive = false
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
                        PrepCountdownPage(piece: piece, oneTake: stakes.oneTake, setup: surpriseSetup) {
                            autoStarts = true
                            takeLocked = stakes.oneTake
                            stage = .record
                        }
                    }
                case .record:
                    if let piece {
                        PieceRecordPage(
                            piece: piece,
                            fade: fade,
                            label: takeLabel,
                            desk: desk,
                            accessory: isSurprise ? nil : AnyView(pieceTopRow),
                            onLockChange: lockChanged,
                            onRoomReport: { roomReport = $0 },
                            onLiveChange: { live in withAnimation(.easeOut(duration: 0.2)) { takeLive = live } }
                        ) { recording in handle(recording) }
                        .id(deskID)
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
                    OneTakeEndedPage(reason: endedReason, onAgain: isSurprise ? nil : {
                        endedReason = ""
                        takeSpent = false
                        roomReport = nil
                        takeLive = false
                        stage = .record
                    }) { dismiss() }
                case .result(let analysis):
                    ResultView(
                        analysis: analysis,
                        voiceType: analysis.voiceType,
                        number: history.entries.count,
                        date: takenAt,
                        extras: extras,
                        room: roomReport,
                        script: piece?.kind == .read ? piece?.text : nil,
                        takeID: savedID,
                        onAgain: again,
                        awards: awards,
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
                if canClose && !ownsTopRow {
                    ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } }
                }
            }
            .toolbar(ownsTopRow ? .hidden : .automatic, for: .navigationBar)
            .alert("Let's try that again", isPresented: .init(get: { problem != nil }, set: { if !$0 { problem = nil } })) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(problem ?? "")
            }
        }
        .testID("screen.check", container: true)
    }

    /// How the record panel is set up for the stakes in play.
    private var desk: DeskSetup {
        DeskSetup(
            countdown: (stakes.oneTake && !autoStarts) ? Stakes.oneTakeCountdown : 0,
            autoStart: autoStarts,
            locked: stakes.oneTake,
            curveballs: curveballs,
            mirror: stakes.showsMirror,
            room: stakes.room,
            portrait: stakes.portrait(for: piece)
        )
    }

    /// Changes whenever the audience or an option does, so the record panel is set up afresh.
    /// Only possible before a take starts: the bar is put away while one runs.
    private var deskID: String {
        "\(stakes.audience.rawValue)-\(stakes.oneTake)-\(stakes.curveballs)-\(cameraAllowed)"
    }

    /// A One Take that goes from locked to unlocked without reaching a result was lost.
    private func lockChanged(_ locked: Bool) {
        if !locked && takeLocked && stakes.oneTake && stage == .record {
            // Lost before a recording reached the flow (interrupted, or the recorder failed):
            // the same end screen as a take that couldn't be measured.
            takeSpent = true
            endedReason = "The take was interrupted before it finished, so there is nothing to keep."
            roomReport = nil
            takeLive = false
            stage = .ended
        }
        takeLocked = locked
    }

    /// What a Surprise Topic will be taken with, since it starts by itself: "Hostile room · Curveballs".
    private var surpriseSetup: String? {
        var parts: [String] = []
        if stakes.audience != .none { parts.append(stakes.audience.title) }
        if stakes.showsCurveballs { parts.append("Curveballs") }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }

    /// Who is watching and the options. Taken out while a take runs, so the mirror, portrait or
    /// room and the text get its space.
    @ViewBuilder
    private var audienceBar: some View {
        if !takeLive {
            AudienceBar(piece: piece, stakes: $stakes, onCameraChange: { cameraAllowed = $0 })
                .disabled(takeLocked || takeSpent)
        }
    }

    /// The Stage's record page draws its own top row (Close, then the Read aloud / Free talk
    /// switch filling the rest of the width), since the navigation bar will not give the switch
    /// that much room.
    private var ownsTopRow: Bool { stage == .record && (piece == nil || !isSurprise) }

    /// A speech or prompt: Close beside the audience and options, so the text gets the room below.
    private var pieceTopRow: some View {
        HStack(alignment: .top, spacing: 10) {
            closeButton
                .opacity(canClose ? 1 : 0)
                .allowsHitTesting(canClose)
                .accessibilityHidden(!canClose)
            audienceBar
            if !takeLive && !takeLocked {
                Button { warmingUp = true } label: {
                    Label("Warm up", systemImage: "wind")
                        .font(Theme.body(14, semibold: true))
                }
                .buttonStyle(.bordered)
                .controlSize(.large)
                .accessibilityLabel("Warm up for a minute")
            }
        }
        // A sheet, not a full-screen cover, so the record panel (and its Room audience) stays put.
        .sheet(isPresented: $warmingUp) { WarmUpView() }
    }

    /// Close and what to say, side by side. The switch is put away while speaking; Close goes
    /// while a One Take is locked. Both keep their space, so nothing below jumps.
    private var topRow: some View {
        HStack(spacing: 10) {
            closeButton
                .opacity(canClose ? 1 : 0)
                .allowsHitTesting(canClose)
                .accessibilityHidden(!canClose)
            PillSwitch(options: Mode.allCases, title: { $0.rawValue }, selection: $mode)
                .frame(maxWidth: .infinity)
                .accessibilityElement(children: .contain)
                .accessibilityLabel("What to say")
                .disabled(takeLocked || takeSpent)
                .opacity(takeLive ? 0 : 1)
                .allowsHitTesting(!takeLive)
                .accessibilityHidden(takeLive)
        }
    }

    @ViewBuilder
    private var closeButton: some View {
        if #available(iOS 26.0, *) {
            Button("Close") { dismiss() }
                .buttonStyle(.glass)
                .controlSize(.large)
        } else {
            Button("Close") { dismiss() }
                .buttonStyle(.bordered)
                .controlSize(.large)
        }
    }

    /// The top panel and the stop control stay put; only the text to read scrolls between them.
    private var recordPage: some View {
        VStack(alignment: .leading, spacing: 12) {
            topRow
            audienceBar
            RecordPanel(
                maxSeconds: takeSeconds,
                label: takeLabel,
                script: script,
                scriptNote: mode == .talk ? "Just a suggestion: talk about anything you like. The app listens to how you speak, not what you say." : nil,
                countdown: desk.countdown,
                autoStart: desk.autoStart,
                locked: desk.locked,
                curveballs: desk.curveballs,
                mirror: desk.mirror,
                room: desk.room,
                pinned: true,
                middle: AnyView(
                    VStack(alignment: .leading, spacing: 4) {
                        if !takeLive && !takeLocked {
                            Button { warmingUp = true } label: {
                                Label("Warm up first · 1 minute", systemImage: "wind")
                                    .font(Theme.body(15, semibold: true))
                            }
                            .buttonStyle(.bordered)
                            .padding(.bottom, 6)
                        }
                        Text("Your take is measured on this iPhone. The recording is kept on this iPhone only, so you can play it back later, and never leaves it. You can delete recordings in Settings.")
                            .font(Theme.body(13, relativeTo: .footnote))
                            .foregroundStyle(palette.muted)
                        if !takeLive { OpenSettingsLink() }
                    }
                ),
                onLockChange: lockChanged,
                onRoomReport: { roomReport = $0 },
                onLiveChange: { live in withAnimation(.easeOut(duration: 0.2)) { takeLive = live } }
            ) { recording in handle(recording) }
            .id(deskID + mode.rawValue)
        }
        .padding(.horizontal, 20)
        .padding(.top, 12)
        // The home indicator's margin is space enough under the record control.
        .padding(.bottom, 2)
        // A sheet, not a full-screen cover, so the record panel (and its Room audience) stays put.
        .sheet(isPresented: $warmingUp) { WarmUpView() }
    }

    private func handle(_ recording: Recording) {
        // Worked out before the take is saved, while the schedule still belongs to this take.
        let shown = Curveballs.shown(curveballs, duration: recording.duration)
        let oneTake = stakes.oneTake
        let room = roomReport
        let script = piece?.kind == .read ? piece?.text : nil
        stage = .analyzing
        autoStarts = false
        Task {
            switch await Analyzer.scoreInBackground(recording, script: script) {
            case .success(let analysis):
                var kept = TakeExtras(oneTake: oneTake, curveballs: shown, room: room)
                kept.target = piece?.target
                if fade != .full { kept.fade = fade.rawValue }
                if let piece, piece.kind == .read { kept.script = ScriptCheck.of(piece.text) }
                if !shown.isEmpty {
                    let words = analysis.spoken?.words ?? []
                    kept.composure = await Task.detached(priority: .userInitiated) {
                        let levels = Envelope.frameLevels(samples: recording.samples, sampleRate: recording.sampleRate)
                        return Composure.assess(cards: shown, words: words, levels: levels, duration: recording.duration)
                    }.value
                }
                let earlier = history.entries
                let entry = history.add(analysis, piece: piece?.id, extras: kept)
                savedID = entry.id
                let finished = AchievementRules.finished(
                    duration: recording.duration,
                    maxSeconds: piece?.takeSeconds ?? Recorder.stageLimit,
                    wordsSpoken: analysis.measures.wordCount,
                    scriptWords: script.map { $0.split(whereSeparator: \.isWhitespace).count }
                )
                awards = trophies.record(entry: entry, earlier: earlier, finished: finished)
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
                    // No retake of this take: its end screen says why and offers a new take or Close.
                    endedReason = failure.message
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
    var portrait: Portrait?
}
