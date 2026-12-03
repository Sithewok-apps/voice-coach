import SwiftUI

/// The Prints tab: every take as a print on the wall, newest first. The wall opens with the
/// purchase; free users see their latest print.
@MainActor
struct PrintsView: View {
    @EnvironmentObject private var entitlements: Entitlements
    @EnvironmentObject private var history: HistoryStore
    @EnvironmentObject private var router: Router
    @State private var showPaywall = false
    @State private var opened: HistoryEntry?
    @State private var showBeforeAfter = false

    static let shownAtMost = 30

    private var palette: Palette { Theme.nerve }
    /// Newest first, capped so the wall stays quick to draw.
    private var recent: [HistoryEntry] { Array(history.entries.suffix(Self.shownAtMost).reversed()) }

    private var countLine: String {
        history.entries.count == 1 ? "1 take" : "\(history.entries.count) takes"
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                HStack {
                    Text("Your prints").capsLabel(color: palette.muted)
                    Spacer()
                    if !history.entries.isEmpty { Text(countLine).capsLabel(color: palette.muted) }
                }
                .padding(.top, 18)
                if history.entries.isEmpty {
                    empty
                } else if entitlements.isPro {
                    headline
                    beforeAfterButton
                    wall(recent)
                    if history.entries.count > Self.shownAtMost {
                        Text("Showing the latest \(Self.shownAtMost)").capsLabel(size: 11, tracking: 2, color: palette.muted)
                    }
                } else {
                    lockedView
                }
                if history.saveFailed {
                    Text("Your latest take couldn't be saved to this iPhone's storage.")
                        .font(Theme.body(13, relativeTo: .footnote))
                        .foregroundStyle(Theme.warning)
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
        }
        .stageBackground()
        .sheet(isPresented: $showPaywall) { PaywallView(config: AppConfig.paywall) }
        .sheet(item: $opened) { entry in
            SavedResultView(entry: entry, number: history.number(of: entry))
        }
        .sheet(isPresented: $showBeforeAfter) { BeforeAfterView() }
    }

    /// The way in to "Before and after", once the first and the latest take are on different days.
    /// It is locked until the purchase: for free users the button opens the unlock page.
    @ViewBuilder
    private var beforeAfterButton: some View {
        if BeforeAfter.pair(history.entries) != nil {
            Button {
                if entitlements.isPro {
                    showBeforeAfter = true
                } else {
                    showPaywall = true
                }
            } label: {
                HStack(spacing: 6) {
                    Text("Before and after")
                    Image(systemName: "arrow.right")
                }
            }
            .buttonStyle(.voiceQuiet)
            .accessibilityHint(entitlements.isPro ? "Your first take against your latest" : "Locked. Opens the unlock page")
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

    private var lockedView: some View {
        VStack(alignment: .leading, spacing: 14) {
            if let latest = history.latest {
                wall([latest])
            }
            Text("You have \(history.entries.count) saved \(history.entries.count == 1 ? "take" : "takes"). The full wall of prints and Before and after open with the one-time unlock.")
                .font(Theme.body(17))
                .foregroundStyle(palette.soft)
            beforeAfterButton
            Button("Unlock everything") { showPaywall = true }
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
