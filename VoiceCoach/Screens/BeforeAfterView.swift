import SwiftUI

/// Which two takes "Before and after" compares, and how a change is written.
enum BeforeAfter {
    /// The first take and the latest one, once they are on different days. Nil until then.
    static func pair(_ entries: [HistoryEntry], calendar: Calendar = .autoupdatingCurrent) -> (first: HistoryEntry, latest: HistoryEntry)? {
        guard entries.count >= 2, let first = entries.first, let latest = entries.last,
              !calendar.isDate(first.date, inSameDayAs: latest.date) else { return nil }
        return (first, latest)
    }

    /// "+12", "−3", "0", or "—" when either score is missing.
    static func change(_ before: Int?, _ after: Int?) -> String {
        guard let before, let after else { return "—" }
        let difference = after - before
        if difference == 0 { return "0" }
        return (difference > 0 ? "+" : "−") + String(abs(difference))
    }

    /// "23 days apart", counting calendar days.
    static func apart(_ first: Date, _ latest: Date, calendar: Calendar = .autoupdatingCurrent) -> String {
        let days = calendar.dateComponents([.day], from: calendar.startOfDay(for: first), to: calendar.startOfDay(for: latest)).day ?? 0
        return days == 1 ? "1 day apart" : "\(max(days, 0)) days apart"
    }
}

/// "Before and after": the first take against the latest. Two prints side by side, the change in
/// each score as a plain number, and a play button for each recording that is still on the phone.
@MainActor
struct BeforeAfterView: View {
    @EnvironmentObject private var history: HistoryStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var player = TakePlayer()
    /// The takes whose recording is on this iPhone, checked when the screen opens.
    @State private var kept: Set<UUID> = []

    private var palette: Palette { Theme.palette(for: colorScheme) }

    var body: some View {
        NavigationStack {
            ScrollView {
                if let pair = BeforeAfter.pair(history.entries) {
                    comparison(pair.first, pair.latest)
                        .padding(20)
                } else {
                    Text("Before and after opens once you have takes on two different days.")
                        .font(Theme.body(17))
                        .foregroundStyle(palette.soft)
                        .padding(24)
                }
            }
            .pageBackground()
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } }
            }
        }
        .onAppear { check() }
        .onDisappear { player.stop() }
        .onChange(of: scenePhase) {
            if scenePhase != .active { player.stop() }
        }
    }

    private func check() {
        var found: Set<UUID> = []
        if let pair = BeforeAfter.pair(history.entries) {
            for entry in [pair.first, pair.latest] where TakeAudio.exists(entry.id) { found.insert(entry.id) }
        }
        kept = found
    }

    private func comparison(_ first: HistoryEntry, _ latest: HistoryEntry) -> some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack {
                Text("Before and after").capsLabel(color: palette.muted)
                Spacer()
                Text(BeforeAfter.apart(first.date, latest.date)).capsLabel(color: palette.muted)
            }
            Text("First take against latest")
                .displayFont(.title)
                .foregroundStyle(palette.text)
                .accessibilityAddTraits(.isHeader)
            HStack(alignment: .top, spacing: 14) {
                column("First take", first)
                column("Latest take", latest)
            }
            if let problem = player.problem {
                Text(problem)
                    .font(Theme.body(14, relativeTo: .footnote))
                    .foregroundStyle(palette.redText)
            }
            ChangeTable(first: first, latest: latest, palette: palette)
            Text("Scores are estimates measured on this iPhone. A different text, room or distance from the microphone moves them, so read each change as a rough guide. Recordings stay on this iPhone; you can delete them in Settings.")
                .font(Theme.body(14, relativeTo: .footnote))
                .lineSpacing(2)
                .foregroundStyle(palette.muted)
        }
    }

    /// One side: its label, the print as it hangs on the wall, and its play button.
    private func column(_ title: String, _ entry: HistoryEntry) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title).capsLabel(bold: true, color: palette.text)
            PrintCard(entry: entry, number: history.number(of: entry), onDarkWall: palette.isNight)
            if kept.contains(entry.id) {
                let isPlaying = player.playing == entry.id
                Button {
                    player.toggle(entry.id)
                    if player.problem != nil { check() }
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: isPlaying ? "stop.fill" : "play.fill")
                        Text(isPlaying ? "Stop" : "Play")
                    }
                }
                .buttonStyle(.voiceQuiet)
                .accessibilityLabel(isPlaying ? "Stop the \(title.lowercased())" : "Play the \(title.lowercased())")
            } else {
                Text("No recording is kept for this take. Its print and scores are.")
                    .font(Theme.body(14, relativeTo: .footnote))
                    .foregroundStyle(palette.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// The score and each sub-score, first take → latest, with the change as a plain number.
struct ChangeTable: View {
    let first: HistoryEntry
    let latest: HistoryEntry
    let palette: Palette

    private struct Line: Identifiable {
        let id: String
        let title: String
        let before: Int?
        let after: Int?
    }

    private var lines: [Line] {
        var out = [Line(id: "total", title: "Score", before: first.total, after: latest.total)]
        for metric in Metric.allCases {
            let before = first.score(metric)
            let after = latest.score(metric)
            if before != nil || after != nil {
                out.append(Line(id: metric.rawValue, title: metric.title, before: before, after: after))
            }
        }
        return out
    }

    var body: some View {
        VStack(spacing: 0) {
            Rule(color: palette.rule)
            ForEach(lines) { line in
                row(line)
                Rule(color: line.id == "total" ? palette.rule : palette.hairline, thickness: line.id == "total" ? 2 : 1)
            }
        }
    }

    private func number(_ value: Int?) -> String {
        value.map { String($0) } ?? "—"
    }

    private func row(_ line: Line) -> some View {
        let change = BeforeAfter.change(line.before, line.after)
        return HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(line.title)
                .capsLabel(size: 11, tracking: 1.5, color: palette.muted)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Spacer(minLength: 4)
            Text("\(number(line.before)) → \(number(line.after))")
                .font(Theme.label(14, relativeTo: .subheadline, bold: true))
                .foregroundStyle(palette.text)
            Text(change)
                .font(Theme.display(18, relativeTo: .title3))
                .foregroundStyle(palette.text)
                .frame(minWidth: 64, alignment: .trailing)
        }
        .padding(.vertical, 11)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spoken(line, change: change))
    }

    private func spoken(_ line: Line, change: String) -> String {
        guard let before = line.before, let after = line.after else { return "\(line.title): not measured in both takes" }
        let difference = after - before
        let moved: String = difference == 0 ? "no change" : (difference > 0 ? "up \(difference)" : "down \(-difference)")
        return "\(line.title): \(before) then \(after), \(moved)"
    }
}
