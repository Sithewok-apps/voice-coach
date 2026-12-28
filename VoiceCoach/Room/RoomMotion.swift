import Foundation

/// How one person in The Room moves on top of their clips: the tile's picture is shown a little
/// enlarged and slides, tilts and leans in by a few points. Each seat gets a mood when a room is
/// cast, so the wall never moves in step: some people sit almost still, most fidget a little, and
/// a few are restless and every so often shift into a new position (lean to one side, sink, sit up,
/// lean in) and hold it for a while. Every number is drawn at random per seat, and the pose is a
/// pure function of time, so the view keeps no state.
/// Moods are drawn at random and never from the person's looks, age, gender or ethnicity.
struct RoomMotion: Sendable {
    enum Mood: Sendable { case still, fidgety, restless }

    /// Offsets in points, tilt in degrees, lean as extra zoom (0 = none).
    struct Pose: Sendable, Equatable {
        var x = 0.0
        var y = 0.0
        var tilt = 0.0
        var lean = 0.0

        func mixed(with other: Pose, by f: Double) -> Pose {
            Pose(x: x + (other.x - x) * f, y: y + (other.y - y) * f,
                 tilt: tilt + (other.tilt - tilt) * f, lean: lean + (other.lean - lean) * f)
        }
    }

    /// How much every tile's picture is enlarged, so it can move without showing an edge.
    static let baseZoom = 1.12
    /// Every this many slots a seat always shifts, so a held position is never older than this
    /// and the pose can be worked out by looking back a bounded number of slots.
    static let forcedEvery: Int64 = 6

    let mood: Mood
    private let seed: UInt64

    // The continuous sway: two waves per axis of different lengths, scaled by `sway`.
    private let sway: Double
    private let frequency: [Double]   // x1, x2, y1, y2, tilt, zoom (radians per second)
    private let phase: [Double]       // same order

    // Occasional shifts: time is cut into slots of `slot` seconds; in each slot a shift starts
    // with probability `chance`, moves to a new resting pose within `reach` over `shiftSeconds`
    // and holds it until the next shift.
    private let slot: Double
    private let slotPhase: Double
    private let chance: Double
    private let reach: Pose
    private let shiftSeconds: Double

    init<G: RandomNumberGenerator>(mood: Mood, using generator: inout G) {
        self.mood = mood
        seed = generator.next()
        var u: [Double] = []
        for _ in 0..<20 { u.append(Double.random(in: 0..<1, using: &generator)) }
        func between(_ a: Double, _ b: Double, _ i: Int) -> Double { a + (b - a) * u[i] }

        switch mood {
        case .still:
            sway = between(0.12, 0.3, 0)
            slot = between(12, 20, 1)
            chance = 0.15
            reach = Pose(x: 1.2, y: 1.0, tilt: 0.3, lean: 0.005)
            shiftSeconds = between(2.0, 3.0, 2)
        case .fidgety:
            sway = between(0.4, 0.75, 0)
            slot = between(6, 11, 1)
            chance = 0.35
            reach = Pose(x: 2.0, y: 1.6, tilt: 0.8, lean: 0.015)
            shiftSeconds = between(1.0, 2.0, 2)
        case .restless:
            // On a phone a tile has only about 5 points of room to slide, so a restless seat's
            // shifts are mostly tilting and leaning in, with a slide that stays within that room.
            sway = between(0.6, 0.85, 0)
            slot = between(3, 6, 1)
            chance = 0.7
            reach = Pose(x: 3.0, y: 2.2, tilt: 2.4, lean: 0.06)
            shiftSeconds = between(0.6, 1.2, 2)
        }
        slotPhase = between(0, 20, 3)
        frequency = [between(0.15, 0.30, 4), between(0.40, 0.65, 5),
                     between(0.12, 0.26, 6), between(0.38, 0.60, 7),
                     between(0.10, 0.20, 8), between(0.08, 0.16, 9)]
        phase = (10..<16).map { between(0, 2 * .pi, $0) }
    }

    /// A mood for each of `seats` seats, shuffled: always a couple sitting almost still and a
    /// couple restless, the rest fidgety.
    static func moods<G: RandomNumberGenerator>(seats: Int, using generator: inout G) -> [Mood] {
        guard seats > 0 else { return [] }
        let still = min(seats, Int.random(in: 2...4, using: &generator))
        let restless = min(seats - still, Int.random(in: 2...3, using: &generator))
        var moods = Array(repeating: Mood.still, count: still)
            + Array(repeating: Mood.restless, count: restless)
            + Array(repeating: Mood.fidgety, count: seats - still - restless)
        moods.shuffle(using: &generator)
        return moods
    }

    /// Where the picture sits at time `t` (seconds), before it is kept inside the tile.
    func pose(at t: Double) -> Pose {
        let f = frequency, p = phase
        let swayPose = Pose(
            x: sway * (3.2 * sin(t * f[0] + p[0]) + 1.6 * sin(t * f[1] + p[1])),
            y: sway * (2.4 * sin(t * f[2] + p[2]) + 1.2 * sin(t * f[3] + p[3])),
            tilt: sway * 0.7 * sin(t * f[4] + p[4]),
            lean: sway * 0.006 * (1 + sin(t * f[5] + p[5])))
        let rest = resting(at: t)
        return Pose(x: swayPose.x + rest.x, y: swayPose.y + rest.y,
                    tilt: swayPose.tilt + rest.tilt, lean: max(0, swayPose.lean + rest.lean))
    }

    /// How the picture moves while the room waits for the speaker: a slow drift from side to
    /// side and a faint swell like breathing, and nothing up and down or tilting, which reads as
    /// nodding. Even the stillest seat keeps a little of it, so nobody looks frozen.
    func waitingPose(at t: Double) -> Pose {
        let f = frequency, p = phase
        let drift = max(sway, 0.35) * 0.7
        let breath = 2 * .pi / (4.5 + 1.5 * sin(p[5]))   // one breath every 3 to 6 seconds
        return Pose(
            x: drift * (3.2 * sin(t * f[0] + p[0]) + 1.6 * sin(t * f[1] + p[1])),
            y: 0,
            tilt: 0,
            lean: 0.004 * (1 + sin(t * breath + p[4])))
    }

    /// The held position at time `t`, easing into a new one while a shift is under way.
    private func resting(at t: Double) -> Pose {
        let u = (t - slotPhase) / slot
        let n = Int64(floor(u))
        let into = (u - Double(n)) * slot
        var previous = Pose()
        var back: Int64 = 1
        while back <= Self.forcedEvery {
            if let earlier = shift(in: n - back) { previous = earlier.target; break }
            back += 1
        }
        guard let now = shift(in: n), into >= now.start else { return previous }
        let progress = min(1, (into - now.start) / shiftSeconds)
        let eased = progress * progress * (3 - 2 * progress)
        return previous.mixed(with: now.target, by: eased)
    }

    /// The shift that starts in slot `n`, if any: when it starts (seconds into the slot, always
    /// early enough to finish inside it) and the pose it moves to.
    private func shift(in n: Int64) -> (start: Double, target: Pose)? {
        guard n.isMultiple(of: Self.forcedEvery) || unit(n, 0) < chance else { return nil }
        let start = unit(n, 1) * max(0, slot - shiftSeconds)
        let target = Pose(x: reach.x * (2 * unit(n, 2) - 1),
                          y: reach.y * (2 * unit(n, 3) - 1),
                          tilt: reach.tilt * (2 * unit(n, 4) - 1),
                          lean: reach.lean * unit(n, 5))
        return (start, target)
    }

    /// A number in 0..<1 fixed by this seat, slot `n` and `salt`.
    private func unit(_ n: Int64, _ salt: UInt64) -> Double {
        let mixed = Self.mix(seed ^ Self.mix(UInt64(bitPattern: n) &* 0x9E37_79B9_7F4A_7C15 &+ salt))
        return Double(mixed >> 11) / Double(UInt64(1) << 53)
    }

    /// SplitMix64's finaliser: spreads the bits of `x` evenly.
    private static func mix(_ x: UInt64) -> UInt64 {
        var z = x &+ 0x9E37_79B9_7F4A_7C15
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}
