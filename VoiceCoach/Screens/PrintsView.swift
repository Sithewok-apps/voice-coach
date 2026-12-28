import SwiftUI

/// The Gallery tab: a Prints | Trophies switch. Prints is every take as a print on the wall,
/// newest first; Trophies is the Rogues' Gallery, Hall of Shame and achievements.
@MainActor
struct PrintsView: View {
    @EnvironmentObject private var history: HistoryStore
    @EnvironmentObject private var router: Router
    @State private var opened: HistoryEntry?
    @State private var showBeforeAfter = false

    static let shownAtMost = 30

    private var palette: Palette { Theme.nerve }
    /// Newest first, capped so the wall stays quick to draw.
    private var recent: [HistoryEntry] { Array(history.entries.suffix(Self.shownAtMost).reversed()) }

    private var countLine: String {
        history.entries.count == 1 ? "1 take" : "\(history.entries.count) takes"
    }

    enum Section: String, CaseIterable { case prints = "Prints", trophies = "Trophies" }
    @State private var section: Section = .prints

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    HStack(spacing: 8) {
                        PillSwitch(options: Section.allCases, title: { $0.rawValue }, selection: $section)
                            .frame(maxWidth: .infinity)
                            .accessibilityElement(children: .contain)
                            .accessibilityLabel("Show")
                        SettingsGear()
                    }
                    .padding(.top, 6)
                    if section == .trophies {
                        TrophiesView(inline: true)
                    } else {
                        prints
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 24)
            }
            .stageBackground()
            .toolbar(.hidden, for: .navigationBar)
        }
        .sheet(item: $opened) { entry in
            SavedResultView(entry: entry, number: history.number(of: entry))
        }
        .sheet(isPresented: $showBeforeAfter) { BeforeAfterView() }
    }

    @ViewBuilder
    private var prints: some View {
        HStack(spacing: 8) {
            Text("Your prints").capsLabel(color: palette.muted)
            Spacer()
            if !history.entries.isEmpty { Text(countLine).capsLabel(color: palette.muted) }
        }
        if history.entries.isEmpty {
            empty
        } else {
            headline
            beforeAfterButton
            wall(recent)
            if history.entries.count > Self.shownAtMost {
                Text("Showing the latest \(Self.shownAtMost)").capsLabel(size: 11, tracking: 2, color: palette.muted)
            }
        }
        if history.saveFailed {
            Text("Your latest take couldn't be saved to this iPhone's storage.")
                .font(Theme.body(13, relativeTo: .footnote))
                .foregroundStyle(Theme.warning)
        }
    }

    /// The way in to "Before and after", once the first and the latest take are on different days.
    @ViewBuilder
    private var beforeAfterButton: some View {
        if BeforeAfter.pair(history.entries) != nil {
            Button {
                showBeforeAfter = true
            } label: {
                HStack(spacing: 6) {
                    Text("Before and after")
                    Image(systemName: "arrow.right")
                }
            }
            .buttonStyle(.voiceQuiet)
            .accessibilityHint("Your first take against your latest")
        }
    }

    /// Days practised and the change in score, when there is enough history to state them.
    @ViewBuilder
    private var headline: some View {
        let days = PrintsHeadline.days(history.entries)
        let change = PrintsHeadline.change(history.entries)
        if days != nil || change != nil {
            VStack(alignment: .leading, spacing: 2) {
                if let days {
                    Text(days)
                        .font(Theme.display(36, relativeTo: .largeTitle))
                        .foregroundStyle(palette.text)
                }
                if let change {
                    Text(change)
                        .font(Theme.display(36, relativeTo: .largeTitle, italic: true))
                        .foregroundStyle(Theme.gradient)
                }
            }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)
            .accessibilityHint("Days with a take, and your latest score against your first")
        }
    }

    /// The prints, two across. A tap opens the take.
    private func wall(_ entries: [HistoryEntry]) -> some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 14), GridItem(.flexible())], spacing: 16) {
            ForEach(entries) { entry in
                Button {
                    if entry.take != nil { opened = entry }
                } label: {
                    PrintCard(entry: entry, number: history.number(of: entry))
                }
                .buttonStyle(.plain)
                .disabled(entry.take == nil)
                .accessibilityHint(entry.take == nil ? "" : "Opens this take")
            }
        }
    }

    private var empty: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("No prints yet")
                .font(Theme.display(34, relativeTo: .largeTitle))
                .foregroundStyle(palette.text)
            Text("Record your first take on the Stage and its print will hang here.")
                .font(Theme.body(17))
                .foregroundStyle(palette.soft)
            Button("Go to the Stage") { router.tab = .stage }
                .buttonStyle(.voiceQuiet)
        }
    }

}

/// A saved take opened from the wall: its result, without the drawing animation.
@MainActor
struct SavedResultView: View {
    let entry: HistoryEntry
    let number: Int

    @EnvironmentObject private var router: Router
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Group {
                if let analysis = entry.analysis, let type = entry.voiceType {
                    ResultView(
                        analysis: analysis,
                        voiceType: type,
                        number: number,
                        date: entry.date,
                        animated: false,
                        extras: entry.extras,
                        script: Pieces.find(entry.piece).flatMap { piece in
                            // Only when the text is still the one the take was read from.
                            guard piece.kind == .read else { return nil }
                            guard let check = entry.extras?.script else { return piece.text }
                            return check == ScriptCheck.of(piece.text) ? piece.text : nil
                        },
                        takeID: entry.id,
                        onAgain: nil,
                        onPractise: {
                            dismiss()
                            router.tab = .practice
                        }
                    )
                } else {
                    Text("This take was saved before prints were kept.")
                        .font(Theme.body(17))
                        .foregroundStyle(Theme.soft)
                        .padding(24)
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } }
            }
        }
    }
}
