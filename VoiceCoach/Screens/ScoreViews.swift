import SwiftUI

enum ScoreStyle {
    /// One colour scale for every score, so a number always looks the same.
    static func color(for score: Int) -> Color {
        if score >= 80 { return .green }
        if score >= 60 { return .orange }
        return .red
    }
}

/// The big ring with the score in the middle.
struct ScoreRing: View {
    let score: Int
    var lineWidth: CGFloat = 16
    var caption = "Voice Score"

    var body: some View {
        ZStack {
            Circle().stroke(Color.secondary.opacity(0.2), lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: CGFloat(min(max(score, 0), 100)) / 100)
                .stroke(ScoreStyle.color(for: score), style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
            VStack(spacing: 2) {
                Text("\(score)").font(.system(size: 64, weight: .bold, design: .rounded))
                Text(caption).font(.subheadline).foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(caption) \(score) out of 100")
    }
}

/// A sub-score with its bar, or a locked row when `score` is nil.
struct SubScoreRow: View {
    let metric: Metric
    let score: Int?

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Label(metric.title, systemImage: metric.symbol).font(.headline)
                Spacer()
                if let score {
                    Text("\(score)").font(.headline).monospacedDigit()
                } else {
                    Image(systemName: "lock.fill").foregroundStyle(.secondary)
                }
            }
            if let score {
                GeometryReader { geometry in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color.secondary.opacity(0.2))
                        Capsule()
                            .fill(ScoreStyle.color(for: score))
                            .frame(width: geometry.size.width * CGFloat(min(max(score, 0), 100)) / 100)
                    }
                }
                .frame(height: 8)
            }
            Text(metric.blurb).font(.footnote).foregroundStyle(.secondary)
        }
        .accessibilityElement(children: .combine)
    }
}

/// A row of bars that fill with the live microphone level (0...1).
struct LevelMeter: View {
    let level: Double
    private let bars = 24

    var body: some View {
        HStack(spacing: 4) {
            ForEach(0..<bars, id: \.self) { index in
                Capsule()
                    .fill(Double(index) < level * Double(bars) ? Color.accentColor : Color.secondary.opacity(0.25))
                    .frame(width: 6, height: 28)
            }
        }
        .animation(.linear(duration: 0.05), value: level)
        .accessibilityHidden(true)
    }
}
