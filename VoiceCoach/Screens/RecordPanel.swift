import SwiftUI
import UIKit

/// The recording desk: label lettering, the live ribbons, an optional text to read, a progress rule
/// and the square record/stop control. Always the dark studio, whatever screen it sits on.
/// Used by the take flow and by drills.
@MainActor
struct RecordPanel: View {
    let maxSeconds: Double
    /// Label lettering at the top left, for example "Take Nº 0013".
    var label: String = "Take"
    /// What to read or talk about. Shown in one tone: the app has no live word timing to highlight with.
    var script: String? = nil
    /// The hint under the control while recording.
    var stopHint: String = "Tap to finish"
    /// True gives the panel its own dark block, for screens that are not the studio.
    var boxed = false
    /// The height of the ribbons. Nil uses the usual height for the kind of panel.
    var ribbonHeight: CGFloat? = nil
    let onRecording: (Recording) -> Void

    @StateObject private var recorder = Recorder()
    /// The live levels of this take so far (0...1), which the ribbons follow.
    @State private var levels: [Double] = []
    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var scenePhase

    private var palette: Palette { Theme.studio }
    private var isRecording: Bool { recorder.phase == .recording }
    private var isWorking: Bool { recorder.phase == .starting || recorder.phase == .finishing }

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
                Text(isRecording ? "● Rec \(LabelText.clock(recorder.elapsed))" : "Ready")
                    .capsLabel(bold: isRecording, color: isRecording ? palette.redText : palette.muted)
                    .accessibilityHidden(true)
            }
            RibbonsView(values: isRecording ? levels : [], progress: isRecording ? fraction : 1, showsCursor: isRecording)
                .frame(height: ribbonHeight ?? (boxed ? 150 : 200))
                .opacity(isRecording ? 1 : 0.35)
            if let script {
                Text(script)
                    .font(Theme.body(21, relativeTo: .title3))
                    .lineSpacing(6)
                    .foregroundStyle(isRecording ? palette.text : palette.soft)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            progressRule
            button
            status
                .frame(maxWidth: .infinity)
        }
        .padding(boxed ? 18 : 0)
        .frame(maxWidth: .infinity)
        .background {
            if boxed { StudioBackground(centerY: 0.3) }
        }
        .environment(\.colorScheme, .dark)
        .onAppear { recorder.onFinish = onRecording }
        .onDisappear { recorder.cancel() }
        .onChange(of: scenePhase) {
            // Recording can't continue in the background, so drop the take cleanly.
            if scenePhase == .background, recorder.isBusy { recorder.cancel() }
        }
        .onChange(of: recorder.elapsed) {
            if recorder.phase == .recording { levels.append(recorder.level) }
        }
        .onChange(of: recorder.phase) {
            if recorder.phase == .starting { levels = [] }
        }
    }

    /// A thin rule that fills with amber as the take runs.
    private var progressRule: some View {
        GeometryReader { geometry in
            ZStack(alignment: .leading) {
                Rectangle().fill(palette.hairline)
                Rectangle().fill(palette.accent).frame(width: geometry.size.width * CGFloat(fraction))
            }
        }
        .frame(height: 4)
        .accessibilityHidden(true)
    }

    /// The square control: a red dot to record, a red square to stop.
    private var button: some View {
        Button {
            Task {
                if recorder.phase == .recording {
                    await recorder.stop()
                } else {
                    await recorder.start(maxSeconds: maxSeconds)
                }
            }
        } label: {
            ZStack {
                Rectangle().strokeBorder(palette.text, lineWidth: 3)
                if isWorking {
                    ProgressView().tint(palette.text)
                } else if isRecording {
                    Rectangle().fill(palette.red).frame(width: 34, height: 34)
                } else {
                    Circle().fill(palette.red).frame(width: 38, height: 38)
                }
            }
            .frame(width: 92, height: 92)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(isWorking)
        .accessibilityLabel(recorder.phase == .recording ? "Stop recording" : "Start recording")
    }

    @ViewBuilder
    private var status: some View {
        switch recorder.phase {
        case .idle:
            Text("Tap to record · up to \(Int(maxSeconds)) seconds").capsLabel(color: palette.muted)
        case .starting:
            Text("Getting ready…").capsLabel(color: palette.muted)
        case .recording:
            Text("\(stopHint) · \(remaining) seconds left").capsLabel(color: palette.text)
        case .finishing:
            Text("Finishing…").capsLabel(color: palette.muted)
        case .microphoneDenied:
            VStack(spacing: 10) {
                Text("Voice Score needs the microphone to hear you. Turn it on in Settings, then come back.")
                    .font(Theme.body(16, relativeTo: .callout))
                    .multilineTextAlignment(.center)
                    .foregroundStyle(palette.text)
                Button("Open Settings") {
                    if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                }
                .buttonStyle(.voiceQuiet)
            }
        case .failed(let message):
            Text(message)
                .font(Theme.body(16, relativeTo: .callout))
                .multilineTextAlignment(.center)
                .foregroundStyle(palette.redText)
        }
    }
}
