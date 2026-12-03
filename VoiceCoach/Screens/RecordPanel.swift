import SwiftUI
import UIKit

/// The recording desk: label lettering, the live ribbons (with the Mirror behind them when it is
/// on), an optional text to read, a progress line and the round record/stop control.
/// Used by the take flow and by drills. The stakes (countdown, lock, curveballs, mirror) are all
/// off unless the caller turns them on.
@MainActor
struct RecordPanel: View {
    let maxSeconds: Double
    /// Label lettering at the top left, for example "Take Nº 0013".
    var label: String = "Take"
    /// What to read or talk about. Shown in one tone: the app has no live word timing to highlight with.
    var script: String? = nil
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
    /// Tells a One Take flow when the take is under way (true) and when it has fallen through
    /// without a recording (false), so the flow knows when leaving is allowed.
    var onLockChange: (Bool) -> Void = { _ in }
    let onRecording: (Recording) -> Void

    @StateObject private var recorder = Recorder()
    /// The live levels of this take so far (0...1), which the ribbons follow.
    @State private var levels: [Double] = []
    @State private var countdownLeft: Int?
    @State private var countdownTask: Task<Void, Never>?
    @State private var begun = false
    /// A One Take that ended without a recording (interrupted, or the app left the screen).
    @State private var lost = false
    @State private var camera = MirrorCamera()
    @Environment(\.scenePhase) private var scenePhase

    private var palette: Palette { Theme.nerve }
    private var isRecording: Bool { recorder.phase == .recording }
    private var isWorking: Bool { recorder.phase == .starting || recorder.phase == .finishing }
    private var spent: Bool { locked && begun && !isRecording }
    private var activeCard: CurveballMoment? {
        isRecording ? Curveballs.active(curveballs, at: recorder.elapsed) : nil
    }
    private var showsMirror: Bool {
        mirror && MirrorCamera.isAllowed && (isRecording || recorder.phase == .starting)
    }

    private var remaining: Int {
        max(0, Int((recorder.maxSeconds - recorder.elapsed).rounded(.up)))
    }

    /// How far through the take we are, 0...1. 0 when not recording.
    private var fraction: Double {
        isRecording ? min(1, max(0, recorder.elapsed / max(recorder.maxSeconds, 1))) : 0
    }

    var body: some View {
        VStack(spacing: 18) {
            HStack {
                Text(label).capsLabel(color: palette.muted)
                Spacer()
                Text(isRecording ? "● Live \(LabelText.clock(recorder.elapsed))" : "Ready")
                    .capsLabel(bold: isRecording, color: isRecording ? palette.pink : palette.muted)
                    .accessibilityHidden(true)
            }
            desk
            if let script {
                Text(script)
                    .font(Theme.display(22, relativeTo: .title3, heavy: false))
                    .lineSpacing(6)
                    .foregroundStyle(isRecording ? palette.text : palette.soft)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            TakeProgressLine(fraction: fraction)
            button
            RecordStatusView(phase: recorder.phase, countdownLeft: countdownLeft, lost: lost, stopHint: stopHint, remaining: remaining, maxSeconds: maxSeconds)
                .frame(maxWidth: .infinity)
            if mirror && MirrorCamera.isRefused {
                Text("Mirror is on, but camera access is off for this app in Settings. The take carries on without it.")
                    .font(Theme.body(13, relativeTo: .footnote))
                    .multilineTextAlignment(.center)
                    .foregroundStyle(palette.muted)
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
        .onAppear { recorder.onFinish = onRecording }
        .task {
            if autoStart && !begun { begin() }
        }
        .onDisappear {
            countdownTask?.cancel()
            recorder.cancel()
            camera.stop()
            UIApplication.shared.isIdleTimerDisabled = false
        }
        .onChange(of: scenePhase) {
            // Recording can't continue in the background, so drop the take cleanly.
            guard scenePhase == .background, recorder.isBusy || countdownLeft != nil else { return }
            countdownTask?.cancel()
            countdownLeft = nil
            recorder.cancel()
            UIApplication.shared.isIdleTimerDisabled = false
            fallThrough()
        }
        .onChange(of: recorder.elapsed) {
            if recorder.phase == .recording { levels.append(recorder.level) }
        }
        .onChange(of: recorder.phase) { phaseChanged() }
        .onChange(of: activeCard?.time) {
            guard let card = activeCard else { return }
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            UIAccessibility.post(notification: .announcement, argument: card.text)
        }
    }

    /// The ribbons, with the mirror behind them, the countdown number and any curveball card on top.
    private var desk: some View {
        let height = ribbonHeight ?? (boxed ? 150 : 200)
        return ZStack {
            if showsMirror { MirrorBackdrop(camera: camera) }
            RibbonsView(values: isRecording ? levels : [], progress: isRecording ? fraction : 1, showsCursor: isRecording)
                .opacity(isRecording ? 1 : 0.35)
            if let countdownLeft {
                Text("\(countdownLeft)")
                    .font(Theme.display(84, fixed: true))
                    .foregroundStyle(Theme.gradient)
                    .accessibilityLabel("Starting in \(countdownLeft)")
            }
            if let card = activeCard {
                CurveballCard(text: card.text)
                    .frame(maxHeight: .infinity, alignment: .top)
                    .transition(.opacity)
            }
        }
        .frame(height: showsMirror ? max(height, 230) : height)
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
                    RoundedRectangle(cornerRadius: 8, style: .continuous).fill(palette.pink).frame(width: 34, height: 34)
                } else {
                    Circle().fill(Theme.gradient).frame(width: 40, height: 40)
                }
            }
            .frame(width: 92, height: 92)
            .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .disabled(isWorking || countdownLeft != nil || spent)
        .opacity(spent ? 0.35 : 1)
        .accessibilityLabel(recorder.phase == .recording ? "Stop recording" : "Start recording")
    }

    /// Starts a take: the countdown first when one is asked for, then the recorder.
    private func begin() {
        guard !recorder.isBusy, countdownLeft == nil, !spent else { return }
        begun = true
        lost = false
        recorder.onFinish = onRecording
        recorder.allowsHaptics = !curveballs.isEmpty
        if locked { onLockChange(true) }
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
            UIApplication.shared.isIdleTimerDisabled = true
            if mirror { camera.start() }
        case .recording:
            UIApplication.shared.isIdleTimerDisabled = true
        case .failed, .microphoneDenied:
            camera.stop()
            UIApplication.shared.isIdleTimerDisabled = false
            fallThrough()
        case .idle:
            camera.stop()
            UIApplication.shared.isIdleTimerDisabled = false
        case .finishing:
            camera.stop()
        }
    }

    /// A One Take that ended with nothing recorded: say so and let the flow offer the way out.
    private func fallThrough() {
        guard locked, begun else { return }
        lost = true
        onLockChange(false)
    }
}
