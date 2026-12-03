import SwiftUI

/// The result of one Voice Score check: ring, sub-scores, tips and the share card.
/// Free users see the total and one sub-score. The rest is part of Pro.
@MainActor
struct ResultView: View {
    let analysis: Analysis
    let onAgain: () -> Void

    @EnvironmentObject private var entitlements: Entitlements
    @State private var showPaywall = false
    @State private var shared: SharedImage?
    @State private var shareFailed = false

    /// The sub-scores this user can see: all of them with Pro, otherwise the first one measured.
    private var visible: [Metric] {
        entitlements.isPro ? analysis.available : Array(analysis.available.prefix(1))
    }

    private var locked: [Metric] {
        analysis.available.filter { !visible.contains($0) }
    }

    private var tips: [CoachTip] {
        Tips.tips(for: analysis).filter { visible.contains($0.metric) }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                ScoreRing(score: analysis.total)
                    .frame(width: 220, height: 220)
                    .frame(maxWidth: .infinity)
                Text(Tips.headline(for: analysis))
                    .font(.title3.weight(.semibold))
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)

                ForEach(visible) { metric in
                    SubScoreRow(metric: metric, score: analysis.scores[metric])
                }
                if !locked.isEmpty { lockedSection }
                if let note = analysis.skipNote {
                    Label(note, systemImage: "info.circle")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                if !tips.isEmpty { tipsSection }

                Button {
                    share()
                } label: {
                    Label("Share my score", systemImage: "square.and.arrow.up").frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                Button("Record again", action: onAgain)
                    .frame(maxWidth: .infinity)
            }
            .padding()
        }
        .sheet(isPresented: $showPaywall) { PaywallView(config: AppConfig.paywall) }
        .sheet(item: $shared) { item in ShareSheet(items: [item.image]) }
        .alert("Couldn't make the share image", isPresented: $shareFailed) {
            Button("OK", role: .cancel) {}
        }
    }

    private var lockedSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            ForEach(locked) { metric in
                SubScoreRow(metric: metric, score: nil)
            }
            Button {
                showPaywall = true
            } label: {
                Label("See all your scores and tips with Pro", systemImage: "lock.open").frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
        }
    }

    private var tipsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Tips").font(.title3.bold())
            ForEach(tips) { tip in
                VStack(alignment: .leading, spacing: 4) {
                    Text(tip.metric.title).font(.subheadline.weight(.semibold))
                    Text(tip.text)
                }
                .padding()
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(uiColor: .secondarySystemBackground), in: RoundedRectangle(cornerRadius: 14))
            }
        }
    }

    private func share() {
        var rows: [ScoreCardRow] = []
        for metric in visible {
            if let score = analysis.scores[metric] { rows.append(ScoreCardRow(metric: metric, score: score)) }
        }
        let card = ScoreCardView(appName: AppConfig.appName, total: analysis.total, rows: rows)
        if let image = ShareCard.render(card, size: ScoreCardView.size) {
            shared = SharedImage(image: image)
        } else {
            shareFailed = true
        }
    }
}
