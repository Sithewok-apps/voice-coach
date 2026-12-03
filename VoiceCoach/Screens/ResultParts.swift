import SwiftUI

/// The scores as a ruled table in label lettering: SCORE first, then each measured sub-score, three
/// to a row between 2 pt rules. A locked sub-score shows "—" and opens the paywall.
struct ScoreTable: View {
    let total: Int
    let scores: [Metric: Int]
    let visible: [Metric]
    let locked: [Metric]
    let palette: Palette
    let onLocked: () -> Void

    private struct Cell: Identifiable {
        let id: String
        let title: String
        let score: Int?
        let isLocked: Bool
    }

    private var rows: [[Cell]] {
        var cells = [Cell(id: "total", title: "Score", score: total, isLocked: false)]
        for metric in visible {
            cells.append(Cell(id: metric.rawValue, title: metric.title, score: scores[metric], isLocked: false))
        }
        for metric in locked {
            cells.append(Cell(id: metric.rawValue, title: metric.title, score: nil, isLocked: true))
        }
        var out: [[Cell]] = []
        var index = 0
        while index < cells.count {
            out.append(Array(cells[index..<min(index + 3, cells.count)]))
            index += 3
        }
        return out
    }

    var body: some View {
        let table = rows
        return VStack(spacing: 0) {
            Rule(color: palette.rule)
            ForEach(table.indices, id: \.self) { rowIndex in
                HStack(spacing: 0) {
                    ForEach(0..<3, id: \.self) { column in
                        if column > 0 {
                            Rectangle().fill(palette.rule).frame(width: 2)
                        }
                        if column < table[rowIndex].count {
                            cell(table[rowIndex][column], first: column == 0)
                        } else {
                            Color.clear.frame(maxWidth: .infinity)
                        }
                    }
                }
                .fixedSize(horizontal: false, vertical: true)
                Rule(color: palette.rule)
            }
        }
    }

    @ViewBuilder
    private func cell(_ cell: Cell, first: Bool) -> some View {
        if cell.isLocked {
            Button(action: onLocked) {
                face(cell, first: first)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("\(cell.title), locked")
            .accessibilityHint("Opens the unlock page")
        } else {
            face(cell, first: first)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(cell.score.map { "\(cell.title) \($0) out of 100" } ?? cell.title)
        }
    }

    private func face(_ cell: Cell, first: Bool) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(cell.title)
                .capsLabel(size: 10, tracking: 1.5, color: palette.muted)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(cell.score.map { String($0) } ?? "—")
                .font(Theme.display(24, relativeTo: .title2))
                .foregroundStyle(cell.isLocked ? palette.muted : palette.text)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
        }
        .padding(.vertical, 12)
        .padding(.leading, first ? 0 : 12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
    }
}

/// Everything under the buttons on the result: the way to the unlock page, what each visible score means,
/// any note about skipped scores, and the tips.
struct ResultNotes: View {
    let analysis: Analysis
    let voiceType: VoiceType
    let visible: [Metric]
    let locked: [Metric]
    let tips: [CoachTip]
    /// The type's own tip opens with the purchase.
    let showsGrowthTip: Bool
    let palette: Palette
    let onUnlock: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            if !locked.isEmpty {
                Button("Unlock every score and tip", action: onUnlock)
                    .buttonStyle(.voiceQuiet)
            }
            VStack(alignment: .leading, spacing: 6) {
                ForEach(visible) { metric in
                    Text("\(metric.title): \(metric.blurb)")
                        .font(Theme.body(14, relativeTo: .footnote))
                        .foregroundStyle(palette.muted)
                }
            }
            if let note = analysis.skipNote {
                Text(note)
                    .font(Theme.body(14, relativeTo: .footnote))
                    .foregroundStyle(palette.muted)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            if !tips.isEmpty || showsGrowthTip {
                Text("Tips")
                    .displayFont(.title3)
                    .foregroundStyle(palette.text)
                    .accessibilityAddTraits(.isHeader)
                if showsGrowthTip {
                    tip(title: "For \(voiceType.name)", text: voiceType.growthTip)
                }
                ForEach(tips) { item in
                    tip(title: item.metric.title, text: item.text)
                }
            }
        }
    }

    private func tip(title: String, text: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).capsLabel(size: 11, tracking: 1.5, color: palette.muted)
            Text(text)
                .font(Theme.body(17))
                .foregroundStyle(palette.text)
        }
        .themeCard()
    }
}
