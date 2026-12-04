import Foundation

/// Decides who is in the room and what each of them does next. Pure: no video, no audio, no
/// clocks. The caller says what the signals are and asks, one seat at a time, for the next clip
/// each time that seat's current clip is about to end. All chances are untuned guesses.
struct RoomDirector {
    /// How an ordinary person last reacted.
    enum Mood: Equatable, Sendable {
        case neutral
        case pleased
        case bored
    }

    /// One of the twelve tiles.
    struct Seat: Identifiable, Equatable, Sendable {
        let id: Int
        let person: RoomPerson
        /// Seconds a problem must have lasted before this person notices it. Differs per person,
        /// so the room does not turn as one.
        let delay: Double
        var mood: Mood = .neutral
        /// The latecomer's entrance, or another once-only signature, has been played.
        var signatureUsed = false
        /// Villains: turned on the user at least once.
        var reacted = false
        /// Villains: the "beaten" clip has played and nothing has set them off since.
        var wonOver = false
    }

    let mode: RoomMode
    private(set) var seats: [Seat]

    // MARK: Chances (0...1), by role

    /// The chance of looking bored when a problem is active.
    static let boredChance: [String: Double] = [
        "yawner": 0.8, "phone-checker": 0.8, "eye-roller": 0.75, "whisperer": 0.7,
        "interrupter": 0.6, "snacker": 0.5, "latecomer": 0.5, "poker-face": 0.4,
        "note-taker": 0.2, "nodder": 0.15
    ]
    /// The chance of looking pleased when the take is going well.
    static let pleasedChance: [String: Double] = [
        "nodder": 0.8, "note-taker": 0.6, "interrupter": 0.45, "snacker": 0.4,
        "latecomer": 0.4, "whisperer": 0.35, "yawner": 0.3, "phone-checker": 0.3,
        "eye-roller": 0.25, "poker-face": 0.1
    ]
    /// These roles turn sooner and show their signature habit when they are bored.
    static let quickRoles: Set<String> = ["yawner", "phone-checker", "eye-roller", "whisperer"]
    /// These roles show their signature habit now and then for no reason.
    static let idleSignatureRoles: Set<String> = ["snacker", "note-taker"]
    static let idleSignatureChance = 0.15
    static let boredSignatureChance = 0.4
    /// The latecomer's entrance only happens this early in a take.
    static let latecomerSeconds = 10.0
    static let latecomerChance = 0.6
    /// The longest a person takes to notice a problem; quick roles take at most half of this.
    static let longestDelay = 3.0

    /// How many villains a hostile room has, as (count, weight). Usually one or two, rarely six.
    static let villainWeights: [(count: Int, weight: Int)] = [
        (count: 1, weight: 45), (count: 2, weight: 35), (count: 3, weight: 10),
        (count: 4, weight: 5), (count: 5, weight: 3), (count: 6, weight: 2)
    ]
    /// Villains who are the same person at another age, so only one of each group is cast.
    static let alternates: [[String]] = [
        ["villain-7", "villain-16"], ["villain-9", "villain-19"],
        ["latecomer-3", "latecomer-7"], ["latecomer-5", "latecomer-15"], ["whisperer-5", "whisperer-7"],
        ["nodder-6", "nodder-16"], ["interrupter-5", "interrupter-15"], ["interrupter-3", "interrupter-13"],
        ["eye-roller-5", "eye-roller-15"], ["phone-checker-2", "phone-checker-12"]
    ]

    /// Drops the later member of each pair of alternates (the same person made younger and older),
    /// so a room never shows both. Call it on an already shuffled list.
    static func withoutAlternates(_ people: [RoomPerson]) -> [RoomPerson] {
        var kept = people
        for group in alternates {
            var seen = false
            kept.removeAll { person in
                guard group.contains(person.id) else { return false }
                if seen { return true }
                seen = true
                return false
            }
        }
        return kept
    }

    // MARK: Casting

    /// Casts a room from `people`. Nil when there are too few ordinary people to fill the wall.
    init?<G: RandomNumberGenerator>(mode: RoomMode, people: [RoomPerson], using generator: inout G) {
        guard mode != .off else { return nil }
        let cast = RoomDirector.cast(mode: mode, people: people, using: &generator)
        guard cast.count == RoomLibrary.seats else { return nil }
        self.mode = mode
        var made: [Seat] = []
        for (index, person) in cast.enumerated() {
            let quick = RoomDirector.quickRoles.contains(person.role) || person.isVillain
            let longest = quick ? RoomDirector.longestDelay / 2 : RoomDirector.longestDelay
            made.append(Seat(id: index, person: person, delay: Double.random(in: 0...longest, using: &generator)))
        }
        seats = made
    }

    /// Twelve different people in a shuffled order, or fewer when the pool is too small.
    /// Friendly: one from each ordinary role, then two more ordinary people.
    /// Hostile: a weighted number of villains, the rest ordinary (one per role first).
    static func cast<G: RandomNumberGenerator>(mode: RoomMode, people: [RoomPerson], using generator: inout G) -> [RoomPerson] {
        var chosen: [RoomPerson] = []

        if mode == .hostile {
            let villains = withoutAlternates(people.filter { $0.isVillain }.shuffled(using: &generator))
            let wanted = villainCount(using: &generator)
            chosen.append(contentsOf: villains.prefix(wanted))
        }

        let ordinary = withoutAlternates(people.filter { !$0.isVillain }.shuffled(using: &generator))
        let ordinarySeats = RoomLibrary.seats - chosen.count
        var picked: [RoomPerson] = []
        // One per role first, the roles in a random order in case there are fewer seats than roles.
        for role in RoomLibrary.roles.shuffled(using: &generator) where picked.count < ordinarySeats {
            if let person = ordinary.filter({ $0.role == role }).randomElement(using: &generator) {
                picked.append(person)
            }
        }
        let pickedIDs = Set(picked.map { $0.id })
        let rest = ordinary.filter { !pickedIDs.contains($0.id) }.shuffled(using: &generator)
        picked.append(contentsOf: rest.prefix(max(0, ordinarySeats - picked.count)))

        chosen.append(contentsOf: picked)
        return chosen.shuffled(using: &generator)
    }

    static func villainCount<G: RandomNumberGenerator>(using generator: inout G) -> Int {
        var total = 0
        for entry in villainWeights { total += entry.weight }
        var roll = Int.random(in: 0..<max(total, 1), using: &generator)
        for entry in villainWeights {
            if roll < entry.weight { return entry.count }
            roll -= entry.weight
        }
        return 1
    }

    // MARK: Reactions

    /// The reaction the seat plays next. `live` is false before and after the take, when
    /// everyone simply waits. Updates what the seat remembers.
    mutating func next<G: RandomNumberGenerator>(seat index: Int, signals: RoomSignals, live: Bool, using generator: inout G) -> String {
        guard seats.indices.contains(index) else { return RoomPerson.idle }
        guard live else { return RoomPerson.idle }
        var seat = seats[index]
        let reaction: String
        if seat.person.isVillain {
            reaction = RoomDirector.villainReaction(&seat, signals: signals, using: &generator)
        } else {
            reaction = RoomDirector.ordinaryReaction(&seat, signals: signals, using: &generator)
        }
        seats[index] = seat
        // A reaction with no clip in the manifest is never asked for.
        return seat.person.has(reaction) ? reaction : RoomPerson.idle
    }

    private static func ordinaryReaction<G: RandomNumberGenerator>(_ seat: inout Seat, signals: RoomSignals, using generator: inout G) -> String {
        let person = seat.person
        let role = person.role
        let hasSignature = person.has("signature")

        // The latecomer arrives once, early on.
        if role == "latecomer", hasSignature, !seat.signatureUsed, signals.time < latecomerSeconds {
            seat.signatureUsed = true
            if chance(latecomerChance, using: &generator) { return "signature" }
        }

        let minded = signals.longest(of: signals.audienceProblems)
        if !signals.audienceProblems.isEmpty, minded >= seat.delay {
            guard chance(boredChance[role] ?? 0.5, using: &generator) else { return RoomPerson.idle }
            seat.mood = .bored
            if quickRoles.contains(role), hasSignature, chance(boredSignatureChance, using: &generator) {
                return "signature"
            }
            if person.has("displeased"), chance(0.3, using: &generator) { return "displeased" }
            return person.has("bored") ? "bored" : RoomPerson.idle
        }

        if signals.audienceProblems.isEmpty, signals.goingWell >= 1 {
            if person.has("pleased"), chance(pleasedChance[role] ?? 0.4, using: &generator) {
                seat.mood = .pleased
                return "pleased"
            }
            return RoomPerson.idle
        }

        if idleSignatureRoles.contains(role), hasSignature, chance(idleSignatureChance, using: &generator) {
            return "signature"
        }
        return RoomPerson.idle
    }

    private static func villainReaction<G: RandomNumberGenerator>(_ seat: inout Seat, signals: RoomSignals, using generator: inout G) -> String {
        let person = seat.person
        let hostile = (person.hostile ?? []).filter { person.has($0) }
        let triggers = signals.problems.intersection(person.triggers)

        // Set off: a hostile clip. (For the one villain in reverse these are her pleased ones.)
        if !triggers.isEmpty, signals.longest(of: triggers) >= seat.delay, let clip = hostile.randomElement(using: &generator) {
            seat.reacted = true
            seat.wonOver = false
            return clip
        }

        // A sustained good stretch: the "beaten" clip once, then back to waiting.
        if signals.audienceProblems.isEmpty, signals.cleanSeconds >= RoomTuning.beatenSeconds, !seat.wonOver,
           let beaten = person.beaten, person.has(beaten) {
            seat.wonOver = true
            return beaten
        }

        // Any other clip a villain has (one has a cold "watch") turns up now and then.
        let spare = person.reactions.filter { $0 != RoomPerson.idle && $0 != person.beaten && !hostile.contains($0) }
        if let clip = spare.randomElement(using: &generator), chance(0.25, using: &generator) { return clip }
        return RoomPerson.idle
    }

    private static func chance<G: RandomNumberGenerator>(_ probability: Double, using generator: inout G) -> Bool {
        Double.random(in: 0..<1, using: &generator) < probability
    }

    // MARK: Afterwards

    /// How the room stands now, for the card on the result.
    func report(heardWords: Bool) -> RoomReport {
        var pleased = 0
        var bored = 0
        var ordinary = 0
        var villains: [RoomVillainResult] = []
        for seat in seats {
            if seat.person.isVillain {
                villains.append(RoomVillainResult(
                    id: seat.person.id,
                    name: seat.person.name ?? "A villain",
                    reason: seat.person.reason ?? "",
                    reacted: seat.reacted,
                    wonOver: seat.wonOver
                ))
            } else {
                ordinary += 1
                if seat.mood == .pleased { pleased += 1 }
                if seat.mood == .bored { bored += 1 }
            }
        }
        return RoomReport(mode: mode, pleased: pleased, bored: bored, ordinary: ordinary, villains: villains, heardWords: heardWords)
    }
}
