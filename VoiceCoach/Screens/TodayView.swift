import SwiftUI

/// The home tab: streak, the Voice Score check and today's session from the 21-day plan.
@MainActor
struct TodayView: View {
    @EnvironmentObject private var entitlements: Entitlements
    @EnvironmentObject private var history: HistoryStore
    @EnvironmentObject private var streak: Streak
    @EnvironmentObject private var progress: PlanProgress
    @State private var showCheck = false
    @State private var showPaywall = false
    @State private var activeDrill: Drill?

    private var day: PlanDay? { Plan.day(progress.todayNumber()) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    header
                    streakCard
                    checkCard
                    if let day { sessionCard(day) }
                }
                .padding(20)
            }
            .glowBackground()
            // The header below stands in for the system title bar.
            .toolbar(.hidden, for: .navigationBar)
        }
        .fullScreenCover(isPresented: $showCheck) { CheckFlowView() }
        .sheet(isPresented: $showPaywall) { PaywallView(config: AppConfig.paywall) }
        .sheet(item: $activeDrill) { drill in
            DrillPlayerView(drill: drill) { finish(drill) }
        }
    }

    private func finish(_ drill: Drill) {
        guard let day else { return }
        progress.markDone(drill, in: day)
        streak.markToday()
    }

    /// The date in small caps over a wide, heavy "Today".
    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(Date().formatted(.dateTime.weekday(.wide).day().month(.abbreviated))).capsLabel()
            Text("Today")
                .displayFont(.largeTitle)
                .foregroundStyle(Theme.ink)
                .accessibilityAddTraits(.isHeader)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, 8)
        .padding(.bottom, 4)
    }

    private func card<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 12, content: content)
            .foregroundStyle(Theme.ink)
            .themeCard()
    }

    private var streakCard: some View {
        let days = streak.current()
        let title: String = days == 1 ? "1 day streak" : "\(days) day streak"
        let note: String = streak.doneToday() ? "You've practised today. See you tomorrow." : "Record a score or finish a drill to keep your streak going."
        return card {
            Label {
                Text(title).displayFont(.title3)
            } icon: {
                Image(systemName: "flame.fill").font(.title3).foregroundStyle(Theme.orange)
            }
            Text(note)
                .foregroundStyle(Theme.soft)
            if streak.best > 1 {
                Text("Best: \(streak.best) days").font(.footnote).foregroundStyle(Theme.muted)
            }
        }
    }

    private var checkCard: some View {
        card {
            Text("Voice Score").displayFont(.title3)
            if let latest = history.latest {
                Text("Last score: \(latest.total) out of 100").foregroundStyle(Theme.soft)
            } else {
                Text("Record 20 to 30 seconds and see your voiceprint.").foregroundStyle(Theme.soft)
            }
            Button {
                showCheck = true
            } label: {
                Label("Check my Voice Score", systemImage: "mic.fill")
            }
            .buttonStyle(.voicePrimary)
        }
    }

    private func sessionCard(_ day: PlanDay) -> some View {
        let locked = day.number > Plan.freeDays && !entitlements.isPro
        return card {
            Text("Day \(day.number) of \(Plan.days.count)").capsLabel()
            Text(day.title).displayFont(.title3)
            Text("\(day.drills.count) drills, about 5 minutes").foregroundStyle(Theme.soft)
            if locked {
                Text("Day 1 is free. The rest of the 21-day plan is part of Pro.")
                Button {
                    showPaywall = true
                } label: {
                    Label("See Pro options", systemImage: "lock.open")
                }
                .buttonStyle(.voiceQuiet)
            } else {
                ForEach(day.drills) { drill in drillRow(drill) }
                if progress.finishedPlan {
                    Text("You've finished all 21 days. Well done. You can repeat any drill here.").font(.footnote)
                } else if progress.isComplete(day) {
                    Text("Done for today. The next day opens tomorrow.").font(.footnote)
                }
            }
        }
    }

    private func drillRow(_ drill: Drill) -> some View {
        let length = "\(drill.seconds) seconds"
        let detail = drill.metric.map { length + " · " + $0.title } ?? length
        return Button {
            activeDrill = drill
        } label: {
            HStack(spacing: 12) {
                Image(systemName: progress.isDone(drill) ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(progress.isDone(drill) ? Theme.cyan : Theme.muted)
                VStack(alignment: .leading, spacing: 2) {
                    Text(drill.title).font(.body.weight(.medium))
                    Text(detail)
                        .font(.footnote)
                        .foregroundStyle(Theme.muted)
                }
                Spacer()
                Image(systemName: "chevron.right").font(.footnote).foregroundStyle(Theme.muted)
            }
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
