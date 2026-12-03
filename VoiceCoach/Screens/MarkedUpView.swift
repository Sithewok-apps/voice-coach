import SwiftUI

/// "Your words, marked up": what was said in one take, with filler words highlighted, rushed
/// stretches underlined and pauses shown where they fell. Unlocked, all of it shows; free users see the
/// first two lines. Works for a fresh take and for one opened from the wall (old takes have no words).
@MainActor
struct MarkedUpView: View {
    let spoken: TakeWords?
    let number: Int
    let date: Date

    @EnvironmentObject private var entitlements: Entitlements
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme
    @State private var showPaywall = false

    private var palette: Palette { Theme.palette(for: colorScheme) }

    var body: some View {
        let take = Markup.mark(spoken?.words ?? [])
        return NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    HStack {
                        Text(LabelText.number(number)).capsLabel(bold: true, color: palette.text)
                        Spacer()
                        Text(LabelText.longDate(date)).capsLabel(bold: true, color: palette.text)
                    }
                    Text("Your words, marked up")
                        .displayFont(.title)
                        .foregroundStyle(palette.text)
                        .accessibilityAddTraits(.isHeader)
                    if take.isEmpty {
                        Text(explanation)
                            .font(Theme.body(17))
                            .lineSpacing(4)
                            .foregroundStyle(palette.soft)
                            .themeCard()
                    } else {
                        marked(take)
                    }
                }
                .padding(20)
            }
            .pageBackground()
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } }
            }
        }
        .sheet(isPresented: $showPaywall) { PaywallView(config: AppConfig.paywall) }
    }

    /// Why there is nothing to mark up.
    private var explanation: String {
        guard let spoken else {
            return "This take was pressed before the app kept your words, so there is nothing to mark up. Every new take has it."
        }
        if let note = spoken.note {
            return "There are no words for this take. \(note) Your print and the scores that don't need words are not affected."
        }
        return "No words were recognised in this take. A quieter room, and holding the phone about a hand's length away, usually help."
    }

    @ViewBuilder
    private func marked(_ take: MarkedTake) -> some View {
        let isPro = entitlements.isPro
        MarkupCounts(take: take, locked: !isPro, palette: palette)
        MarkupLegend(palette: palette, showsTiming: take.hasTiming)
        Rule(color: palette.hairline, thickness: 1)
        Text(MarkupText.build(take, palette: palette))
            .font(Theme.body(MarkupText.size))
            .lineSpacing(9)
            .lineLimit(isPro ? nil : 2)
            .frame(maxWidth: .infinity, alignment: .leading)
        if !isPro { lockedPanel }
        if !take.hasTiming {
            Text("This iPhone gave no word timing for this take, so rushed stretches and pauses can't be marked. Filler words are.")
                .font(Theme.body(14, relativeTo: .footnote))
                .foregroundStyle(palette.muted)
        }
        Text("The words were written down on this iPhone by its own speech recognition. Some may be wrong, and a quiet \"um\" is often missed. Pauses here are gaps between recognised words, so their count can differ a little from the Steadiness score.")
            .font(Theme.body(14, relativeTo: .footnote))
            .lineSpacing(2)
            .foregroundStyle(palette.muted)
    }

    /// Free users stop after two lines.
    private var lockedPanel: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Locked").capsLabel(bold: true, color: palette.redText)
            Text("These are the first two lines. The rest of the take, marked up, and the three counts open with the one-time unlock.")
                .font(Theme.body(17))
                .foregroundStyle(palette.text)
            Button("Unlock everything") { showPaywall = true }
                .buttonStyle(.voiceQuiet)
        }
        .themeCard()
    }
}
