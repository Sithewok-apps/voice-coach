import SwiftUI
import UIKit

/// The record button inside a live voiceprint that forms from the microphone level, with a countdown.
/// Used by the Voice Score check and by drills.
@MainActor
struct RecordPanel: View {
    let maxSeconds: Double
    let onRecording: (Recording) -> Void

    @StateObject private var recorder = Recorder()
    /// The live levels of this take so far (0...1), which the forming voiceprint is drawn from.
    @State private var levels: [Double] = []
    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var scenePhase

    private var isRecording: Bool { recorder.phase == .recording }

    private var remaining: Int {
        max(0, Int((recorder.maxSeconds - recorder.elapsed).rounded(.up)))
    }

    /// How far through the take we are, 0...1. 0 when not recording.
    private var fraction: Double {
        isRecording ? min(1, max(0, recorder.elapsed / max(recorder.maxSeconds, 1))) : 0
    }

    var body: some View {
        VStack(spacing: 14) {
            ZStack {
                VoiceprintView(data: VoiceprintData.live(levels: levels, progress: fraction), progress: fraction)
                    .accessibilityHidden(true)
                button
            }
            .frame(maxWidth: 340)
            status
                .font(.callout)
                .frame(maxWidth: .infinity)
        }
        .frame(maxWidth: .infinity)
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
                Circle()
                    .fill(LinearGradient(colors: Theme.warm, startPoint: .topLeading, endPoint: .bottomTrailing))
                    .opacity(isRecording ? 0 : 1)
                Circle()
                    .fill(Theme.card)
                    .opacity(isRecording ? 1 : 0)
                Circle().stroke(Theme.line, lineWidth: 4)
                Circle()
                    .trim(from: 0, to: CGFloat(fraction))
                    .stroke(Theme.pink, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                if recorder.phase == .starting || recorder.phase == .finishing {
                    ProgressView().tint(Color.white)
                } else {
                    Image(systemName: isRecording ? "stop.fill" : "mic.fill")
                        .font(.system(size: 32, weight: .bold))
                        .foregroundStyle(isRecording ? Theme.pink : Color.white)
                }
            }
            .frame(width: 88, height: 88)
            .shadow(color: Theme.pink.opacity(isRecording ? 0 : 0.45), radius: 18)
            .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .disabled(recorder.phase == .starting || recorder.phase == .finishing)
        .accessibilityLabel(recorder.phase == .recording ? "Stop recording" : "Start recording")
    }

    @ViewBuilder
    private var status: some View {
        switch recorder.phase {
        case .idle:
            Text("Tap to record, up to \(Int(maxSeconds)) seconds").foregroundStyle(Theme.soft)
        case .starting:
            Text("Getting ready…").foregroundStyle(Theme.soft)
        case .recording:
            Text("\(remaining) seconds left. Tap to finish.").monospacedDigit().foregroundStyle(Theme.ink)
        case .finishing:
            Text("Finishing…").foregroundStyle(Theme.soft)
        case .microphoneDenied:
            VStack(spacing: 10) {
                Text("Voice Score needs the microphone to hear you. Turn it on in Settings, then come back.")
                    .multilineTextAlignment(.center)
                    .foregroundStyle(Theme.ink)
                Button("Open Settings") {
                    if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                }
                .buttonStyle(.voiceQuiet)
            }
        case .failed(let message):
            Text(message).multilineTextAlignment(.center).foregroundStyle(Theme.coral)
        }
    }
}
