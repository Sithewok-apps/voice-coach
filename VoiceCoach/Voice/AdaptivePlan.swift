import Foundation

/// Today's session when practice follows the latest take.
struct AdaptiveSession {
    /// The sub-score the session works on: the weakest one in the latest take.
    let focus: Metric
    /// That sub-score in the latest take. Nil when the session follows the onboarding goal instead.
    let score: Int?
    /// One line that says why this session was chosen.
    let reason: String
    let day: PlanDay
}

/// Chooses the daily session from the drill library (`DrillKit`) to work on the weakest sub-score
/// of the most recent take. Pure: the same history and the same date always give the same session.
enum AdaptivePlan {
    /// Not a day of Foundations, so finishing this session does not move that plan on.
    static let dayNumber = 0
    /// At or above this, the lowest sub-score is not called a weak spot.
    static let strongFrom = 85
    /// The target for drills on the sub-score in focus: a little above the last take, within these bounds.
    static let targetRange = 60...85
    /// The target for the session's other recorded drills.
    static let sideTarget = 70

    /// Nil when there is no take yet (or its sub-scores were all skipped): use Foundations then.
    static func session(entries: [HistoryEntry], date: Date = Date(), calendar: Calendar = .autoupdatingCurrent) -> AdaptiveSession? {
        guard let latest = entries.last, let weakest = weakest(of: latest) else { return nil }
        let focusTarget = min(max(((weakest.score + 10) / 5) * 5, targetRange.lowerBound), targetRange.upperBound)
        return make(focus: weakest.metric, score: weakest.score, target: focusTarget,
                    reason: reason(weakest.metric, score: weakest.score), date: date, calendar: calendar)
    }

    /// Before the first take: a session on the goal picked in onboarding ("What would you most like
    /// to work on?"). Nil when no goal was picked.
    static func session(goal answer: String?, date: Date = Date(), calendar: Calendar = .autoupdatingCurrent) -> AdaptiveSession? {
        guard let focus = goal(from: answer) else { return nil }
        let line = "You said you'd like to work on \(focus.title.lowercased()), so your first session is about \(subject(for: focus)). After your first take, practice follows your voice."
        return make(focus: focus, score: nil, target: targetRange.lowerBound, reason: line, date: date, calendar: calendar)
    }

    /// The first goal picked in onboarding, as the sub-score it is about. The answer holds the
    /// option texts from `AppConfig.onboarding`; they are matched on a word each.
    static func goal(from answer: String?) -> Metric? {
        for choice in QuizQuestion.choices(in: answer) {
            let text = choice.lowercased()
            if text.contains("pace") { return .pace }
            if text.contains("um") { return .fillers }
            if text.contains("lively") { return .expression }
            if text.contains("clearly") { return .clarity }
        }
        return nil
    }

    private static func make(focus: Metric, score: Int?, target focusTarget: Int, reason: String, date: Date, calendar: Calendar) -> AdaptiveSession {
        // A different text each day, the same all day.
        let seed = calendar.ordinality(of: .day, in: .era, for: date) ?? 0
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        let stamp = (parts.year ?? 0) * 10_000 + (parts.month ?? 0) * 100 + (parts.day ?? 0)

        var drills: [Drill] = []
        for (index, drill) in library(for: focus, seed: seed).enumerated() {
            let target = drill.metric == focus ? focusTarget : sideTarget
            drills.append(drill.with(id: "foryou-\(stamp)-\(focus.rawValue)-\(index)", target: target))
        }
        let day = PlanDay(number: dayNumber, title: title(for: focus), drills: drills)
        return AdaptiveSession(focus: focus, score: score, reason: reason, day: day)
    }

    /// The lowest measured sub-score of a take that counts toward the total (so never Clarity, which is
    /// shown but not scored). Ties go to the first in the fixed order of `Metric`.
    static func weakest(of entry: HistoryEntry) -> (metric: Metric, score: Int)? {
        var found: (metric: Metric, score: Int)?
        for metric in Metric.allCases where Scoring.weight(metric) > 0 {
            guard let score = entry.score(metric) else { continue }
            if let current = found, current.score <= score { continue }
            found = (metric: metric, score: score)
        }
        return found
    }

    /// Calm breathing first, then three drills aimed at the sub-score.
    static func library(for focus: Metric, seed: Int) -> [Drill] {
        typealias K = DrillKit
        switch focus {
        case .pace: return [K.breathing(), K.paced(seed), K.pause(seed), K.paced(seed + 1)]
        case .fillers: return [K.breathing(), K.pause(seed), K.talk(seed), K.talk(seed + 1)]
        case .expression: return [K.breathing(), K.glide(), K.emphasis(seed), K.emphasis(seed + 1)]
        case .steadiness: return [K.breathing(), K.pause(seed), K.paced(seed), K.pause(seed + 1)]
        case .clarity: return [K.breathing(), K.articulation(seed), K.articulation(seed + 1), K.paced(seed)]
        }
    }

    static func title(for focus: Metric) -> String {
        switch focus {
        case .pace: return "A steady speed"
        case .fillers: return "Pauses in place of fillers"
        case .expression: return "Move your pitch"
        case .steadiness: return "Even and unhurried"
        case .clarity: return "Crisp words"
        }
    }

    /// What the session is about, to finish the sentence "so today is about …".
    static func subject(for focus: Metric) -> String {
        switch focus {
        case .pace: return "a steady speed"
        case .fillers: return "pauses"
        case .expression: return "moving your pitch"
        case .steadiness: return "even pauses and a level voice"
        case .clarity: return "crisp words"
        }
    }

    static func reason(_ focus: Metric, score: Int) -> String {
        let name = focus.title.lowercased()
        if score >= strongFrom {
            return "Your last take had no weak spot. Its lowest score was \(name) (\(score)), so today is about \(subject(for: focus))."
        }
        return "Your last take was weakest on \(name) (\(score)), so today is about \(subject(for: focus))."
    }
}

extension Drill {
    /// The same drill with its own id and target.
    func with(id: String, target: Int) -> Drill {
        Drill(id: id, kind: kind, title: title, instruction: instruction, seconds: seconds,
              metric: metric, target: target, script: script, beatsPerMinute: beatsPerMinute)
    }
}
