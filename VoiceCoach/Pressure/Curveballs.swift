import Foundation

/// Curveball cards: short interruptions that appear during a take, to practise carrying on.
enum Curveballs {
    /// The cards. Each is one short line that can be read at a glance.
    static let cards: [String] = [
        "A latecomer walks in.",
        "Your slides just died. Keep going.",
        "Someone's phone rings.",
        "Thirty seconds left.",
        "Someone in the front row yawns.",
        "The microphone cuts out. Speak up.",
        "A door slams at the back.",
        "Two people start whispering.",
        "You lost your place. Pick it up.",
        "The room has gone very quiet.",
        "Someone is filming you.",
        "The lights flicker.",
        "Your boss just sat down.",
        "A hand goes up. Finish your point first.",
        "Someone laughs. Not at you. Carry on.",
        "Your mouth is dry. Take a breath and go on.",
        "A chair scrapes across the floor.",
        "Half the room is looking at their phones.",
        "The clock says you are over time. Wrap up.",
        "Someone at the back says they can't hear you.",
        "A waiter drops a tray.",
        "The fire alarm chirps once. False alarm.",
        "The person you most want to impress looks up.",
        "Your notes are in the wrong order."
    ]

    /// How long a card stays on screen.
    static let cardSeconds = 3.0
    /// No card appears in the first seconds of a take…
    static let quietStart = 5.0
    /// …and none appears, or is still showing, in the last seconds.
    static let quietEnd = 4.0
    /// Cards are at least this far apart, so the 4 seconds before one and after another never overlap.
    static let spacing = 8.0

    /// The cards for one take: 1 to 3 of them, at pseudo-random moments worked out from `seed`
    /// alone, so the same seed and length always give the same schedule. No card starts before
    /// `quietStart`, and every card is gone before the last `quietEnd` seconds. A take too short
    /// to fit a card gets none.
    static func schedule(seed: Int, maxSeconds: Double) -> [CurveballMoment] {
        let earliest = quietStart
        let latest = maxSeconds - quietEnd - cardSeconds
        guard latest >= earliest, !cards.isEmpty else { return [] }
        var state = UInt64(truncatingIfNeeded: seed) &* 0x9E37_79B9_7F4A_7C15 &+ 0xD1B5_4A32_D192_ED03
        // A plain 64-bit linear congruential generator; the top bits are the random ones.
        func next() -> Double {
            state = state &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
            return Double(state >> 11) / Double(UInt64(1) << 53)
        }
        let span = latest - earliest
        let fits = 1 + Int(span / spacing)
        let count = min(1 + Int(next() * 3), 3, fits)
        // Each card gets its own slot; the slots are `spacing` apart.
        let slot = (span - spacing * Double(count - 1)) / Double(count)
        var used = Set<Int>()
        var moments: [CurveballMoment] = []
        for index in 0..<count {
            let start = earliest + Double(index) * (slot + spacing)
            let time = ((start + next() * slot) * 10).rounded() / 10
            var pick = min(Int(next() * Double(cards.count)), cards.count - 1)
            while used.contains(pick) { pick = (pick + 1) % cards.count }
            used.insert(pick)
            moments.append(CurveballMoment(text: cards[pick], time: time))
        }
        return moments
    }

    /// The card showing at `elapsed` seconds into the take, if any.
    static func active(_ moments: [CurveballMoment], at elapsed: Double) -> CurveballMoment? {
        moments.first { elapsed >= $0.time && elapsed < $0.time + cardSeconds }
    }

    /// The cards that had appeared by the time a take of `duration` seconds ended.
    static func shown(_ moments: [CurveballMoment], duration: Double) -> [CurveballMoment] {
        moments.filter { $0.time < duration }
    }
}
