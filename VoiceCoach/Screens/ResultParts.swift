import SwiftUI

/// The scores as rounded cards: SCORE first, then each measured sub-score, three to a row.
struct ScoreTable: View {
    let total: Int
    let scores: [Metric: Int]
    let visible: [Metric]
    let palette: Palette

    private struct Cell: Identifiable {
        let id: String
        let title: String
        let score: Int?
    }

    private var rows: [[Cell]] {
        var cells = [Cell(id: "total", title: "Score", score: total)]
        for metric in visible {
            cells.append(Cell(id: metric.rawValue, title: metric.title, score: scores[metric]))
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
        return VStack(spacing: 10) {
            ForEach(table.indices, id: \.self) { rowIndex in
                HStack(spacing: 10) {
                    ForEach(0..<3, id: \.self) { column in
                        if column < table[rowIndex].count {
                            cell(table[rowIndex][column])
                        } else {
                            Color.clear.frame(maxWidth: .infinity)
                        }
                    }
                }
                .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func cell(_ cell: Cell) -> some View {
        face(cell)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(cell.score.map { "\(cell.title) \($0) out of 100" } ?? cell.title)
    }

    /// One rounded card: the mark out of 100 in the headline serif over its label, so "100" under
    /// FILLERS reads as a mark and not as a hundred ums. The total is in pink.
    private func face(_ cell: Cell) -> some View {
        let shape = RoundedRectangle(cornerRadius: 18, style: .continuous)
        let color = cell.id == "total" ? palette.pink : palette.text
        return VStack(spacing: 4) {
            Group {
                if let score = cell.score {
                    Text("\(score)").font(Theme.display(28, relativeTo: .title2))
                        + Text("/100").font(Theme.display(13, relativeTo: .caption)).foregroundColor(palette.muted)
                } else {
                    Text("—").font(Theme.display(28, relativeTo: .title2))
                }
            }
                .foregroundStyle(color)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            Text(cell.title)
                .capsLabel(size: 10, tracking: 1.5, color: palette.muted)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .padding(.vertical, 14)
        .padding(.horizontal, 6)
        .frame(maxWidth: .infinity)
        .background(palette.surface.opacity(0.85), in: shape)
        .overlay(shape.strokeBorder(palette.hairline, lineWidth: 1))
        .contentShape(shape)
    }
}

/// Everything under the buttons on the result: what each score means, any note about skipped
/// scores, and the tips.
struct ResultNotes: View {
    let analysis: Analysis
    let voiceType: VoiceType
    let visible: [Metric]
    let tips: [CoachTip]
    let palette: Palette

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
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
            Text("Tips")
                .displayFont(.title3)
                .foregroundStyle(palette.text)
                .accessibilityAddTraits(.isHeader)
            tip(title: "For \(voiceType.name)", text: voiceType.growthTip)
            ForEach(tips) { item in
                tip(title: item.metric.title, text: item.text)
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
