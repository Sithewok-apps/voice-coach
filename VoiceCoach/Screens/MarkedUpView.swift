import SwiftUI

/// "Your words, marked up": what was said in one take, with filler words highlighted, rushed
/// stretches underlined and pauses shown where they fell. Works for a fresh take and for one opened from the wall (old takes have no words).
@MainActor
struct MarkedUpView: View {
    let spoken: TakeWords?
    let number: Int
    let date: Date
    /// The text that was read aloud. With it, the marks can be shown over the script itself.
    var script: String? = nil
    /// The take's id, to play a few seconds of its recording when a mark is tapped. Nil, or a take
    /// whose recording is gone, and the marks are plain.
    var takeID: UUID? = nil

    @Environment(\.dismiss) private var dismiss
    @State private var view: Layer = .script
    @StateObject private var player = TakePlayer()
    /// The recording is on this iPhone. A fresh take's audio is still being saved for a moment.
    @State private var hasAudio = false

    enum Layer: String, CaseIterable {
        case script = "Your script"
        case heard = "What was heard"
    }

    private var palette: Palette { Theme.nerve }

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
            .stageBackground()
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } }
            }
            .environment(\.openURL, OpenURLAction { url in
                guard let span = MarkClip.span(of: url) else { return .discarded }
                if let takeID { player.playClip(takeID, from: span.from, to: span.to) }
                return .handled
            })
            .task { await lookForAudio() }
            .onDisappear { player.stop() }
        }
    }

    /// Waits up to a few seconds for a fresh take's recording to finish saving.
    private func lookForAudio() async {
        guard let takeID else { return }
        for _ in 0..<20 {
            if TakeAudio.exists(takeID) { hasAudio = true; return }
            try? await Task.sleep(nanoseconds: 250_000_000)
        }
    }

    /// Marks can be tapped to play when the take has timing and its recording is here.
    private func playable(_ take: MarkedTake) -> Bool {
        hasAudio && take.hasTiming
    }

    /// Why there is nothing to mark up.
    private var explanation: String {
        guard let spoken else {
            return "This take was recorded before the app kept your words, so there is nothing to mark up. Every new take has it."
        }
        if let note = spoken.note {
            return "There are no words for this take. \(note) Your print and the scores that don't need words are not affected."
        }
        return "No words were recognised in this take. A quieter room, and holding the phone about a hand's length away, usually help."
    }

    @ViewBuilder
    private func marked(_ take: MarkedTake) -> some View {
        MarkupCounts(take: take, palette: palette)
        MarkupLegend(palette: palette, showsTiming: take.hasTiming)
        if playable(take) {
            // Both lines are about the same length, so the words below don't jump under the finger.
            Label(player.playing == nil ? "Tap a mark to hear those few seconds of your take." : "Playing those few seconds. Tap another mark to hear it.",
                  systemImage: player.playing == nil ? "speaker.wave.2" : "speaker.wave.3.fill")
                .font(Theme.body(14, relativeTo: .footnote))
                .foregroundStyle(palette.soft)
        }
        if let problem = player.problem {
            Text(problem)
                .font(Theme.body(14, relativeTo: .footnote))
                .foregroundStyle(Theme.warning)
        }
        if let script, !script.isEmpty {
            PillSwitch(options: Layer.allCases, title: { $0.rawValue }, selection: $view)
                .accessibilityElement(children: .contain)
                .accessibilityLabel("Show the marks on")
        }
        Rule(color: palette.hairline, thickness: 1)
        if let script, !script.isEmpty, view == .script {
            let laid = ScriptMarks.align(script: script, take: take)
            Text("\(laid.heard) of \(laid.total) words heard. Crossed-out words were not heard: skipped, or missed by the phone. Green pauses are good ones.")
                .font(Theme.body(14, relativeTo: .footnote))
                .foregroundStyle(palette.soft)
            Text(laid.text(palette: palette, playable: playable(take)))
                .font(Theme.body(MarkupText.size))
                .lineSpacing(9)
                .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            Text(MarkupText.build(take, palette: palette, playable: playable(take)))
                .font(Theme.body(MarkupText.size))
                .lineSpacing(9)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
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
}
