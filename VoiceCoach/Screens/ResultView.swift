import SwiftUI
import UIKit

/// One take, pressed: the print, the stamp, the voice type, the label-style scores, tips and sharing.
/// By day it is ink on paper; by night the same lines glow on black.
/// Free users see the print, the type, the total and one sub-score. The purchase unlocks the rest.
@MainActor
struct ResultView: View {
    let analysis: Analysis
    let voiceType: VoiceType
    /// Which saved take this is (1 for the first), for the Nº on its label.
    let number: Int
    let date: Date
    /// True for a take that was just recorded: the print is pressed on screen and the stamp lands
    /// with a light tap. False for a take opened from the wall of prints.
    var animated = true
    /// "Record another take". Nil hides the button.
    var onAgain: (() -> Void)? = nil
    let onPractise: () -> Void

    @EnvironmentObject private var entitlements: Entitlements
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var showPaywall = false
    @State private var showShare = false
    @State private var showMarkup = false
    @State private var stamped = false

    private var palette: Palette { Theme.palette(for: colorScheme) }
    private var finish: PrintFinish { PrintFinish(colorScheme) }

    /// The sub-scores this user can see: all of them once unlocked, otherwise the first one measured.
    private var visible: [Metric] {
        entitlements.isPro ? analysis.available : Array(analysis.available.prefix(1))
    }

    private var locked: [Metric] {
        analysis.available.filter { !visible.contains($0) }
    }

    private var tips: [CoachTip] {
        Tips.tips(for: analysis).filter { visible.contains($0.metric) }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                HStack {
                    Text(LabelText.number(number)).capsLabel(bold: true, color: palette.text)
                    Spacer()
                    Text("\(LabelText.longDate(date)) · \(LabelText.clock(analysis.duration))")
                        .capsLabel(bold: true, color: palette.text)
                }
                pressedPrint
                identity
                ScoreTable(total: analysis.total, scores: analysis.scores, visible: visible, locked: locked, palette: palette) {
                    showPaywall = true
                }
                HStack(spacing: 12) {
                    Button("Share my print") { showShare = true }
                        .buttonStyle(.voicePrimary)
                    Button(action: onPractise) {
                        HStack(spacing: 6) {
                            Text("Practise")
                            Image(systemName: "arrow.right")
                        }
                    }
                    .buttonStyle(.voiceQuiet)
                    .frame(maxWidth: 150)
                }
                Button {
                    showMarkup = true
                } label: {
                    HStack(spacing: 6) {
                        Text("Your words, marked up")
                        Image(systemName: "arrow.right")
                    }
                }
                .buttonStyle(.voiceQuiet)
                .accessibilityHint("Shows what you said with fillers, rushed stretches and pauses marked")
                ResultNotes(analysis: analysis, voiceType: voiceType, visible: visible, locked: locked, tips: tips, showsGrowthTip: entitlements.isPro, palette: palette) {
                    showPaywall = true
                }
                if let onAgain {
                    Button("Record another take", action: onAgain)
                        .buttonStyle(.voiceQuiet)
                }
            }
            .padding(20)
        }
        .pageBackground(glow: voiceType.ink.nightGlow)
        .sheet(isPresented: $showPaywall) { PaywallView(config: AppConfig.paywall) }
        .sheet(isPresented: $showMarkup) {
            MarkedUpView(spoken: analysis.spoken, number: number, date: date)
        }
        .sheet(isPresented: $showShare) {
            SharePrintView(total: analysis.total, voiceType: voiceType, voiceprint: analysis.voiceprint, initial: finish)
        }
    }

    /// The print with the red stamp over its lower right corner.
    private var pressedPrint: some View {
        ZStack(alignment: .bottomTrailing) {
            FormingVoiceprint(data: analysis.voiceprint, ink: voiceType.ink, finish: finish, animated: animated) { press() }
                .frame(maxWidth: 440)
                .frame(maxWidth: .infinity)
            StampView(typeName: voiceType.name, score: analysis.total, palette: palette)
                .opacity(stamped || !animated ? 1 : 0)
                .scaleEffect(stamped || !animated ? 1 : 1.4)
                .padding(.trailing, 2)
                .padding(.bottom, 6)
        }
    }

    /// The stamp lands once the print is complete, with a light tap for a fresh take.
    private func press() {
        guard !stamped else { return }
        if animated && !reduceMotion {
            withAnimation(.spring(response: 0.26, dampingFraction: 0.6)) { stamped = true }
        } else {
            stamped = true
        }
        if animated { UIImpactFeedbackGenerator(style: .light).impactOccurred() }
    }

    /// "YOUR VOICE IS", the tier if it is a rare one, the type name and what it means.
    private var identity: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                Text("Your voice is").capsLabel(tracking: 4, color: palette.muted)
                if let tier = voiceType.tier.label {
                    Text(tier)
                        .capsLabel(size: 10, tracking: 2, bold: true, color: palette.redText)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .overlay(Rectangle().strokeBorder(palette.redText, lineWidth: 1.5))
                        .accessibilityLabel("\(tier) type")
                }
            }
            Text(voiceType.name)
                .font(Theme.display(32, relativeTo: .largeTitle))
                .foregroundStyle(palette.isNight ? palette.text : voiceType.ink.dayColor)
                .lineLimit(2)
                .minimumScaleFactor(0.6)
                .accessibilityAddTraits(.isHeader)
            Text(voiceType.summary)
                .font(Theme.body(18))
                .lineSpacing(4)
                .foregroundStyle(palette.soft)
            if let register = VoiceType.registerLine(medianHz: analysis.measures.medianPitchHz) {
                Text(register)
                    .font(Theme.body(14, relativeTo: .footnote))
                    .foregroundStyle(palette.muted)
            }
            Text(Tips.headline(for: analysis))
                .font(Theme.body(16, relativeTo: .subheadline, semibold: true))
                .foregroundStyle(palette.text)
                .padding(.top, 2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
