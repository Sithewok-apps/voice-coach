import SwiftUI

enum ScoreStyle {
    /// One colour scale for every score bar, so a number always looks the same.
    static func color(for score: Int) -> Color {
        if score >= 80 { return Theme.cyan }
        if score >= 60 { return Theme.orange }
        return Theme.pink
    }
}

/// A sub-score with its bar, or a locked row when `score` is nil. Used by the drills.
struct SubScoreRow: View {
    let metric: Metric
    let score: Int?

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Label(metric.title, systemImage: metric.symbol).font(.headline)
                Spacer()
                if let score {
                    Text("\(score)").displayFont(.headline).monospacedDigit()
                } else {
                    Image(systemName: "lock.fill").foregroundStyle(Theme.muted)
                }
            }
            .foregroundStyle(Theme.ink)
            if let score {
                GeometryReader { geometry in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Theme.line)
                        Capsule()
                            .fill(ScoreStyle.color(for: score))
                            .frame(width: geometry.size.width * CGFloat(min(max(score, 0), 100)) / 100)
                    }
                }
                .frame(height: 8)
            }
            Text(metric.blurb).font(.footnote).foregroundStyle(Theme.muted)
        }
        .accessibilityElement(children: .combine)
    }
}

/// A sub-score as a small bordered chip: the number in the metric's colour over its name in caps.
/// With a nil `score` it shows a lock instead (the result screen wraps that in a button to the paywall).
struct ScoreChip: View {
    let metric: Metric
    let score: Int?

    var body: some View {
        VStack(spacing: 6) {
            if let score {
                Text("\(score)")
                    .displayFont(.title2)
                    .foregroundStyle(Theme.color(for: metric))
            } else {
                Image(systemName: "lock.fill")
                    .font(.title3)
                    .foregroundStyle(Theme.muted)
            }
            Text(metric.title)
                .capsLabel(tracking: 1)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
        }
        .padding(.vertical, 14)
        .padding(.horizontal, 6)
        .frame(maxWidth: .infinity, minHeight: 76)
        .background(Theme.card.opacity(0.5), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(Theme.line, lineWidth: 1))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(score.map { "\(metric.title) \($0) out of 100" } ?? "\(metric.title), locked")
    }
}
