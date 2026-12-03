import Charts
import SwiftUI

/// Score history. The chart and the list are part of Pro. Free users see their latest score.
@MainActor
struct ProgressTab: View {
    @EnvironmentObject private var entitlements: Entitlements
    @EnvironmentObject private var history: HistoryStore
    @State private var showPaywall = false

    /// Newest first, capped so the list stays short.
    private var recent: [HistoryEntry] { Array(history.entries.suffix(30).reversed()) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    if history.entries.isEmpty {
                        ContentUnavailableView("No scores yet", systemImage: "chart.line.uptrend.xyaxis", description: Text("Record your first Voice Score on the Today tab."))
                    } else if entitlements.isPro {
                        chart
                        ForEach(recent) { entry in row(entry) }
                    } else {
                        lockedView
                    }
                    if history.saveFailed {
                        Text("Your latest score couldn't be saved to this iPhone's storage.")
                            .font(.footnote)
                            .foregroundStyle(Theme.coral)
                    }
                }
                .padding(20)
                .foregroundStyle(Theme.ink)
            }
            .background(Theme.background)
            .navigationTitle("Progress")
        }
        .sheet(isPresented: $showPaywall) { PaywallView(config: AppConfig.paywall) }
    }

    private var chart: some View {
        Chart(history.entries) { entry in
            LineMark(x: .value("Date", entry.date), y: .value("Score", entry.total))
                .foregroundStyle(Theme.pink)
            PointMark(x: .value("Date", entry.date), y: .value("Score", entry.total))
                .foregroundStyle(Theme.pink)
        }
        .chartYScale(domain: 0...100)
        .frame(height: 220)
    }

    private func row(_ entry: HistoryEntry) -> some View {
        var parts: [String] = []
        for metric in Metric.allCases {
            if let score = entry.score(metric) { parts.append("\(metric.title) \(score)") }
        }
        return HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 2) {
                Text(entry.date.formatted(date: .abbreviated, time: .shortened)).font(.subheadline.weight(.medium))
                Text(parts.joined(separator: " · ")).font(.footnote).foregroundStyle(Theme.muted)
            }
            Spacer()
            Text("\(entry.total)").displayFont(.title3).monospacedDigit()
        }
    }

    private var lockedView: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let latest = history.latest {
                Text("Latest score: \(latest.total) out of 100").displayFont(.title3)
            }
            Text("You have \(history.entries.count) saved \(history.entries.count == 1 ? "score" : "scores"). The progress chart and full history are part of Pro.")
                .foregroundStyle(Theme.soft)
            Button {
                showPaywall = true
            } label: {
                Label("See Pro options", systemImage: "lock.open")
            }
            .buttonStyle(.voiceQuiet)
        }
    }
}
