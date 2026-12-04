import SwiftUI
import UIKit

/// One finished take: the glowing print, the voice type in italic serif, the scores, the Composure
/// panel when curveballs were on, The Room's card when a room was watching, tips and sharing.
/// Free users see the print, the type, the total and one sub-score. The purchase unlocks the rest.
@MainActor
struct ResultView: View {
    let analysis: Analysis
    let voiceType: VoiceType
    /// Which saved take this is (1 for the first), for the Nº on its label.
    let number: Int
    let date: Date
    /// True for a take that was just recorded: the print draws itself on screen and a light tap
    /// marks the moment it is complete. False for a take opened from the wall of prints.
    var animated = true
    /// One Take and curveball details saved with the take. Nil when no stakes were raised.
    var extras: TakeExtras? = nil
    /// How The Room stood at the end, for a take just recorded in one. Never saved.
    var room: RoomReport? = nil
    /// "Record another take". Nil hides the button.
    var onAgain: (() -> Void)? = nil
    let onPractise: () -> Void

    @EnvironmentObject private var entitlements: Entitlements
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var showPaywall = false
    @State private var showShare = false
    @State private var showMarkup = false
    @State private var formed = false

    private var palette: Palette { Theme.nerve }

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
                FormingVoiceprint(data: analysis.voiceprint, ink: voiceType.ink, animated: animated) { printFormed() }
                    .frame(maxWidth: 440)
                    .frame(maxWidth: .infinity)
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
                if let results = extras?.composure, !results.isEmpty {
                    ComposurePanel(results: results, unlocked: entitlements.isPro) { showPaywall = true }
                }
                if let room {
                    RoomCard(report: room)
                }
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
        .stageBackground(glow: voiceType.ink.stageGlow)
        .sheet(isPresented: $showPaywall) { PaywallView(config: AppConfig.paywall) }
        .sheet(isPresented: $showMarkup) {
            MarkedUpView(spoken: analysis.spoken, number: number, date: date)
        }
        .sheet(isPresented: $showShare) {
            SharePrintView(total: analysis.total, voiceType: voiceType, voiceprint: analysis.voiceprint)
        }
    }

    /// A light tap when the print of a fresh take is complete; the type name fades in with it.
    private func printFormed() {
        guard !formed else { return }
        if animated && !reduceMotion {
            withAnimation(.easeOut(duration: 0.3)) { formed = true }
        } else {
            formed = true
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
                        .capsLabel(size: 10, tracking: 2, bold: true, color: palette.pink)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .overlay(Capsule().strokeBorder(palette.pink, lineWidth: 1.5))
                        .accessibilityLabel("\(tier) type")
                }
                if extras?.oneTake == true {
                    Text("One take")
                        .capsLabel(size: 10, tracking: 2, bold: true, color: palette.text)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .overlay(Capsule().strokeBorder(palette.rule, lineWidth: 1.5))
                        .accessibilityLabel("Recorded as one take, with no retakes")
                }
            }
            Text(voiceType.name)
                .font(Theme.display(40, relativeTo: .largeTitle, italic: true))
                .foregroundStyle(palette.text)
                .opacity(formed || !animated ? 1 : 0.25)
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
