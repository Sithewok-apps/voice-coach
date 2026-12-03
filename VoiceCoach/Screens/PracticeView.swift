import SwiftUI

/// The practice tab: the streak, today's session and the lessons. "For you" follows the latest
/// take (unlocked by the purchase); "Foundations" is the 21-day plan. Settings is behind the link
/// at the top.
@MainActor
struct PracticeView: View {
    enum Mode: String, CaseIterable, Identifiable {
        case forYou = "For you"
        case foundations = "Foundations"
        var id: String { rawValue }
    }

    @EnvironmentObject private var entitlements: Entitlements
    @EnvironmentObject private var streak: Streak
    @EnvironmentObject private var progress: PlanProgress
    @EnvironmentObject private var history: HistoryStore
    @State private var showPaywall = false
    @State private var activeDrill: Drill?
    /// Nil until the user chooses: unlocked starts on "For you", free on "Foundations".
    @State private var picked: Mode?

    private var mode: Mode { picked ?? (entitlements.isPro ? .forYou : .foundations) }
    private var foundationsDay: PlanDay? { Plan.day(progress.todayNumber()) }
    /// Today's session built on the latest take. Nil when there is no take yet.
    private var adaptive: AdaptiveSession? { AdaptivePlan.session(entries: history.entries) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    header
                    SquareSwitch(options: Mode.allCases, title: { $0.rawValue }, selection: Binding(get: { mode }, set: { picked = $0 }))
                        .accessibilityElement(children: .contain)
                        .accessibilityLabel("Which practice")
                    streakCard
                    switch mode {
                    case .forYou: forYou
                    case .foundations: foundations
                    }
                    // With the purchase, the lessons point at one about the latest take's weakest score.
                    LessonsSection(focus: entitlements.isPro ? adaptive?.focus : nil) { showPaywall = true }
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

    /// Marks the drill done in the session it belongs to. Only Foundations days move the plan on.
    private func finish(_ drill: Drill) {
        if let session = adaptive, session.day.drills.contains(where: { $0.id == drill.id }) {
            progress.markDone(drill, in: session.day)
        } else if let day = foundationsDay {
            progress.markDone(drill, in: day)
        }
        streak.markToday()
    }

    /// The date and a link to Settings in label lettering, over a wide, heavy "Practice".
    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(LabelText.longDate(Date())).capsLabel()
                Spacer()
                NavigationLink {
                    SettingsView(paywall: AppConfig.paywall, extra: AnyView(RecordingsSettings()))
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

    private var streakCard: some View {
        let days = streak.current()
        let title: String = days == 1 ? "1 day streak" : "\(days) day streak"
        let note: String = streak.doneToday() ? "You've practised today. See you tomorrow." : "Record a take or finish a drill to keep your streak going."
        return PracticeCard {
            Text("Streak").capsLabel()
            Text(title).displayFont(.title3)
            Text(note)
                .foregroundStyle(Theme.soft)
            if streak.best > 1 {
                Text("Best: \(streak.best) days").capsLabel(size: 11, tracking: 2)
            }
        }
    }

    /// Practice that follows the latest take. Without a take it falls back to Foundations and says so.
    @ViewBuilder
    private var forYou: some View {
        if !entitlements.isPro {
            LockedCard(
                label: "For you · locked",
                title: "Practice that follows your last take",
                text: "Each day's session is chosen from the drill library to work on the weakest score of your latest take, and says why. Foundations day 1 is free."
            ) { showPaywall = true }
        } else if let session = adaptive {
            let done = session.day.drills.allSatisfy { progress.isDone($0) }
            SessionCard(
                label: "For you · today",
                day: session.day,
                reason: session.reason,
                footnote: done ? "Done for today. Tomorrow's session follows your latest take." : nil,
                isDone: { progress.isDone($0) },
                onOpen: { activeDrill = $0 }
            )
        } else if let day = foundationsDay {
            SessionCard(
                label: "Foundations · day \(day.number) of \(Plan.days.count)",
                day: day,
                reason: "No take to go on yet, so today follows Foundations. Record a take in the Studio and practice will follow it.",
                footnote: foundationsNote(day),
                isDone: { progress.isDone($0) },
                onOpen: { activeDrill = $0 }
            )
        }
    }

    /// The 21-day plan, one day at a time. Day 1 is free.
    @ViewBuilder
    private var foundations: some View {
        if let day = foundationsDay {
            if day.number > Plan.freeDays && !entitlements.isPro {
                LockedCard(
                    label: "Foundations · day \(day.number) of \(Plan.days.count)",
                    title: day.title,
                    text: "Day 1 is free. The rest of the 21-day Foundations plan opens with the one-time unlock."
                ) { showPaywall = true }
            } else {
                SessionCard(
                    label: "Foundations · day \(day.number) of \(Plan.days.count)",
                    day: day,
                    footnote: foundationsNote(day),
                    isDone: { progress.isDone($0) },
                    onOpen: { activeDrill = $0 }
                )
            }
        }
    }

    private func foundationsNote(_ day: PlanDay) -> String? {
        if progress.finishedPlan { return "You've finished all 21 days. You can repeat any drill here." }
        if progress.isComplete(day) { return "Done for today. The next day opens tomorrow." }
        return nil
    }
}
