import SwiftUI

/// One sub-score line on the share card.
struct ScoreCardRow: Identifiable {
    let metric: Metric
    let score: Int

    var id: String { metric.rawValue }
}

/// The share card, laid out for exactly 1080 × 1920. Uses only plain shapes and text and no
/// environment objects, so `ImageRenderer` can draw it.
struct ScoreCardView: View {
    static let size = CGSize(width: 1080, height: 1920)

    let appName: String
    let total: Int
    /// The sub-scores to show, in display order.
    let rows: [ScoreCardRow]

    private let barWidth: CGFloat = 520

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(red: 0.39, green: 0.40, blue: 0.95), Color(red: 0.19, green: 0.18, blue: 0.51)],
                startPoint: .top,
                endPoint: .bottom
            )
            VStack(spacing: 70) {
                Text("My Voice Score")
                    .font(.system(size: 76, weight: .bold, design: .rounded))
                ZStack {
                    Circle().stroke(Color.white.opacity(0.25), lineWidth: 48)
                    Circle()
                        .trim(from: 0, to: CGFloat(min(max(total, 0), 100)) / 100)
                        .stroke(Color.white, style: StrokeStyle(lineWidth: 48, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                    VStack(spacing: 0) {
                        Text("\(total)").font(.system(size: 240, weight: .bold, design: .rounded))
                        Text("out of 100").font(.system(size: 44, weight: .medium, design: .rounded)).opacity(0.8)
                    }
                }
                .frame(width: 640, height: 640)
                VStack(alignment: .leading, spacing: 36) {
                    ForEach(rows) { row in
                        HStack(spacing: 28) {
                            Text(row.metric.title)
                                .font(.system(size: 44, weight: .semibold, design: .rounded))
                                .frame(width: 280, alignment: .leading)
                            ZStack(alignment: .leading) {
                                Capsule().fill(Color.white.opacity(0.25)).frame(width: barWidth, height: 26)
                                Capsule().fill(Color.white)
                                    .frame(width: max(26, barWidth * CGFloat(min(max(row.score, 0), 100)) / 100), height: 26)
                            }
                            Text("\(row.score)")
                                .font(.system(size: 44, weight: .bold, design: .rounded))
                                .frame(width: 90, alignment: .trailing)
                        }
                    }
                }
                Text(appName)
                    .font(.system(size: 48, weight: .semibold, design: .rounded))
                    .opacity(0.85)
            }
            .foregroundStyle(.white)
            .padding(60)
        }
        .frame(width: Self.size.width, height: Self.size.height)
    }
}
