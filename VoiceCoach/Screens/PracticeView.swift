import SwiftUI

/// The practice tab: the streak, today's session from the 21-day plan, and the way to Settings.
@MainActor
struct PracticeView: View {
    @EnvironmentObject private var entitlements: Entitlements
    @EnvironmentObject private var streak: Streak
    @EnvironmentObject private var progress: PlanProgress
    @State private var showPaywall = false
    @State private var activeDrill: Drill?

    private var day: PlanDay? { Plan.day(progress.todayNumber()) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    header
                    streakCard
                    if let day { sessionCard(day) }
                }
                .padding(20)
            }
            .pageBackground()
            // The header below stands in for the system title bar.
            .toolbar(.hidden, for: .navigationBar)
        }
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

    /// The date and a link to Settings in label lettering, over a wide, heavy "Practice".
    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(LabelText.longDate(Date())).capsLabel()
                Spacer()
                NavigationLink {
                    SettingsView(paywall: AppConfig.paywall)
                        .navigationTitle("Settings")
                        .toolbar(.visible, for: .navigationBar)
                } label: {
                    Text("Settings")
                        .capsLabel(bold: true, color: Theme.ink)
                        .underline()
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                }
            }
            Text("Practice")
                .displayFont(.largeTitle)
                .foregroundStyle(Theme.ink)
                .accessibilityAddTraits(.isHeader)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.bottom, 4)
    }

    private func card<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 12, content: content)
            .font(Theme.body(17))
            .foregroundStyle(Theme.ink)
            .themeCard()
    }

    private var streakCard: some View {
        let days = streak.current()
        let title: String = days == 1 ? "1 day streak" : "\(days) day streak"
        let note: String = streak.doneToday() ? "You've practised today. See you tomorrow." : "Record a take or finish a drill to keep your streak going."
        return card {
            Text("Streak").capsLabel()
            Text(title).displayFont(.title3)
            Text(note)
                .foregroundStyle(Theme.soft)
            if streak.best > 1 {
                Text("Best: \(streak.best) days").capsLabel(size: 11, tracking: 2)
            }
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
                    Text("See Pro options")
                }
                .buttonStyle(.voiceQuiet)
            } else {
                ForEach(day.drills) { drill in drillRow(drill) }
                if progress.finishedPlan {
                    Text("You've finished all 21 days. You can repeat any drill here.").font(Theme.body(13, relativeTo: .footnote))
                } else if progress.isComplete(day) {
                    Text("Done for today. The next day opens tomorrow.").font(Theme.body(13, relativeTo: .footnote))
                }
            }
        }
    }

    private func drillRow(_ drill: Drill) -> some View {
        let length = "\(drill.seconds) seconds"
        let detail = drill.metric.map { length + " · " + $0.title } ?? length
        let done = progress.isDone(drill)
        return Button {
            activeDrill = drill
        } label: {
            HStack(spacing: 12) {
                Image(systemName: done ? "checkmark.square.fill" : "square")
                    .foregroundStyle(done ? Theme.good : Theme.muted)
                VStack(alignment: .leading, spacing: 3) {
                    Text(drill.title).font(Theme.body(17, semibold: true))
                    Text(detail).capsLabel(size: 11, tracking: 1.5)
                }
                Spacer()
                Image(systemName: "arrow.right").font(.footnote).foregroundStyle(Theme.muted)
            }
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
