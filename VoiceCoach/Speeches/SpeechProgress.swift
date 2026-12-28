import SwiftUI

/// Progress on one speech: the first take against the latest (score, ums, steadiness, time), the
/// best score so far, and every take's score as a small bar row. Takes are oldest first.
struct SpeechProgress {
    struct Row: Identifiable {
        enum Trend { case better, worse, same, none }
        let id: String
        let title: String
        let first: String
        let latest: String
        let trend: Trend
    }

    let rows: [Row]
    let best: (score: Int, take: Int)?
    let scores: [Int]

    init(takes: [HistoryEntry], target: Double?) {
        scores = takes.map(\.total)
        if let top = scores.max(), let at = scores.lastIndex(of: top) { best = (top, at + 1) } else { best = nil }
        guard let first = takes.first, let latest = takes.last, takes.count >= 2 else {
            rows = []
            return
        }
        var rows: [Row] = []
        rows.append(Self.row("score", "Score", first.total, latest.total, higherIsBetter: true))
        if let a = first.take?.measures.fillerCount, let b = latest.take?.measures.fillerCount {
            rows.append(Self.row("ums", "Ums", a, b, higherIsBetter: false))
        }
        if let a = first.scores[Metric.steadiness.rawValue], let b = latest.scores[Metric.steadiness.rawValue] {
            rows.append(Self.row("steadiness", "Steadiness", a, b, higherIsBetter: true, suffix: "/100"))
        }
        let trend: Row.Trend
        if let target {
            // Closer to the target is better; within a few seconds counts as no change.
            let before = abs(first.duration - target)
            let now = abs(latest.duration - target)
            trend = abs(before - now) < 3 ? .same : (now < before ? .better : .worse)
        } else {
            trend = .none
        }
        rows.append(Row(id: "time", title: target == nil ? "Time" : "Time (target \(TargetTime.clock(target!)))",
                        first: TargetTime.clock(first.duration), latest: TargetTime.clock(latest.duration), trend: trend))
        self.rows = rows
    }

    private static func row(_ id: String, _ title: String, _ a: Int, _ b: Int, higherIsBetter: Bool, suffix: String = "") -> Row {
        let trend: Row.Trend = a == b ? .same : ((b > a) == higherIsBetter ? .better : .worse)
        return Row(id: id, title: title, first: "\(a)\(suffix)", latest: "\(b)\(suffix)", trend: trend)
    }
}

/// The card on a speech's page once it has two or more takes.
struct SpeechProgressCard: View {
    let progress: SpeechProgress
    let count: Int
    let palette: Palette

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Your progress").capsLabel(bold: true, color: palette.soft)
            Text("\(count) takes so far" + (progress.best.map { " · best score \($0.score) on take \($0.take)" } ?? ""))
                .font(Theme.body(17, semibold: true))
                .foregroundStyle(palette.text)
            bars
            Grid(alignment: .leading, horizontalSpacing: 12, verticalSpacing: 8) {
                GridRow {
                    Text("")
                    Text("Take 1").capsLabel(size: 10, tracking: 1.5, color: palette.muted)
                    Text("Take \(count)").capsLabel(size: 10, tracking: 1.5, color: palette.muted)
                    Text("")
                }
                ForEach(progress.rows) { row in
                    GridRow {
                        Text(row.title)
                            .font(Theme.body(15))
                            .foregroundStyle(palette.soft)
                            .fixedSize(horizontal: false, vertical: true)
                        Text(row.first)
                            .font(Theme.body(15))
                            .foregroundStyle(palette.muted)
                        Text(row.latest)
                            .font(Theme.body(15, semibold: true))
                            .foregroundStyle(palette.text)
                        trend(row.trend)
                    }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("\(row.title): take 1 \(row.first), latest \(row.latest)\(spoken(row.trend))")
                }
            }
            Text("Every take is in the Gallery.")
                .font(Theme.body(13, relativeTo: .footnote))
                .foregroundStyle(palette.muted)
        }
        .themeCard()
    }

    /// Every take's score, oldest on the left, the best one in full colour. The last 20 at most.
    /// Their heights compare the takes with each other, not with 100.
    private var bars: some View {
        let shown = Array(progress.scores.suffix(20))
        let best = shown.max() ?? 0
        // Only the take named as best is lit, and only if it is among the bars shown.
        let firstShown = progress.scores.count - shown.count
        let lit = progress.best.map { $0.take - 1 - firstShown }
        // Heights run from the lowest score shown to the highest, so small gains are visible.
        let low = max(0, (shown.min() ?? 0) - 10)
        let span = CGFloat(max(best - low, 1))
        return HStack(alignment: .bottom, spacing: 4) {
            ForEach(Array(shown.enumerated()), id: \.offset) { index, score in
                RoundedRectangle(cornerRadius: 3, style: .continuous)
                    .fill(index == lit ? Theme.accent : palette.soft.opacity(0.35))
                    .frame(height: max(6, 48 * CGFloat(score - low) / span))
                    .frame(maxWidth: 18)
            }
        }
        .frame(height: 48, alignment: .bottom)
        .accessibilityHidden(true)
    }

    @ViewBuilder
    private func trend(_ trend: SpeechProgress.Row.Trend) -> some View {
        switch trend {
        case .better: Image(systemName: "arrow.up.right").foregroundStyle(Theme.good)
        case .worse: Image(systemName: "arrow.down.right").foregroundStyle(palette.pink)
        case .same: Image(systemName: "equal").foregroundStyle(palette.muted)
        case .none: Text("")
        }
    }

    private func spoken(_ trend: SpeechProgress.Row.Trend) -> String {
        switch trend {
        case .better: return ", better"
        case .worse: return ", worse"
        case .same: return ", about the same"
        case .none: return ""
        }
    }
}
