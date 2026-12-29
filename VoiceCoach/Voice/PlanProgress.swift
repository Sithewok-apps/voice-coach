import Foundation

/// Which drills and days of the plan are done. Stored in UserDefaults.
/// The plan moves on one day at a time: finishing a day unlocks the next one tomorrow.
@MainActor
final class PlanProgress: ObservableObject {
    @Published private(set) var doneDrills: Set<String>
    @Published private(set) var completedDays: Int
    @Published private(set) var lastCompletedOn: Date?

    private let defaults: UserDefaults
    private let calendar: Calendar

    init(defaults: UserDefaults = AppFolders.defaults, calendar: Calendar = .autoupdatingCurrent) {
        self.defaults = defaults
        self.calendar = calendar
        doneDrills = Set(defaults.stringArray(forKey: "plan.doneDrills") ?? [])
        completedDays = defaults.integer(forKey: "plan.completedDays")
        if let stamp = defaults.object(forKey: "plan.lastCompletedOn") as? Double {
            lastCompletedOn = Date(timeIntervalSinceReferenceDate: stamp)
        } else {
            lastCompletedOn = nil
        }
    }

    var finishedPlan: Bool { completedDays >= Plan.days.count }

    /// The day number to show today.
    func todayNumber(now: Date = Date()) -> Int {
        let total = max(Plan.days.count, 1)
        if completedDays >= total { return total }
        if let lastCompletedOn, calendar.isDate(lastCompletedOn, inSameDayAs: now) {
            return max(completedDays, 1)
        }
        return completedDays + 1
    }

    func isDone(_ drill: Drill) -> Bool {
        doneDrills.contains(drill.id)
    }

    func isComplete(_ day: PlanDay) -> Bool {
        day.drills.allSatisfy { doneDrills.contains($0.id) }
    }

    /// Marks a drill as done. When that finishes the current day, the day counts as completed.
    func markDone(_ drill: Drill, in day: PlanDay, now: Date = Date()) {
        doneDrills.insert(drill.id)
        if day.number == completedDays + 1, isComplete(day) {
            completedDays += 1
            lastCompletedOn = now
            defaults.set(now.timeIntervalSinceReferenceDate, forKey: "plan.lastCompletedOn")
        }
        defaults.set(Array(doneDrills).sorted(), forKey: "plan.doneDrills")
        defaults.set(completedDays, forKey: "plan.completedDays")
    }
}
