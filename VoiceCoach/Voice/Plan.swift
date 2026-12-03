import Foundation

/// One exercise in the daily session.
struct Drill: Identifiable, Hashable {
    enum Kind: String {
        case breathing, pacedReading, pausePractice, pitchGlide, emphasis, articulation, freeTalk
    }

    let id: String
    let kind: Kind
    let title: String
    let instruction: String
    /// Length in seconds. Recorded drills never run past the recorder's 30-second limit.
    let seconds: Int
    /// The sub-score this drill is scored on. Nil for drills that are not recorded (breathing).
    let metric: Metric?
    /// The score to aim for on that metric.
    let target: Int
    /// Text to read aloud or a prompt to talk about, when the drill has one.
    let script: String?
    /// Pulses per minute for the on-screen metronome, when the drill has one.
    let beatsPerMinute: Int?

    /// The same drill with its place in the plan filled in.
    func placed(day: Int, index: Int, target: Int) -> Drill {
        Drill(id: "day\(day)-\(index)", kind: kind, title: title, instruction: instruction, seconds: seconds,
              metric: metric, target: target, script: script, beatsPerMinute: beatsPerMinute)
    }
}

struct PlanDay: Identifiable {
    let number: Int
    let title: String
    let drills: [Drill]

    var id: Int { number }
    /// Practice time in whole minutes, rounded up. Reading the instructions takes it to about five.
    var minutes: Int { max(1, (drills.reduce(0) { $0 + $1.seconds } + 59) / 60) }
}

enum Plan {
    static let days: [PlanDay] = PlanData.build()
    /// Days 1...freeDays are free. The purchase unlocks the rest.
    static let freeDays = 1

    static func day(_ number: Int) -> PlanDay? {
        days.first { $0.number == number }
    }
}

/// The drill templates the plan is built from. `n` picks which text to use.
enum DrillKit {
    static func breathing(_ seconds: Int = 60) -> Drill {
        make(.breathing, "Calm breathing", "Sit or stand tall with your shoulders loose. Breathe in through your nose for 4 seconds, then out slowly for 6. Follow the circle.", seconds, nil, nil, nil)
    }

    static func paced(_ n: Int) -> Drill {
        make(.pacedReading, "Paced reading", "Read aloud at a calm, even speed: about two words on each pulse of the dot. If you get ahead of it, pause and let it catch up.", 30, .pace, Passages.pick(Passages.reading, n), 75)
    }

    static func pause(_ n: Int) -> Drill {
        make(.pausePractice, "Pause practice", "Read aloud. At every slash ( / ), stop for one silent beat and breathe in. Don't fill the gap with a sound.", 30, .steadiness, Passages.pick(Passages.pauses, n), nil)
    }

    static func glide() -> Drill {
        make(.pitchGlide, "Pitch glides", "On a gentle \"mmm\" or \"ooo\", slide your voice from low to high and back down, like a slow siren. Stay in a range that feels easy, and repeat until the time is up.", 20, .expression, nil, nil)
    }

    static func emphasis(_ n: Int) -> Drill {
        make(.emphasis, "Lift the key word", "Read each sentence aloud and lift your voice on the word in CAPITALS. Notice how the meaning changes.", 30, .expression, Passages.pick(Passages.emphasis, n), nil)
    }

    static func articulation(_ n: Int) -> Drill {
        make(.articulation, "Articulation line", "Say the line slowly and crisply, then again a little faster. Keep going until the time is up, and finish the last sound of every word.", 20, .clarity, Passages.pick(Passages.articulation, n), nil)
    }

    static func talk(_ n: Int) -> Drill {
        make(.freeTalk, "Free talk", "Talk about the prompt in your own words. When you feel an \"um\" coming, close your mouth and pause instead.", 30, .fillers, Passages.pick(Passages.talkPrompts, n), nil)
    }

    private static func make(_ kind: Drill.Kind, _ title: String, _ instruction: String, _ seconds: Int, _ metric: Metric?, _ script: String?, _ beats: Int?) -> Drill {
        Drill(id: kind.rawValue, kind: kind, title: title, instruction: instruction, seconds: seconds,
              metric: metric, target: 70, script: script, beatsPerMinute: beats)
    }
}
