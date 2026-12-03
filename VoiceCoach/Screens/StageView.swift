import SwiftUI

/// The first tab: the stage, one living line, the way in to recording a take, and the optional
/// "Raise the stakes" settings.
@MainActor
struct StageView: View {
    @EnvironmentObject private var history: HistoryStore
    @EnvironmentObject private var entitlements: Entitlements
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// The stakes and the surprise prompt, fixed when "Step up" is tapped so they can't change
    /// while the take flow is open.
    @State private var launch: TakeLaunch?
    @State private var lastSurprise: String?

    private var palette: Palette { Theme.nerve }

    /// The line follows the pitch contour of the latest take. Before the first take it is a fixed sample.
    private var line: [Double] {
        let contour = history.latest?.take?.voiceprint.contour ?? VoiceprintData.sample.contour
        return contour.map { ($0 + 1) / 2 }
    }

    private var countLine: String {
        switch history.entries.count {
        case 0: return "No takes yet"
        case 1: return "1 take"
        default: return "\(history.entries.count) takes"
        }
    }

    var body: some View {
        GeometryReader { geometry in
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    VStack(alignment: .leading, spacing: 0) {
                        HStack(alignment: .firstTextBaseline) {
                            Text(AppConfig.appName)
                                .font(Theme.display(22, relativeTo: .title3))
                                .foregroundStyle(palette.text)
                            Spacer()
                            Text(countLine).capsLabel(color: palette.muted)
                        }
                        .padding(.top, 18)
                        ribbons
                            .frame(height: max(120, geometry.size.height * 0.24))
                            .padding(.vertical, 12)
                        Spacer(minLength: 12)
                        headline
                        Text("Thirty seconds of your voice. See it, score it, and steady it a little each day.")
                            .font(Theme.body(18))
                            .lineSpacing(4)
                            .foregroundStyle(palette.soft)
                            .padding(.top, 14)
                        Button {
                            stepUp()
                        } label: {
                            HStack(spacing: 12) {
                                Circle().fill(palette.onAccent).frame(width: 12, height: 12)
                                Text("Step up")
                            }
                        }
                        .buttonStyle(.voicePrimary)
                        .padding(.top, 26)
                        footer
                            .frame(maxWidth: .infinity)
                            .padding(.top, 14)
                            .padding(.bottom, 20)
                    }
                    .frame(minHeight: geometry.size.height)
                    StakesSection()
                        .padding(.top, 8)
                        .padding(.bottom, 28)
                }
                .padding(.horizontal, 24)
            }
        }
        .stageBackground(centerY: 0.36)
        .fullScreenCover(item: $launch) { launch in
            CheckFlowView(piece: launch.piece, stakes: launch.stakes)
        }
    }

    /// "Turn nerves into confidence.", the last word in the accent gradient.
    private var headline: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Turn nerves into")
                .font(Theme.display(42, relativeTo: .largeTitle))
                .foregroundStyle(palette.text)
            Text("confidence.")
                .font(Theme.display(42, relativeTo: .largeTitle, italic: true))
                .foregroundStyle(Theme.gradient)
        }
        .lineLimit(1)
        .minimumScaleFactor(0.6)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Turn nerves into confidence.")
        .accessibilityAddTraits(.isHeader)
    }

    /// Reads the stakes as they are set now and, for a Surprise Topic, draws the prompt: from
    /// every prompt with the purchase, from the free pieces without it.
    private func stepUp() {
        let chosen = Stakes.saved()
        let surprise = chosen.surprise ? SurpriseTopic.draw(unlocked: entitlements.isPro, avoiding: lastSurprise) : nil
        if let surprise { lastSurprise = surprise.id }
        launch = TakeLaunch(piece: surprise, stakes: chosen)
    }

    /// The line drifts gently. With Reduce Motion it stays still.
    private var ribbons: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 24, paused: reduceMotion)) { timeline in
            let seconds = timeline.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 3600)
            RibbonsView(values: line, count: 9, swing: 0.3, phase: reduceMotion ? 0 : seconds * 0.9)
        }
    }

    private var footer: some View {
        VStack(spacing: 6) {
            Text("Your voice never leaves your phone").capsLabel(size: 11, tracking: 2, color: palette.muted)
            if let latest = history.latest {
                Text("Last take · \(LabelText.number(history.entries.count)) · Score \(latest.total)")
                    .capsLabel(size: 11, tracking: 2, color: palette.muted)
                    .accessibilityLabel("Last take: Voice Score \(latest.total) out of 100")
            }
            if history.saveFailed {
                Text("Your latest take couldn't be saved to this iPhone's storage.")
                    .font(Theme.body(13, relativeTo: .footnote))
                    .foregroundStyle(Theme.warning)
            }
        }
    }
}
