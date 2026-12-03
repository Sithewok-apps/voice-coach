import SwiftUI

enum ScoreStyle {
    /// One colour scale for every score bar, so a number always looks the same.
    static func color(for score: Int) -> Color {
        if score >= 80 { return Theme.good }
        if score >= 60 { return Theme.fair }
        return Theme.warning
    }
}

/// A sub-score with its bar, or a locked row when `score` is nil. Used by the drills.
struct SubScoreRow: View {
    let metric: Metric
    let score: Int?

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                Text(metric.title).capsLabel(bold: true, color: Theme.ink)
                Spacer()
                if let score {
                    Text("\(score)").displayFont(.title3).foregroundStyle(Theme.ink)
                } else {
                    Text("—").displayFont(.title3).foregroundStyle(Theme.muted)
                }
            }
            if let score {
                GeometryReader { geometry in
                    ZStack(alignment: .leading) {
                        Rectangle().fill(Theme.line)
                        Rectangle()
                            .fill(ScoreStyle.color(for: score))
                            .frame(width: geometry.size.width * CGFloat(min(max(score, 0), 100)) / 100)
                    }
                }
                .frame(height: 6)
            }
            Text(metric.blurb).font(Theme.body(13, relativeTo: .footnote)).foregroundStyle(Theme.muted)
        }
        .accessibilityElement(children: .combine)
    }
}
