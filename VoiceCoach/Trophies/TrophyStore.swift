import Combine
import Foundation

/// What one take added to the collection, for the moment on the result.
struct TakeAwards: Equatable {
    var achievements: [Achievement] = []
    var card: ShameCard?
    /// A Won Over card: a villain who turned on the user and was won back by the end.
    var wonOverCard: ShameCard?
    /// Villains who cracked for the first time ever, filling a Rogues' Gallery slot.
    var newRogues: [String] = []

    var isEmpty: Bool { achievements.isEmpty && card == nil && wonOverCard == nil && newRogues.isEmpty }
}

/// Achievements, the Rogues' Gallery, the faces seen in The Room and the Hall of Shame album.
/// Kept on this phone only, in UserDefaults.
@MainActor
final class TrophyStore: ObservableObject {
    struct State: Codable, Equatable {
        var earned: [String: Date] = [:]
        /// Villain id → when they first cracked.
        var cracked: [String: Date] = [:]
        /// Everyone seen on The Room's wall in a saved take.
        var seen: Set<String> = []
        var cards: [ShameCard] = []
        var nextSerial = 1
        /// "piece|villain" for every card ever given on a piece, kept even if the card is removed
        /// (for Redemption Arc).
        var shamedOn: Set<String>? = nil
        /// Won Over cards, with their own numbering. Nil in state saved before they existed.
        var wonOver: [ShameCard]? = nil
        var nextWonOverSerial: Int? = nil

        /// Something saved couldn't be read by this build. Not saved itself.
        var lostSomething = false

        var wonOverCards: [ShameCard] { wonOver ?? [] }
    }

    @Published private(set) var state: State
    /// What was saved, when some of it couldn't be read (a newer build's card, say). Set aside
    /// before the next save writes over it.
    private var unreadable: Data?
    /// Nothing could be read because the phone has not been unlocked since it restarted.
    private var waiting = false
    private var cancellables = Set<AnyCancellable>()
    private let defaults: UserDefaults
    private let key: String

    init(defaults: UserDefaults = AppFolders.defaults, key: String = "trophies") {
        self.defaults = defaults
        self.key = key
        state = State()
        load()
        waiting = defaults.data(forKey: key) == nil && !SavedData.isReadable
        SavedData.mayBeReadable
            .sink { [weak self] in
                guard let self, self.waiting, SavedData.isReadable else { return }
                self.waiting = false
                self.load()
            }
            .store(in: &cancellables)
    }

    private func load() {
        let data = defaults.data(forKey: key)
        let saved = data.flatMap { try? JSONDecoder().decode(State.self, from: $0) }
        state = saved ?? State()
        if let data, saved?.lostSomething ?? true { unreadable = data }
    }

    func isEarned(_ achievement: Achievement) -> Bool { state.earned[achievement.rawValue] != nil }
    func earnedDate(_ achievement: Achievement) -> Date? { state.earned[achievement.rawValue] }

    /// The villains with a slot in the Rogues' Gallery: every villain in The Room.
    static var rogues: [RoomPerson] { RoomLibrary.people.filter(\.isVillain) }
    static var everyone: [RoomPerson] { RoomLibrary.people }

    /// Settles a saved take: its achievements, any newly cracked villains, faces seen and the
    /// Hall of Shame card it earns. `earlier` is every take before this one, oldest first.
    @discardableResult
    func record(entry: HistoryEntry, earlier: [HistoryEntry], finished: Bool) -> TakeAwards {
        var awards = TakeAwards()
        var next = state
        let room = entry.extras?.room

        // Rogues' Gallery and faces seen.
        let beatenClip = Dictionary(uniqueKeysWithValues: Self.rogues.map { ($0.id, $0.beaten) })
        for villain in room?.villains ?? [] where villain.cracked(beaten: beatenClip[villain.id] ?? nil) {
            if next.cracked[villain.id] == nil {
                next.cracked[villain.id] = entry.date
                awards.newRogues.append(villain.id)
            }
        }
        next.seen.formUnion(room?.people ?? [])

        // The card, before Redemption Arc, which looks at earlier cards only.
        let card = ShameCards.make(entry: entry, serial: next.nextSerial)

        var won = AchievementRules.earned(entry: entry, earlier: earlier, finished: finished)
        let rogueIDs = Set(Self.rogues.map(\.id))
        if !rogueIDs.isEmpty, rogueIDs.isSubset(of: Set(next.cracked.keys)) { won.insert(.roguesGallery) }
        let faces = Set(Self.everyone.map(\.id))
        if !faces.isEmpty, faces.isSubset(of: next.seen) { won.insert(.fullHouse) }
        let shamed = next.shamedOn ?? Set(next.cards.compactMap { card in card.pieceID.map { $0 + "|" + card.villainID } })
        if let piece = entry.piece {
            let crackedHere = (room?.villains ?? []).filter { $0.cracked(beaten: beatenClip[$0.id] ?? nil) }.map(\.id)
            if crackedHere.contains(where: { shamed.contains(piece + "|" + $0) }) {
                won.insert(.redemptionArc)
            }
        }

        if let card {
            if let piece = card.pieceID {
                next.shamedOn = shamed.union([piece + "|" + card.villainID])
            }
            next.cards.append(card)
            next.nextSerial += 1
            awards.card = card
        }
        let wonSerial = next.nextWonOverSerial ?? 1
        if let fame = ShameCards.makeWonOver(entry: entry, serial: wonSerial) {
            next.wonOver = next.wonOverCards + [fame]
            next.nextWonOverSerial = wonSerial + 1
            awards.wonOverCard = fame
        }
        for achievement in Achievement.allCases where won.contains(achievement) && next.earned[achievement.rawValue] == nil {
            next.earned[achievement.rawValue] = entry.date
            awards.achievements.append(achievement)
        }

        if next != state {
            state = next
            save()
        }
        return awards
    }

    /// Takes a card out of the album.
    func remove(_ card: ShameCard) {
        state.cards.removeAll { $0.id == card.id }
        state.wonOver?.removeAll { $0.id == card.id }
        save()
    }

    private func save() {
        guard !waiting, let data = try? JSONEncoder().encode(state) else { return }
        if let unreadable {
            let spare = key + ".unreadable"
            // An older copy is not written over.
            defaults.set(unreadable, forKey: defaults.object(forKey: spare) == nil ? spare : spare + "-\(Int(Date().timeIntervalSince1970))")
            self.unreadable = nil
        }
        defaults.set(data, forKey: key)
    }
}

extension TrophyStore.State {
    private enum Keys: String, CodingKey {
        case earned, cracked, seen, cards, nextSerial, shamedOn, wonOver, nextWonOverSerial
    }

    /// Decodes part by part, so one card or field this build can't read doesn't lose the rest.
    init(from decoder: Decoder) throws {
        let box = try decoder.container(keyedBy: Keys.self)
        var lost = false
        func read<T: Decodable>(_ type: T.Type, _ key: Keys) -> T? {
            guard box.contains(key), (try? box.decodeNil(forKey: key)) != true else { return nil }
            guard let value = try? box.decode(type, forKey: key) else {
                lost = true
                return nil
            }
            return value
        }
        func readCards(_ key: Keys) -> [ShameCard]? {
            guard let list = read([Lossy<ShameCard>].self, key) else { return nil }
            let cards = list.compactMap(\.value)
            if cards.count < list.count { lost = true }
            return cards
        }
        earned = read([String: Date].self, .earned) ?? [:]
        cracked = read([String: Date].self, .cracked) ?? [:]
        seen = read(Set<String>.self, .seen) ?? []
        cards = readCards(.cards) ?? []
        shamedOn = read(Set<String>.self, .shamedOn)
        wonOver = readCards(.wonOver)
        // Never below a number already on a card.
        nextSerial = max(read(Int.self, .nextSerial) ?? 1, (cards.map(\.serial).max() ?? 0) + 1)
        nextWonOverSerial = read(Int.self, .nextWonOverSerial) ?? wonOver?.map(\.serial).max().map { $0 + 1 }
        lostSomething = lost
    }

    func encode(to encoder: Encoder) throws {
        var box = encoder.container(keyedBy: Keys.self)
        try box.encode(earned, forKey: .earned)
        try box.encode(cracked, forKey: .cracked)
        try box.encode(seen, forKey: .seen)
        try box.encode(cards, forKey: .cards)
        try box.encode(nextSerial, forKey: .nextSerial)
        try box.encodeIfPresent(shamedOn, forKey: .shamedOn)
        try box.encodeIfPresent(wonOver, forKey: .wonOver)
        try box.encodeIfPresent(nextWonOverSerial, forKey: .nextWonOverSerial)
    }
}

#if DEBUG
extension TrophyStore {
    /// Stands in for a take in demo cards, so the seal shows the sample print.
    static let demoEntryID = UUID(uuidString: "00000000-0000-0000-0000-00000000D3E0")!

    /// Debug builds launched with `-demoTrophies`: a filled-in trophy room to look at in the
    /// simulator, which cannot record a take.
    static func demo() -> TrophyStore {
        let store = TrophyStore(defaults: UserDefaults(suiteName: "demoTrophies") ?? .standard)
        var measures = Measures()
        measures.fillerCount = 11
        measures.fillersPerMinute = 9
        measures.longestPause = 9.2
        measures.longPauseCount = 4
        measures.wordsPerMinute = 212
        let picks: [(String, String, Slip, Int, Bool)] = [
            ("hostilia", "Hostilia", .fillers, 31, false), ("villain-17", "The Chihuahua", .fillers, 38, true),
            ("villain-18", "The Clown", .flat, 44, false), ("villain-20", "The Critic", .rushed, 47, false),
            ("villain-10", "The Judge", .fillers, 41, false), ("villain-21", "The Know-It-All", .flat, 88, true)
        ]
        var state = State()
        for (index, pick) in picks.enumerated() {
            let line = VillainVoices.line(villain: pick.0, slip: pick.2)
            let fill = { (text: String) in ShameCards.fillIn(text, measures: measures) }
            var stats: [[String]] = [["UMS", "11"], ["LONGEST PAUSE", "9.2 s"], ["PACE", "212 wpm"]]
            stats.append(["SCORE", String(pick.3)])
            state.cards.append(ShameCard(
                id: UUID(), serial: 40 + index, date: Date(), entryID: demoEntryID, villainID: pick.0, villainName: pick.1,
                slip: pick.2, stamp: line.stamp, verdict: fill(line.verdict), verdictTwist: fill(line.twist),
                subline: fill(line.sub), stats: stats, color: line.color, rare: pick.4, pieceID: nil, total: pick.3))
        }
        state.nextSerial = 40 + picks.count
        let fame: [(String, String, Slip, Int)] = [("villain-10", "The Judge", .fillers, 84), ("villain-17", "The Chihuahua", .freeze, 91)]
        state.wonOver = fame.enumerated().map { index, pick in
            let line = VillainVoices.wonOver(villain: pick.0)
            return ShameCard(
                id: UUID(), serial: 1 + index, date: Date(), entryID: demoEntryID, villainID: pick.0, villainName: pick.1,
                slip: pick.2, stamp: line.stamp, verdict: line.verdict, verdictTwist: line.twist, subline: line.sub,
                stats: [["UMS", "1"], ["LONGEST PAUSE", "1.2 s"], ["PACE", "148 wpm"], ["SCORE", String(pick.3)]],
                color: line.color, rare: pick.3 >= 90, pieceID: nil, total: pick.3, wonOver: true)
        }
        state.nextWonOverSerial = 1 + fame.count
        for id in ["hostilia", "villain-17", "villain-18", "villain-20", "villain-2", "villain-5"] { state.cracked[id] = Date() }
        state.seen = Set(RoomLibrary.people.prefix(34).map(\.id))
        for achievement in [Achievement.umAvalanche, .boredHostilia, .lateRehearsal, .methodActor] {
            state.earned[achievement.rawValue] = Date()
        }
        store.state = state
        return store
    }
}
#endif
