import SwiftUI
import UIKit

/// The recording desk: label lettering, the live ribbons (with the Mirror behind them when it is
/// on, or The Room's wall in their place), an optional text to read, a progress line and the
/// round record/stop control. `pinned` keeps the top panel and the control on screen while the
/// text scrolls between them.
/// Used by the take flow and by drills. The stakes (countdown, lock, curveballs, mirror) are all
/// off unless the caller turns them on.
@MainActor
struct RecordPanel: View {
    let maxSeconds: Double
    /// Label lettering at the top left, for example "Take Nº 0013".
    var label: String = "Take"
    /// What to read or talk about. Shown in one tone: the app has no live word timing to highlight with.
    var script: String? = nil
    /// A small note above the script, in a pinned panel.
    var scriptNote: String? = nil
    /// The hint under the control while recording.
    var stopHint: String = "Tap to finish"
    /// True gives the panel its own card, for screens that put it among other content.
    var boxed = false
    /// The height of the ribbons. Nil uses the usual height for the kind of panel.
    var ribbonHeight: CGFloat? = nil
    /// Seconds counted down on screen between the tap and the start of recording (One Take).
    var countdown = 0
    /// Starts by itself as soon as the panel appears (Surprise Topic).
    var autoStart = false
    /// One Take: once begun there is no second start from this panel.
    var locked = false
    /// Cards to show during the take, with their times.
    var curveballs: [CurveballMoment] = []
    /// Shows the front camera preview behind the ribbons while recording.
    var mirror = false
    /// The Room: a wall of twelve fictional faces in place of the ribbons, reacting to the take.
    /// Only in a pinned panel. While it is showing, the mirror is not.
    var room: RoomMode = .off
    /// Talking Portrait: this portrait in place of the ribbons, with the speaker's live eyes and
    /// mouth on it while recording. Only in a pinned panel; The Room wins over it, and it wins
    /// over the mirror.
    var portrait: Portrait? = nil
    /// True lays the panel out to fill the height it is given: the top panel pinned at the top,
    /// the control and its caption pinned at the bottom, and the text scrolling between them.
    var pinned = false
    /// More to scroll under the script in a pinned panel (or instead of it).
    var middle: AnyView? = nil
    /// The text being read aloud when it is not given as `script`. Only used so The Room does
    /// not count filler words that are printed in the text.
    var readText: String? = nil
    /// The user's own speech with a target: (target seconds, words in the text), for the live
    /// pace guide. Nil shows none.
    var pace: (target: Double, words: Int)? = nil
    /// Tells a One Take flow when the take is under way (true) and when it has fallen through
    /// without a recording (false), so the flow knows when leaving is allowed.
    var onLockChange: (Bool) -> Void = { _ in }
    /// Told how The Room stood when the take ended, and nil when a new take starts.
    var onRoomReport: (RoomReport?) -> Void = { _ in }
    /// Told when a take (or its countdown) starts and when the panel is idle again, so the screen
    /// around it can put away anything that is not needed while speaking.
    var onLiveChange: (Bool) -> Void = { _ in }
    let onRecording: (Recording) -> Void

    @StateObject private var recorder = Recorder()
    /// The live levels of this take so far (0...1), which the ribbons follow.
    @State private var levels: [Double] = []
    /// How many words the phone has recognised so far in this take; the script follows it.
    @State private var spokenCount = 0
    @State private var countdownLeft: Int?
    @State private var countdownTask: Task<Void, Never>?
    @State private var begun = false
    /// A One Take that ended without a recording (interrupted, or the app left the screen).
    @State private var lost = false
    @State private var camera = MirrorCamera()
    @StateObject private var portraitCamera = PortraitCamera()
    @StateObject private var audience = RoomModel()
    @Environment(\.scenePhase) private var scenePhase

    private var palette: Palette { Theme.nerve }
    private var isRecording: Bool { recorder.phase == .recording }
    private var isWorking: Bool { recorder.phase == .starting || recorder.phase == .finishing }
    private var spent: Bool { locked && begun && !isRecording }
    private var activeCard: CurveballMoment? {
        isRecording ? Curveballs.active(curveballs, at: recorder.elapsed) : nil
    }
    /// The Room was asked for, in a layout that has a place for it.
    private var roomOn: Bool { pinned && room != .off }
    /// The wall is really on screen (the clips are in this build and a room was cast).
    private var showsRoom: Bool { roomOn && audience.isOpen }
    /// The mirror will be used for this take. The Room takes its place.
    private var mirrorPlanned: Bool { mirror && !showsRoom && portraitPicture == nil && MirrorCamera.isAllowed }
    /// The portrait is shown (The Room is not on), with its picture.
    private var portraitPicture: (Portrait, UIImage)? {
        guard pinned, !roomOn, let portrait, let image = Portraits.image(for: portrait) else { return nil }
        return (portrait, image)
    }
    private var showsMirror: Bool {
        mirrorPlanned && (isRecording || recorder.phase == .starting)
    }

    /// The most of a pinned panel's height that the room's wall may take (under half the screen).
    static let roomShare: CGFloat = 0.48
    /// What a pinned panel with a room needs for everything but the wall: the one-line chat, the
    /// progress line, the control, the gaps and a few lines of text.
    static let roomChrome: CGFloat = 190
    /// The most of a pinned panel's height that the mirror may take.
    static let mirrorShare: CGFloat = 0.48

    /// The width of the round control: full size among other content, a little smaller in a
    /// pinned panel and smaller again beside a room, where the text needs the space.
    private var controlSize: CGFloat {
        guard pinned else { return 92 }
        return showsRoom ? 48 : 60
    }

    private var remaining: Int {
        max(0, Int((recorder.maxSeconds - recorder.elapsed).rounded(.up)))
    }

    /// How far through the take we are, 0...1. 0 when not recording.
    private var fraction: Double {
        isRecording ? min(1, max(0, recorder.elapsed / max(recorder.maxSeconds, 1))) : 0
    }

    var body: some View {
        Group {
            if pinned {
                pinnedLayout
            } else {
                stackedLayout
            }
        }
        .padding(boxed ? 18 : 0)
        .frame(maxWidth: .infinity)
        .background {
            if boxed {
                StageBackground(centerY: 0.3)
                    .clipShape(RoundedRectangle(cornerRadius: ThemeCard.radius, style: .continuous))
            }
        }
        .onAppear {
            recorder.onFinish = { recording in finished(recording) }
            if roomOn { audience.open(mode: room, script: script ?? readText) }
        }
        .task {
            if autoStart && !begun { begin() }
        }
        .onDisappear {
            onLiveChange(false)
            countdownTask?.cancel()
            recorder.cancel()
            camera.stop()
            portraitCamera.stop()
            audience.close()
            UIApplication.shared.isIdleTimerDisabled = false
        }
        .onChange(of: scenePhase) {
            guard scenePhase == .background else { return }
            // Recording can't continue in the background: the take ends here and is kept.
            if recorder.phase == .recording {
                recorder.stopEarly()
                return
            }
            guard recorder.phase != .finishing, recorder.isBusy || countdownLeft != nil else { return }
            countdownTask?.cancel()
            countdownLeft = nil
            recorder.cancel()
            UIApplication.shared.isIdleTimerDisabled = false
            fallThrough()
        }
        .onChange(of: recorder.elapsed) {
            guard recorder.phase == .recording else { return }
            levels.append(recorder.level)
            if let words = recorder.liveWords, words.count > spokenCount { spokenCount = words.count }
            if showsRoom {
                audience.feed(level: recorder.level, at: recorder.elapsed)
                if audience.isDue(at: recorder.elapsed) {
                    audience.update(at: recorder.elapsed, words: recorder.liveWords)
                }
            }
        }
        .onChange(of: recorder.phase) { phaseChanged() }
        .onChange(of: activeCard?.time) {
            guard let card = activeCard else { return }
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            UIAccessibility.post(notification: .announcement, argument: card.text)
        }
    }

    /// Everything in one column, for screens that scroll the panel with their other content.
    private var stackedLayout: some View {
        let height = ribbonHeight ?? (boxed ? 150 : 200)
        return VStack(spacing: 18) {
            header
            desk(height: showsMirror ? max(height, 230) : height)
            if script != nil { scriptText }
            TakeProgressLine(fraction: fraction)
            button
            status
            mirrorNote
        }
    }

    /// The top panel (ribbons, mirror or the room's wall) stays at the top, the control and its
    /// caption stay at the bottom, and only the text scrolls between them.
    private var pinnedLayout: some View {
        GeometryReader { geometry in
            // No label line here: the space goes to the text (the timer is in the caption below).
            VStack(spacing: 12) {
                // The chat sits close under the wall, so the text to read gets the room.
                VStack(spacing: 6) {
                    desk(height: pinnedDeskHeight(in: geometry.size))
                    if portraitPicture != nil, let card = activeCard {
                        // Under the portrait, at its full size; the text gives way for a moment.
                        CurveballCard(text: card.text).transition(.opacity)
                    }
                    if showsRoom {
                        // A curveball card takes the chat's place for a moment, so it never covers the faces.
                        if let card = activeCard {
                            CurveballCard(text: card.text).transition(.opacity)
                        } else {
                            RoomChatStrip(messages: audience.messages)
                        }
                    }
                }
                ScrollViewReader { proxy in
                    ScrollView {
                        VStack(alignment: .leading, spacing: 14) {
                            if let scriptNote, script != nil {
                                Text(scriptNote)
                                    .font(Theme.body(13, relativeTo: .footnote))
                                    .foregroundStyle(palette.muted)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            if script != nil { scriptText }
                            if let middle { middle }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.bottom, 8)
                    }
                    .onChange(of: currentChunk) {
                        // The text follows the speaker: the sentence being read moves to the top.
                        guard isRecording else { return }
                        let target = ScriptChunk.anchor(currentChunk)
                        withAnimation(.easeInOut(duration: 0.4)) { proxy.scrollTo(target, anchor: .top) }
                    }
                }
                .frame(maxHeight: .infinity)
                // The bottom is kept low, so the text gets the room: the progress line, then the
                // caption beside the control on one row.
                VStack(spacing: 6) {
                    TakeProgressLine(fraction: fraction)
                    HStack(spacing: 12) {
                        status
                        button
                    }
                }
                // A pinned panel sits under the AudienceBar, which says when the camera is off.
            }
            .frame(width: geometry.size.width, height: geometry.size.height)
        }
    }

    /// How tall the top panel of a pinned layout is, for the space the panel has.
    private func pinnedDeskHeight(in size: CGSize) -> CGFloat {
        if showsRoom {
            // Never so tall that the text to read is squeezed out.
            let spare = size.height - RecordPanel.roomChrome
            return max(0, min(RoomWall.height(forWidth: size.width), size.height * RecordPanel.roomShare, spare))
        }
        if portraitPicture != nil {
            // A square portrait, as large as still leaves room for several lines of text.
            return max(0, min(size.width, size.height * 0.5))
        }
        if mirrorPlanned {
            // Tall enough for a whole face, and the same height before the take, so the mirror
            // coming on doesn't move the text. (It grows a little when the take starts, as the
            // audience menus make way.)
            return max(0, min(size.width, size.height * RecordPanel.mirrorShare))
        }
        return max(0, min(ribbonHeight ?? 160, size.height * 0.3))
    }

    private var header: some View {
        HStack {
            Text(label).capsLabel(color: palette.muted)
            Spacer()
            Text(isRecording ? "● Live \(LabelText.clock(recorder.elapsed))" : "Ready")
                .capsLabel(bold: isRecording, color: isRecording ? palette.pink : palette.muted)
                .accessibilityHidden(true)
        }
    }

    /// The script, one sentence (or line of verse) at a time, so it can follow the speaker.
    private var scriptChunks: [ScriptChunk] { ScriptChunk.split(script ?? "") }

    /// The sentence the speaker has reached, judged by how many words have been recognised.
    private var currentChunk: Int {
        let chunks = scriptChunks
        return chunks.firstIndex(where: { $0.endWord > spokenCount }) ?? max(0, chunks.count - 1)
    }

    private var scriptText: some View {
        let chunks = scriptChunks
        let current = currentChunk
        return VStack(alignment: .leading, spacing: 10) {
            ForEach(chunks) { chunk in
                Text(chunk.text)
                    .font(Theme.display(22, relativeTo: .title3, heavy: false))
                    .lineSpacing(6)
                    .foregroundStyle(isRecording ? palette.text : palette.soft)
                    .opacity(isRecording && chunk.id < current ? 0.35 : 1)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .id(ScriptChunk.anchor(chunk.id))
            }
        }
    }

    private var status: some View {
        VStack(alignment: pinned ? .leading : .center, spacing: 4) {
            RecordStatusView(phase: recorder.phase, countdownLeft: countdownLeft, lost: lost, stopHint: stopHint, remaining: remaining, maxSeconds: maxSeconds, compact: pinned)
            if isRecording, let pace, let line = TargetTime.pace(elapsed: recorder.elapsed, spoken: spokenCount, target: pace.target, words: pace.words) {
                Text(line)
                    .capsLabel(size: 10.5, tracking: 1.2, bold: true, color: line.hasPrefix("On pace") ? Theme.good : palette.pink)
                    .accessibilityLabel(line)
            }
        }
        .frame(maxWidth: .infinity, alignment: pinned ? .leading : .center)
    }

    @ViewBuilder
    private var mirrorNote: some View {
        if mirror && !roomOn && MirrorCamera.isRefused {
            Text("Mirror is on, but camera access is off for this app in iPhone Settings. The take carries on without it.")
                .font(Theme.body(13, relativeTo: .footnote))
                .multilineTextAlignment(.center)
                .foregroundStyle(palette.muted)
        }
    }

    /// The top panel: the room's wall, or the ribbons with the mirror behind them; the countdown
    /// number and any curveball card on top.
    private func desk(height: CGFloat) -> some View {
        ZStack {
            if showsRoom {
                RoomWall(tiles: audience.tiles, stirred: audience.stirred)
            } else {
                if let (portrait, image) = portraitPicture {
                    // Its curveball cards go under it (see pinnedLayout), never over the face.
                    TalkingPortrait(portrait: portrait, image: image, camera: portraitCamera)
                } else if showsMirror {
                    // The face stays clear: the ribbons keep to a strip along the bottom of the mirror.
                    MirrorBackdrop(camera: camera)
                    RibbonsView(values: isRecording ? levels : [], progress: isRecording ? fraction : 1, showsCursor: false)
                        .frame(height: height * 0.22)
                        .frame(maxHeight: .infinity, alignment: .bottom)
                        .opacity(isRecording ? 0.9 : 0.35)
                } else {
                    RibbonsView(values: isRecording ? levels : [], progress: isRecording ? fraction : 1, showsCursor: isRecording)
                        .opacity(isRecording ? 1 : 0.35)
                }
            }
            if let countdownLeft {
                Text("\(countdownLeft)")
                    .font(Theme.display(84, fixed: true))
                    .foregroundStyle(Theme.gradient)
                    .shadow(color: Color.black.opacity(showsRoom ? 0.8 : 0), radius: 8)
                    .accessibilityLabel("Starting in \(countdownLeft)")
            }
            if let card = activeCard, !showsRoom, portraitPicture == nil {
                CurveballCard(text: card.text)
                    .frame(maxHeight: .infinity, alignment: .top)
                    .transition(.opacity)
            }
        }
        .frame(height: height)
        .animation(.easeOut(duration: 0.2), value: activeCard?.time)
    }

    /// The round control: a pink dot to record, a pink rounded block to stop.
    private var button: some View {
        Button {
            if recorder.phase == .recording {
                Task { await recorder.stop() }
            } else {
                begin()
            }
        } label: {
            ZStack {
                Circle().strokeBorder(palette.text, lineWidth: 3)
                if isWorking {
                    ProgressView().tint(palette.text)
                } else if isRecording {
                    RoundedRectangle(cornerRadius: 8, style: .continuous).fill(palette.pink).frame(width: controlSize * 0.37, height: controlSize * 0.37)
                } else {
                    Circle().fill(Theme.gradient).frame(width: controlSize * 0.44, height: controlSize * 0.44)
                }
            }
            .frame(width: controlSize, height: controlSize)
            .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .disabled(isWorking || countdownLeft != nil || spent)
        .opacity(spent ? 0.35 : 1)
        .accessibilityLabel(recorder.phase == .recording ? "Stop recording" : "Start recording")
        .testID(recorder.phase == .recording ? "record.stop" : "record.start")
    }

    /// Starts a take: the countdown first when one is asked for, then the recorder.
    private func begin() {
        guard !recorder.isBusy, countdownLeft == nil, !spent else { return }
        begun = true
        lost = false
        recorder.onFinish = { recording in finished(recording) }
        recorder.allowsHaptics = !curveballs.isEmpty
        if locked { onLockChange(true) }
        onLiveChange(true)
        // A take has no touches in it, so the screen must not dim or lock part-way through.
        UIApplication.shared.isIdleTimerDisabled = true
        countdownTask = Task {
            var left = countdown
            while left > 0 {
                countdownLeft = left
                try? await Task.sleep(nanoseconds: 1_000_000_000)
                if Task.isCancelled { return }
                left -= 1
            }
            countdownLeft = nil
            guard !Task.isCancelled else { return }
            await recorder.start(maxSeconds: maxSeconds)
        }
    }

    private func phaseChanged() {
        switch recorder.phase {
        case .starting:
            levels = []
            spokenCount = 0
            onLiveChange(true)
            UIApplication.shared.isIdleTimerDisabled = true
            if mirrorPlanned { camera.start() }
            if let (portrait, _) = portraitPicture { portraitCamera.start(portrait) }
        case .recording:
            UIApplication.shared.isIdleTimerDisabled = true
            // Normally started in `.starting`; asked again here in case that step went unseen.
            if mirrorPlanned { camera.start() }
            if let (portrait, _) = portraitPicture { portraitCamera.start(portrait) }
            if showsRoom {
                onRoomReport(nil)
                audience.takeStarted()
            }
        case .failed, .microphoneDenied:
            onLiveChange(false)
            camera.stop()
            portraitCamera.stop()
            audience.takeDropped()
            UIApplication.shared.isIdleTimerDisabled = false
            fallThrough()
        case .idle:
            onLiveChange(false)
            camera.stop()
            portraitCamera.stop()
            audience.takeDropped()
            UIApplication.shared.isIdleTimerDisabled = false
        case .finishing:
            camera.stop()
            portraitCamera.stop()
            audience.takeEnded()
        }
    }

    /// The recorder has a finished take. The Room's report goes first, so the flow has it when
    /// the take arrives. (Done here and not on a change of phase: without speech recognition the
    /// recorder finishes in one step, and this screen may be gone before a change is seen.)
    private func finished(_ recording: Recording) {
        if showsRoom {
            audience.takeEnded()
            onRoomReport(audience.report)
        }
        onRecording(recording)
    }

    /// A One Take that ended with nothing recorded: say so and let the flow offer the way out.
    private func fallThrough() {
        guard locked, begun else { return }
        lost = true
        onLockChange(false)
    }
}
