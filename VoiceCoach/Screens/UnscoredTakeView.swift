import SwiftUI

/// A take that couldn't be scored but was recorded.
struct UnscoredTake: Identifiable {
    let id: UUID
}

/// Plays back a take that got no score, so a rehearsal isn't lost with it.
struct UnscoredTakeView: View {
    let id: UUID

    @StateObject private var player = TakePlayer()
    @Environment(\.dismiss) private var dismiss

    private var palette: Palette { Theme.nerve }

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 18) {
                Text("Your recording")
                    .font(Theme.display(30, relativeTo: .largeTitle))
                    .foregroundStyle(palette.text)
                    .accessibilityAddTraits(.isHeader)
                Text("This take got no score, but you can still listen to it. It is deleted when you record again or close this take.")
                    .font(Theme.body(16))
                    .foregroundStyle(palette.soft)
                    .fixedSize(horizontal: false, vertical: true)
                Button {
                    player.toggle(id)
                } label: {
                    Label(player.playing == id ? "Stop" : "Play", systemImage: player.playing == id ? "stop.fill" : "play.fill")
                }
                .buttonStyle(.voicePrimary)
                if let problem = player.problem {
                    Text(problem)
                        .font(Theme.body(14, relativeTo: .footnote))
                        .foregroundStyle(palette.muted)
                }
                Spacer(minLength: 0)
            }
            .padding(24)
            .frame(maxWidth: .infinity, alignment: .leading)
            .stageBackground()
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
            }
        }
        .presentationDetents([.medium])
        .onDisappear { player.stop() }
    }
}
