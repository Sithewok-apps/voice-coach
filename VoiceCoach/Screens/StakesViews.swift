import SwiftUI
import UIKit

/// The top of the recording screen: who is watching (the audience) and the Options (One Take,
/// Curveballs). Chosen here, for this take, so nothing set on another tab changes a take unseen.
@MainActor
struct AudienceBar: View {
    let piece: Piece?
    @Binding var stakes: Stakes
    /// Told whether the camera may be used, after asking.
    var onCameraChange: (Bool) -> Void = { _ in }

    @State private var cameraAllowed = MirrorCamera.isAllowed
    @State private var cameraRefused = MirrorCamera.isRefused
    @Environment(\.openURL) private var openURL

    private var palette: Palette { Theme.nerve }

    private var audience: Binding<Audience> {
        Binding(get: { stakes.audience }, set: { chosen in
            stakes = stakes.with(chosen)
            Audience.remember(chosen, for: piece)
            if chosen.usesCamera { askForCamera() }
        })
    }

    private var oneTake: Binding<Bool> {
        Binding(get: { stakes.oneTake }, set: {
            stakes.oneTake = $0
            AppFolders.defaults.set($0, forKey: Stakes.Key.oneTake)
        })
    }

    private var curveballs: Binding<Bool> {
        Binding(get: { stakes.curveballs }, set: {
            stakes.curveballs = $0
            AppFolders.defaults.set($0, forKey: Stakes.Key.curveballs)
        })
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Menu {
                    Picker("Audience", selection: audience) {
                        ForEach(Audience.choices(for: piece)) { choice in
                            Text(choice.title).tag(choice)
                        }
                    }
                } label: {
                    chip("Audience", stakes.audience.title)
                }
                .accessibilityLabel("Audience: \(stakes.audience.title)")
                .testID("audience.menu")
                Menu {
                    Toggle("One Take: a 3-2-1, then no cancel or retake", isOn: oneTake)
                    Toggle(stakes.room == .off ? "Curveballs: cards interrupt you mid-take" : "Curveballs: off while a room is watching", isOn: curveballs)
                        .disabled(stakes.room != .off)
                } label: {
                    chip("Options", stakes.optionsSummary ?? "None")
                }
                .accessibilityLabel("Options: \(stakes.optionsSummary ?? "none")")
            }
            cameraNote
        }
        .onAppear {
            cameraAllowed = MirrorCamera.isAllowed
            cameraRefused = MirrorCamera.isRefused
        }
    }

    private func chip(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).capsLabel(size: 10, tracking: 1.5, color: palette.muted)
            HStack(spacing: 6) {
                Text(value)
                    .font(Theme.body(15, relativeTo: .subheadline, semibold: true))
                    .foregroundStyle(palette.text)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Spacer(minLength: 0)
                Image(systemName: "chevron.down")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(palette.muted)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 7)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(palette.hairline, lineWidth: 1))
        .contentShape(Rectangle())
    }

    /// The camera, only when the audience needs it: a way to allow it, or where to switch it on.
    @ViewBuilder
    private var cameraNote: some View {
        if stakes.audience.usesCamera && !cameraAllowed {
            if cameraRefused {
                HStack(spacing: 8) {
                    Text(stakes.audience == .portrait ? "The camera is off for this app, so the portrait stays still." : "The camera is off for this app, so the Mirror can't show you.")
                        .foregroundStyle(palette.muted)
                    Button("Open iPhone Settings") {
                        if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                    }
                    .foregroundStyle(palette.pink)
                }
                .font(Theme.body(13, relativeTo: .footnote))
            } else {
                Button {
                    askForCamera()
                } label: {
                    Text(stakes.audience == .portrait ? "Allow the camera so the portrait moves with your face. Nothing is recorded." : "Allow the camera to see yourself. Nothing is recorded.")
                        .multilineTextAlignment(.leading)
                }
                .font(Theme.body(13, relativeTo: .footnote, semibold: true))
                .foregroundStyle(palette.pink)
            }
        }
    }

    private func askForCamera() {
        Task {
            cameraAllowed = await MirrorCamera.requestAccess()
            cameraRefused = MirrorCamera.isRefused
            onCameraChange(cameraAllowed)
        }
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
    /// The audience and Curveballs it will be taken with, when any: "Hostile room · Curveballs".
    var setup: String? = nil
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
                    if let setup {
                        Text(setup).capsLabel(size: 11, tracking: 2, bold: true, color: palette.text)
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

/// The end of a One Take that could not be measured. That take has no second go, so it says why
/// there is no print, then offers a new take (not on a Surprise Topic) or Close.
@MainActor
struct OneTakeEndedPage: View {
    let reason: String
    /// Plays the recording that got no score. Nil when there is none.
    var onHear: (() -> Void)? = nil
    /// Nil hides "Record again".
    let onAgain: (() -> Void)?
    let onClose: () -> Void

    private var palette: Palette { Theme.nerve }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("One Take").capsLabel(color: palette.pink)
                Text("That's the take")
                    .font(Theme.display(34, relativeTo: .largeTitle))
                    .foregroundStyle(palette.text)
                    .accessibilityAddTraits(.isHeader)
                Text("A One Take has no second go, and this one couldn't be measured, so there is no print to keep.")
                    .font(Theme.body(17))
                    .lineSpacing(4)
                    .foregroundStyle(palette.soft)
                if !reason.isEmpty {
                    Text(reason)
                        .font(Theme.body(15, relativeTo: .callout))
                        .lineSpacing(3)
                        .foregroundStyle(palette.muted)
                }
                if let onHear {
                    Button("Hear the recording", action: onHear)
                        .buttonStyle(.voiceQuiet)
                }
                if let onAgain {
                    Button("Record again", action: onAgain)
                        .buttonStyle(.voicePrimary)
                        .padding(.top, 10)
                        .accessibilityHint("Starts a new take")
                }
                Button("Close", action: onClose)
                    .buttonStyle(.voiceQuiet)
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 28)
        }
    }
}
