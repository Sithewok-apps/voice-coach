import Combine
import Foundation

/// A local day streak: how many days in a row the user did the thing. Stored in UserDefaults.
@MainActor
final class Streak: ObservableObject {
    @Published private(set) var count = 0
    @Published private(set) var best = 0
    @Published private(set) var lastDay: Date?

    private let key: String
    private let defaults: UserDefaults
    private let calendar: Calendar
    private var cancellables = Set<AnyCancellable>()

    init(key: String = "streak", defaults: UserDefaults = AppFolders.defaults, calendar: Calendar = .autoupdatingCurrent) {
        self.key = key
        self.defaults = defaults
        self.calendar = calendar
        load()
        // Started before the phone's first unlock: nothing could be read yet.
        if lastDay == nil, !SavedData.isReadable {
            SavedData.mayBeReadable
                .sink { [weak self] in if self?.lastDay == nil { self?.load() } }
                .store(in: &cancellables)
        }
    }

    private func load() {
        count = defaults.integer(forKey: key + ".count")
        best = defaults.integer(forKey: key + ".best")
        if let stamp = defaults.object(forKey: key + ".last") as? Double {
            lastDay = Date(timeIntervalSinceReferenceDate: stamp)
        } else {
            lastDay = nil
        }
    }

    /// Whole days from the last counted day to `now`: 0 is today, 1 is yesterday. Nil if nothing is counted yet.
    private func daysSinceLast(_ now: Date) -> Int? {
        guard let lastDay else { return nil }
        let from = calendar.startOfDay(for: lastDay)
        let to = calendar.startOfDay(for: now)
        return calendar.dateComponents([.day], from: from, to: to).day
    }

    /// The streak as of `now`: it drops to 0 once a full day has been missed.
    func current(now: Date = Date()) -> Int {
        guard let days = daysSinceLast(now), days >= 0, days <= 1 else { return 0 }
        return count
    }

    func doneToday(now: Date = Date()) -> Bool {
        daysSinceLast(now) == 0
    }

    /// Call when the user finishes today's activity. Calling it again on the same day changes nothing.
    func markToday(now: Date = Date()) {
        let days = daysSinceLast(now)
        // Already counted, or the clock is a day behind (or a time zone was crossed): keep it as it is.
        if days == 0 || days == -1 { return }
        // Further ahead than that, the last day was marked with a wrong clock: keep the count and
        // carry on from today.
        if let days, days < -1 {
            count = max(count, 1)
        } else {
            count = (days == 1) ? count + 1 : 1
        }
        best = max(best, count)
        lastDay = now
        defaults.set(count, forKey: key + ".count")
        defaults.set(best, forKey: key + ".best")
        defaults.set(now.timeIntervalSinceReferenceDate, forKey: key + ".last")
    }
}
