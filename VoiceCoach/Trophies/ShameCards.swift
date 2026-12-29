import Foundation

/// The kind of slip a Hall of Shame card is about. One album slot per villain and slip.
enum Slip: String, Codable, CaseIterable, Sendable {
    case fillers, freeze, slow, rushed, quiet, flat, swings

    var title: String {
        switch self {
        case .fillers: return "Ums"
        case .freeze: return "Freezes"
        case .slow: return "Slow pace"
        case .rushed: return "Rushing"
        case .quiet: return "Too quiet"
        case .flat: return "Flat voice"
        case .swings: return "Over-acting"
        }
    }
}

/// A Hall of Shame card: a villain rating a take that went badly, in their own voice. Front side
/// only. Holds no recording and no words from the take, only its numbers.
struct ShameCard: Codable, Identifiable, Equatable, Sendable {
    let id: UUID
    /// Nº 0042: counts up across every card made on this phone.
    let serial: Int
    let date: Date
    /// The take it rates, for its ring print (the seal). The take may since have been deleted.
    let entryID: UUID
    let villainID: String
    let villainName: String
    let slip: Slip
    let stamp: String
    /// "Guilty of", then the part set in the gradient italic: "eleven ums."
    let verdict: String
    let verdictTwist: String
    let subline: String
    /// Up to four (label, value) pairs, the last being the score.
    let stats: [[String]]
    /// The villain's colour, as hex: the stamp, the banner and the ring round the seal.
    let color: String
    /// A rare card: a five-villain nightmare room, a pause over 10 seconds, or a near-perfect take
    /// one villain still hated.
    let rare: Bool
    let pieceID: String?
    let total: Int
    /// A Won Over card (a villain who turned on the user and was won back by the end) rather
    /// than a Hall of Shame one. Nil on cards saved before Won Over cards existed.
    var wonOver: Bool? = nil

    var isWonOver: Bool { wonOver == true }
    /// "Hall of Shame card" or "Won Over card", for VoiceOver and titles.
    var kindName: String { isWonOver ? "Won Over card" : "Hall of Shame card" }
    var slot: String { villainID + "|" + slip.rawValue }
    var number: String { String(format: "Nº %04d", serial) }
}

enum ShameCards {
    /// The card a take earns, or nil when no villain was left unhappy with it.
    /// The villain is one who turned on the user and was not won over by the end; the slip is the
    /// worst of the ones that set them off, judged by the take's own numbers.
    static func make(entry: HistoryEntry, serial: Int, people: [RoomPerson] = RoomLibrary.people) -> ShameCard? {
        guard let room = entry.extras?.room, let measures = entry.take?.measures else { return nil }
        let unhappy = room.villains.filter { $0.reacted && !$0.wonOver }
        guard !unhappy.isEmpty else { return nil }

        var best: (villain: RoomVillainResult, slip: Slip, weight: Double)?
        for villain in unhappy {
            let problems: [String] = {
                if let set = villain.setOffBy, !set.isEmpty { return set }
                return people.first { $0.id == villain.id }.map { $0.triggers.map(\.rawValue) } ?? []
            }()
            for problem in problems {
                guard let slip = slip(for: problem, measures: measures) else { continue }
                let weight = severity(of: slip, entry: entry, measures: measures)
                if best == nil || weight > best!.weight { best = (villain, slip, weight) }
            }
        }
        guard let pick = best else { return nil }

        let line = VillainVoices.line(villain: pick.villain.id, slip: pick.slip)
        let fill = { (text: String) in fillIn(text, measures: measures) }
        let rare = room.villains.count >= 5 || measures.longestPause > 10 || entry.total >= 85
        return ShameCard(
            id: UUID(), serial: serial, date: entry.date, entryID: entry.id,
            villainID: pick.villain.id, villainName: pick.villain.name, slip: pick.slip,
            stamp: line.stamp, verdict: fill(line.verdict), verdictTwist: fill(line.twist), subline: fill(line.sub),
            stats: stats(for: pick.slip, entry: entry, measures: measures),
            color: line.color, rare: rare, pieceID: entry.piece, total: entry.total
        )
    }

    /// The slip a Room problem stands for in this take. "slow" covers both a long pause and a slow
    /// pace, so the longest pause decides which.
    static func slip(for problem: String, measures: Measures) -> Slip? {
        switch RoomProblem(rawValue: problem) {
        case .fillers: return (measures.fillerCount ?? 0) > 0 ? .fillers : nil
        // Pace lines quote words a minute, so they need it measured.
        case .slow: return measures.longestPause >= 3 ? .freeze : (measures.wordsPerMinute == nil ? nil : .slow)
        case .fast: return measures.wordsPerMinute == nil ? nil : .rushed
        case .quiet: return .quiet
        case .flat: return .flat
        case .swings: return .swings
        case nil: return nil
        }
    }

    /// How bad the slip was, on a rough shared scale (1 is clearly noticeable).
    static func severity(of slip: Slip, entry: HistoryEntry, measures: Measures) -> Double {
        func gap(_ metric: Metric) -> Double { Double(100 - (entry.score(metric) ?? 70)) / 30 }
        switch slip {
        case .fillers: return (measures.fillersPerMinute ?? 0) / 4
        case .freeze: return measures.longestPause / 4
        case .slow: return max(0, 130 - (measures.wordsPerMinute ?? 130)) / 30
        case .rushed: return max(0, (measures.wordsPerMinute ?? 160) - 150) / 30
        case .quiet: return gap(.steadiness) + 0.3
        case .flat: return gap(.expression)
        case .swings: return gap(.steadiness)
        }
    }

    /// The numbers on the card: the slip's own first, then the usual ones, then the score.
    static func stats(for slip: Slip, entry: HistoryEntry, measures: Measures) -> [[String]] {
        var out: [[String]] = []
        let ums = ["UMS", String(measures.fillerCount ?? 0)]
        let pause = ["LONGEST PAUSE", String(format: "%.1f s", measures.longestPause)]
        let pace = ["PACE", measures.wordsPerMinute.map { "\(Int($0.rounded())) wpm" } ?? "—"]
        switch slip {
        case .fillers: out = [ums, pause, pace]
        case .freeze: out = [pause, ["PAUSES", String(measures.longPauseCount)], ums]
        case .slow, .rushed: out = [pace, ums, pause]
        case .quiet: out = [["VOLUME", "low"], ums, pause]
        case .flat: out = [["EXPRESSION", entry.score(.expression).map { "\($0)/100" } ?? "low"], ums, pace]
        case .swings: out = [["STEADINESS", entry.score(.steadiness).map { "\($0)/100" } ?? "low"], ums, pace]
        }
        out.append(["SCORE", String(entry.total)])
        return out
    }

    /// Puts the take's numbers into a line: {ums} "11", {Ums} "Eleven", {umsWord} "eleven",
    /// {pause} "9.0 seconds", {wpm} "212".
    static func fillIn(_ text: String, measures: Measures) -> String {
        let count = measures.fillerCount ?? 0
        let word = numberWord(count)
        return text
            .replacingOccurrences(of: "{ums}", with: String(count))
            .replacingOccurrences(of: "{umsWord}", with: word)
            .replacingOccurrences(of: "{Ums}", with: word.prefix(1).uppercased() + word.dropFirst())
            .replacingOccurrences(of: "{pause}", with: String(format: "%.1f seconds", measures.longestPause))
            .replacingOccurrences(of: "{wpm}", with: measures.wordsPerMinute.map { String(Int($0.rounded())) } ?? "—")
    }

    static func numberWord(_ value: Int) -> String {
        let words = ["no", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten",
                     "eleven", "twelve", "thirteen", "fourteen", "fifteen", "sixteen", "seventeen",
                     "eighteen", "nineteen", "twenty"]
        return value >= 0 && value < words.count ? words[value] : String(value)
    }
}

/// Each villain's stamp, colour and lines. Villains roast the performance, never the person.
/// Lines use the placeholders listed on `ShameCards.fillIn`.
enum VillainVoices {
    struct Line {
        let stamp: String
        let color: String
        let verdict: String
        let twist: String
        let sub: String
    }

    private struct Voice {
        let stamp: String
        let color: String
        let lines: [Slip: (String, String, String)]
    }

    #if DEBUG
    /// Debug card export: every villain with lines, and the slips they have their own line for.
    static var villainIDs: [String] { voices.keys.sorted { $0.localizedStandardCompare($1) == .orderedAscending } }
    static func ownSlips(villain: String) -> [Slip] { Slip.allCases.filter { voices[villain]?.lines[$0] != nil } }
    #endif

    static func line(villain: String, slip: Slip) -> Line {
        let voice = voices[villain] ?? Voice(stamp: "BOO", color: "#f472b6", lines: [:])
        let words = voice.lines[slip] ?? fallback[slip] ?? ("Rated:", "not great.", "The room has spoken.")
        return Line(stamp: voice.stamp, color: voice.color, verdict: words.0, twist: words.1, sub: words.2)
    }

    /// For a villain without a line of their own for the slip.
    private static let fallback: [Slip: (String, String, String)] = [
        .fillers: ("Rated:", "{umsWord} ums.", "Every one of them noted."),
        .freeze: ("Frozen", "for {pause}.", "The room waited. And waited."),
        .slow: ("Slow.", "Very slow.", "{wpm} words a minute."),
        .rushed: ("Too fast", "to follow.", "{wpm} words a minute."),
        .quiet: ("Speak up.", "Nobody heard that.", "Too quiet for the back row."),
        .flat: ("Flat.", "Flat as a pancake.", "Barely a rise or a fall in it."),
        .swings: ("Too much.", "Far too much.", "Loud, soft, loud again.")
    ]

    private static let voices: [String: Voice] = [
        "hostilia": Voice(stamp: "HOSTILIA'S\nFAVOURITE", color: "#f472b6", lines: [
            .fillers: ("Rated:", "delicious.", "“Do it again. I want to watch twice.”"),
            .freeze: ("She savoured", "every second of that pause.", "{pause} of silence. She timed it fondly."),
            .slow: ("Rated:", "deliciously slow.", "{wpm} words a minute. She had time for popcorn.")
        ]),
        "villain-2": Voice(stamp: "SEE ME", color: "#93c5fd", lines: [
            .fillers: ("Footnote:", "{umsWord} ums, uncited.", "“This would not pass peer review.”")
        ]),
        "villain-3": Voice(stamp: "MEH", color: "#fb923c", lines: [
            .flat: ("Beige.", "The whole take was beige.", "“Where's the colour? Where's the drama?”")
        ]),
        "villain-4": Voice(stamp: "PENALTY", color: "#22c55e", lines: [
            .freeze: ("Ten laps.", "Practice is at 6 a.m.", "Longest pause: {pause}. He timed it."),
            .slow: ("Pick up", "the pace, rookie.", "{wpm} words a minute. Ten laps.")
        ]),
        "villain-5": Voice(stamp: "BLESS\nYOUR\nHEART", color: "#c4b5fd", lines: [
            .quiet: ("Oh, sweetheart.", "Speak up.", "Quieter than her knitting needles.")
        ]),
        "villain-6": Voice(stamp: "PASS", color: "#38bdf8", lines: [
            .rushed: ("Too fast", "to fund.", "{wpm} words a minute. He's already on his next call.")
        ]),
        "villain-7": Voice(stamp: "UNSURE", color: "#fde047", lines: [
            .fillers: ("Even the student", "counted the ums.", "{Ums} of them. She wrote them all down."),
            .quiet: ("Couldn't hear you", "from the back row.", "“Is the mic on?”")
        ]),
        "villain-8": Voice(stamp: "EXCUSE\nME", color: "#fca5a5", lines: [
            .freeze: ("He got a word in.", "Then three more.", "A {pause} pause. Plenty of time to cut in."),
            .slow: ("He finished", "your sentences for you.", "{wpm} words a minute. He couldn't wait.")
        ]),
        "villain-9": Voice(stamp: "TOO\nEASY", color: "#f87171", lines: [
            .quiet: ("Low energy.", "She's not even worried.", "“Is that all you've got?”")
        ]),
        "villain-10": Voice(stamp: "GUILTY", color: "#eab308", lines: [
            .fillers: ("Guilty of", "{umsWord} ums.", "Sentenced to one more take."),
            .freeze: ("Guilty of", "a {pause} silence.", "The court is not amused."),
            .slow: ("Guilty of", "dawdling.", "{wpm} words a minute. Case closed."),
            .rushed: ("Guilty of", "speeding.", "{wpm} words a minute in a 150 zone."),
            .quiet: ("Guilty of", "mumbling.", "The court could not hear the defence."),
            .flat: ("Guilty of", "a monotone.", "Sentenced to more feeling.")
        ]),
        "villain-11": Voice(stamp: "DETENTION", color: "#d6d3d1", lines: [
            .quiet: ("Mumbling", "in my classroom?", "“Again. From the top. Clearly.”"),
            .fillers: ("{Ums} ums.", "Write them out a hundred times.", "“Um is not a word.”")
        ]),
        "villain-12": Voice(stamp: "SURE,\nJAN", color: "#a78bfa", lines: [
            .rushed: ("Talking fast", "won't make it true.", "{wpm} words a minute. He's not buying it."),
            .swings: ("Bit much,", "wasn't it?", "“Save the drama for the stage.”")
        ]),
        "villain-13": Voice(stamp: "HA!", color: "#a3e635", lines: [
            .fillers: ("Laughed at", "every um.", "{Ums} ums. He laughed at all of them."),
            .freeze: ("Laughed at the pause.", "Then the next one.", "He laughed for longer than you spoke."),
            .slow: ("Booed.", "Slowly, to match.", "{wpm} words a minute."),
            .rushed: ("Shouted", "“Slow down!”", "{wpm} words a minute. He couldn't keep up."),
            .quiet: ("Shouted", "“Can't hear you!”", "From the front row."),
            .flat: ("Fell asleep.", "Then heckled in his sleep.", "Not one rise or fall to wake him.")
        ]),
        "villain-14": Voice(stamp: "WANTED", color: "#d97706", lines: [
            .fillers: ("Wanted:", "fewer ums.", "{Ums} ums on the loose."),
            .freeze: ("Wanted:", "the rest of that sentence.", "Last seen {pause} ago."),
            .slow: ("Wanted:", "a faster getaway.", "{wpm} words a minute."),
            .rushed: ("Wanted:", "for speeding.", "{wpm} words a minute."),
            .quiet: ("Wanted:", "a voice.", "Reward for anyone who heard it."),
            .flat: ("Wanted:", "some feeling.", "Flat as the open plain.")
        ]),
        "villain-15": Voice(stamp: "GASP!", color: "#f9a8d4", lines: [
            .fillers: ("Gasp!", "An um!", "{Ums} of them. She needs a lie-down.")
        ]),
        "villain-16": Voice(stamp: "DOUBTFUL", color: "#94a3b8", lines: [
            .fillers: ("Not convinced.", "Not even slightly.", "{Ums} ums said otherwise."),
            .quiet: ("If you don't believe it,", "why should he?", "Too quiet to trust.")
        ]),
        "villain-17": Voice(stamp: "GRRR", color: "#f59e0b", lines: [
            .fillers: ("Worse than", "the vacuum cleaner.", "{Ums} ums. He growled at every one."),
            .freeze: ("Worse than", "the doorbell.", "He growled through the whole {pause}."),
            .slow: ("Worse than", "the vacuum cleaner.", "4 out of 5 on his scale. Only the vet is worse."),
            .quiet: ("Worse than", "bath time.", "He barked to fill the silence.")
        ]),
        "villain-18": Voice(stamp: "HONK\nHONK", color: "#ef4444", lines: [
            .flat: ("Two honks.", "Sadder than a popped balloon animal.", "A flat voice, start to finish."),
            .fillers: ("Honk", "for every um.", "{Ums} honks. His horn is tired.")
        ]),
        "villain-19": Voice(stamp: "STILL\nTOO\nEASY", color: "#f87171", lines: [
            .quiet: ("All these years,", "still low energy.", "“I expected more by now.”")
        ]),
        "villain-20": Voice(stamp: "★½", color: "#e5e7eb", lines: [
            .rushed: ("Half a star.", "Would not attend again.", "“Rushed. Breathless. Forgettable.”")
        ]),
        "villain-21": Voice(stamp: "WELL,\nACTUALLY", color: "#2dd4bf", lines: [
            .flat: ("Actually,", "he could say it better.", "He has notes. Seven pages of them."),
            .quiet: ("Actually,", "he could say it louder.", "He has notes. Seven pages of them."),
            .fillers: ("Actually,", "it was {ums} ums.", "He counted. Then corrected your count.")
        ])
    ]
}

// MARK: - Won Over cards

extension ShameCards {
    /// The Won Over card a take earns, or nil when no villain who turned on the user was won over
    /// by the end. Of several, the one who reacted most; the slip is what set them off first.
    static func makeWonOver(entry: HistoryEntry, serial: Int, people: [RoomPerson] = RoomLibrary.people) -> ShameCard? {
        guard let room = entry.extras?.room, let measures = entry.take?.measures else { return nil }
        let won = room.villains.filter { $0.reacted && $0.wonOver }
        guard let villain = won.max(by: { ($0.clips?.count ?? 0) < ($1.clips?.count ?? 0) }) else { return nil }

        let problems: [String] = {
            if let set = villain.setOffBy, !set.isEmpty { return set }
            return people.first { $0.id == villain.id }.map { $0.triggers.map(\.rawValue) } ?? []
        }()
        let chosenSlip = problems.lazy.compactMap { Self.slip(for: $0, measures: measures) }.first ?? .fillers

        let line = VillainVoices.wonOver(villain: villain.id)
        let fill = { (text: String) in fillIn(text, measures: measures) }
        let rare = room.villains.count >= 5 || entry.total >= 90
        return ShameCard(
            id: UUID(), serial: serial, date: entry.date, entryID: entry.id,
            villainID: villain.id, villainName: villain.name, slip: chosenSlip,
            stamp: "WON\nOVER", verdict: fill(line.verdict), verdictTwist: fill(line.twist), subline: fill(line.sub),
            stats: stats(for: chosenSlip, entry: entry, measures: measures),
            color: VillainVoices.wonOverGold, rare: rare, pieceID: entry.piece, total: entry.total,
            wonOver: true
        )
    }
}

extension VillainVoices {
    /// The colour of a Won Over card's banner, seal ring and frame.
    static let wonOverGold = "#fbbf24"

    /// The villain admitting defeat, in their own voice: verdict, the part in the gradient
    /// italic, and the small line under it.
    static func wonOver(villain: String) -> Line {
        let words = wonOverLines[villain] ?? ("Won over.", "Against their will.", "They came to sneer. They stayed to listen.")
        return Line(stamp: "WON\nOVER", color: wonOverGold, verdict: words.0, twist: words.1, sub: words.2)
    }

    private static let wonOverLines: [String: (String, String, String)] = [
        "hostilia": ("Rated:", "disappointingly good.", "“I came for a disaster. I got a speech.”"),
        "villain-2": ("Peer reviewed:", "accepted.", "“Minor revisions. Very minor.”"),
        "villain-3": ("Finally,", "some colour.", "“Now that had drama. I felt things.”"),
        "villain-4": ("No laps today.", "Good hustle, rookie.", "“That's what practice is for.”"),
        "villain-5": ("Oh, sweetheart.", "That was lovely.", "She put the knitting down to listen."),
        "villain-6": ("Funded.", "He's taking the meeting.", "“Send me the deck.”"),
        "villain-7": ("Even the student", "stopped taking notes.", "She just listened."),
        "villain-8": ("He tried to cut in.", "He couldn't find a gap.", "Not one pause to jump into."),
        "villain-9": ("Fine.", "That was actually good.", "“Don't let it go to your head.”"),
        "villain-10": ("Not guilty.", "Case dismissed.", "The court has no further questions."),
        "villain-11": ("Gold star.", "See me after class to collect it.", "“Clearly. From the top. Perfect.”"),
        "villain-12": ("He's buying it.", "Against his better judgement.", "“Okay. I believed that.”"),
        "villain-13": ("The heckler", "ran out of heckles.", "He sat down. He's still sitting."),
        "villain-14": ("Pardoned.", "Ride on, partner.", "The wanted poster came down."),
        "villain-15": ("Gasp!", "Not one um!", "She needs a lie-down. A happy one."),
        "villain-16": ("Convinced.", "Somehow.", "He's checking his own notes for a mistake."),
        "villain-17": ("Better than", "a belly rub.", "Not a growl. He rolled over."),
        "villain-18": ("Honk.", "One happy honk.", "He made you a balloon animal."),
        "villain-19": ("All these years.", "You finally got me.", "“I'll be back. But well done.”"),
        "villain-20": ("Five stars.", "Would attend again.", "“Clear. Steady. Unforgettable.”"),
        "villain-21": ("Actually,", "he couldn't have said it better.", "He tore up the seven pages."),
    ]
}
