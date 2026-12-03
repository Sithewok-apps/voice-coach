import SwiftUI
import UIKit

/// The record button with a live level meter and countdown. Used by the Voice Score check and by drills.
@MainActor
struct RecordPanel: View {
    let maxSeconds: Double
    let onRecording: (Recording) -> Void

    @StateObject private var recorder = Recorder()
    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var scenePhase

    private var remaining: Int {
        max(0, Int((recorder.maxSeconds - recorder.elapsed).rounded(.up)))
    }

    var body: some View {
        VStack(spacing: 16) {
            LevelMeter(level: recorder.phase == .recording ? recorder.level : 0)
            button
            status
        }
        .frame(maxWidth: .infinity)
        .onAppear { recorder.onFinish = onRecording }
        .onDisappear { recorder.cancel() }
        .onChange(of: scenePhase) {
            // Recording can't continue in the background, so drop the take cleanly.
            if scenePhase == .background, recorder.isBusy { recorder.cancel() }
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
                Circle().stroke(Color.secondary.opacity(0.2), lineWidth: 6)
                Circle()
                    .trim(from: 0, to: recorder.phase == .recording ? CGFloat(recorder.elapsed / max(recorder.maxSeconds, 1)) : 0)
                    .stroke(Color.accentColor, style: StrokeStyle(lineWidth: 6, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                Circle().fill(recorder.phase == .recording ? Color.red : Color.accentColor).padding(12)
                if recorder.phase == .starting || recorder.phase == .finishing {
                    ProgressView().tint(.white)
                } else {
                    Image(systemName: recorder.phase == .recording ? "stop.fill" : "mic.fill")
                        .font(.system(size: 34))
                        .foregroundStyle(.white)
                }
            }
            .frame(width: 120, height: 120)
        }
        .buttonStyle(.plain)
        .disabled(recorder.phase == .starting || recorder.phase == .finishing)
        .accessibilityLabel(recorder.phase == .recording ? "Stop recording" : "Start recording")
    }

    @ViewBuilder
    private var status: some View {
        switch recorder.phase {
        case .idle:
            Text("Tap to record, up to \(Int(maxSeconds)) seconds").foregroundStyle(.secondary)
        case .starting:
            Text("Getting ready…").foregroundStyle(.secondary)
        case .recording:
            Text("\(remaining) seconds left. Tap to finish.").monospacedDigit()
        case .finishing:
            Text("Finishing…").foregroundStyle(.secondary)
        case .microphoneDenied:
            VStack(spacing: 8) {
                Text("Voice Score needs the microphone to hear you. Turn it on in Settings, then come back.")
                    .multilineTextAlignment(.center)
                Button("Open Settings") {
                    if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                }
            }
        case .failed(let message):
            Text(message).multilineTextAlignment(.center).foregroundStyle(.red)
        }
    }
}
