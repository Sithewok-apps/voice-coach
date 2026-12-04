import SwiftUI
import UIKit

/// "Raise the stakes" on the STAGE tab: five optional ways to add pressure to a take. Each has a
/// one-line explanation, all are off until switched on, and any mix can be on at once (The Room
/// takes the Mirror's place on screen). The Room is only offered when its clips are in the build.
@MainActor
struct StakesSection: View {
    @AppStorage(Stakes.Key.oneTake) private var oneTake = false
    @AppStorage(Stakes.Key.surprise) private var surprise = false
    @AppStorage(Stakes.Key.curveballs) private var curveballs = false
    @AppStorage(Stakes.Key.mirror) private var mirror = false
    @AppStorage(Stakes.Key.room) private var room: RoomMode = .off
    @State private var cameraRefused = false
    @Environment(\.openURL) private var openURL

    private var palette: Palette { Theme.nerve }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Raise the stakes")
                .capsLabel(color: palette.pink)
                .accessibilityAddTraits(.isHeader)
            VStack(spacing: 0) {
                row("One Take", "A 3-2-1 countdown, then no cancel and no retake.", $oneTake)
                Rule()
                row("Surprise Topic", "A random prompt, 10 seconds to prepare, then it starts.", $surprise)
                Rule()
                row("Curveballs", "Interruption cards appear mid-take. Keep going.", $curveballs)
                Rule()
                row("Mirror", "See yourself while you speak. The camera is never recorded.", $mirror)
                if RoomLibrary.isAvailable {
                    Rule()
                    RoomStakeRow(mode: $room)
                }
            }
            .themeCard()
            if mirror && room != .off && RoomLibrary.isAvailable {
                Text("The Room takes the Mirror's place while it is on.")
                    .font(Theme.body(13, relativeTo: .footnote))
                    .foregroundStyle(palette.muted)
            }
            if mirror && cameraRefused {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Camera access is off for this app, so Mirror can't show you. Takes carry on without it. You can allow the camera in Settings.")
                        .font(Theme.body(14, relativeTo: .footnote))
                        .foregroundStyle(palette.soft)
                    Button("Open Settings") {
                        if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                    }
                    .font(Theme.body(14, relativeTo: .footnote, semibold: true))
                    .foregroundStyle(palette.pink)
                }
            }
            Text("All optional, all off until you switch them on. They also apply to takes of Library pieces, except Surprise Topic.")
                .font(Theme.body(13, relativeTo: .footnote))
                .foregroundStyle(palette.muted)
        }
        .onAppear { cameraRefused = MirrorCamera.isRefused }
        .onChange(of: mirror) {
            guard mirror else { return }
            // Ask here, when Mirror is switched on, so no permission prompt lands in the middle of a take.
            Task {
                let allowed = await MirrorCamera.requestAccess()
                cameraRefused = !allowed
            }
        }
    }

    private func row(_ title: String, _ line: String, _ isOn: Binding<Bool>) -> some View {
        Toggle(isOn: isOn) {
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(Theme.body(17, semibold: true))
                    .foregroundStyle(palette.text)
                Text(line)
                    .font(Theme.body(14, relativeTo: .footnote))
                    .foregroundStyle(palette.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .tint(palette.accent)
        .padding(.vertical, 10)
    }
}

/// A curveball card as it appears over the ribbons for a few seconds.
struct CurveballCard: View {
    let text: String

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 16, style: .continuous)
        return Text(text)
            .font(Theme.body(18, relativeTo: .headline, semibold: true))
            .multilineTextAlignment(.center)
            .foregroundStyle(Theme.nerve.text)
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity)
            .background(Theme.nerve.background.opacity(0.92), in: shape)
            .overlay(shape.strokeBorder(Theme.nerve.pink, lineWidth: 1.5))
            .accessibilityLabel("Curveball: \(text)")
    }
}

/// Surprise Topic: the drawn prompt with a visible countdown to prepare. `onDone` fires once
/// when the countdown reaches zero; the flow then starts recording by itself.
@MainActor
struct PrepCountdownPage: View {
    let piece: Piece
    var seconds = Stakes.surpriseCountdown
    /// True adds the reminder that this is also a One Take.
    var oneTake = false
    let onDone: () -> Void

    @State private var left = Stakes.surpriseCountdown

    private var palette: Palette { Theme.nerve }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text("Surprise topic").capsLabel(color: palette.pink)
                Text(piece.prompt)
                    .font(Theme.display(30, relativeTo: .title))
                    .foregroundStyle(palette.text)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                if let guidance = piece.guidance {
                    Text(guidance)
                        .font(Theme.body(17))
                        .lineSpacing(4)
                        .foregroundStyle(palette.soft)
                }
                VStack(spacing: 6) {
                    Text("\(left)")
                        .font(Theme.display(96, fixed: true))
                        .foregroundStyle(Theme.gradient)
                        .accessibilityLabel("\(left) seconds to prepare")
                    Text("Recording starts by itself").capsLabel(color: palette.muted)
                    if oneTake {
                        Text("One take · no cancel, no retake").capsLabel(size: 11, tracking: 2, bold: true, color: palette.text)
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.top, 12)
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 20)
        }
        .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
        .task {
            // Nobody touches the screen while preparing, so it must not dim or lock.
            UIApplication.shared.isIdleTimerDisabled = true
            left = max(seconds, 0)
            while left > 0 {
                try? await Task.sleep(nanoseconds: 1_000_000_000)
                if Task.isCancelled { return }
                left -= 1
            }
            onDone()
        }
    }
}
