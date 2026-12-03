import SwiftUI
import UIKit

/// A thin line that fills with the accent gradient as the take runs. `fraction` is 0...1.
struct TakeProgressLine: View {
    let fraction: Double

    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .leading) {
                Capsule().fill(Theme.nerve.hairline)
                Capsule().fill(Theme.gradient).frame(width: geometry.size.width * CGFloat(min(max(fraction, 0), 1)))
            }
        }
        .frame(height: 4)
        .accessibilityHidden(true)
    }
}

/// The line under the record control: what to do now, how long is left, or what went wrong.
struct RecordStatusView: View {
    let phase: Recorder.Phase
    /// The number showing in a countdown, if one is running.
    let countdownLeft: Int?
    /// A One Take that ended without a recording.
    let lost: Bool
    let stopHint: String
    let remaining: Int
    let maxSeconds: Double

    @Environment(\.openURL) private var openURL

    private var palette: Palette { Theme.nerve }

    @ViewBuilder
    var body: some View {
        switch phase {
        case .idle:
            if let countdownLeft {
                Text("Starting in \(countdownLeft)").capsLabel(color: palette.text)
            } else if lost {
                Text("The take was interrupted, so there is nothing to keep. Close and step up again when you are ready.")
                    .font(Theme.body(16, relativeTo: .callout))
                    .multilineTextAlignment(.center)
                    .foregroundStyle(Theme.warning)
            } else {
                Text("Tap to record · up to \(Int(maxSeconds)) seconds").capsLabel(color: palette.muted)
            }
        case .starting:
            Text("Getting ready…").capsLabel(color: palette.muted)
        case .recording:
            Text("\(stopHint) · \(remaining) seconds left").capsLabel(color: palette.text)
        case .finishing:
            Text("Finishing…").capsLabel(color: palette.muted)
        case .microphoneDenied:
            VStack(spacing: 10) {
                Text("\(AppConfig.appName) needs the microphone to hear you. Turn it on in Settings, then come back.")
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
                .foregroundStyle(Theme.warning)
        }
    }
}
