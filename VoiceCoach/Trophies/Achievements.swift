import Foundation

/// The in-app achievements (no Game Center yet). Some are secret: their name stays hidden until
/// they are earned.
enum Achievement: String, CaseIterable, Codable, Identifiable, Sendable {
    // Beating villains
    case roguesGallery, redemptionArc, boredHostilia, survivedNightmare, silenceChihuahua
    // Proud of your shame
    case umAvalanche, statue, auctioneer, whisperMode
    // Voice print collecting
    case starburst, robotMode
    // Moments
    case plotTwist, lateRehearsal, methodActor, fullHouse

    var id: String { rawValue }

    var title: String {
        switch self {
        case .roguesGallery: return "Rogues' Gallery"
        case .redemptionArc: return "Redemption Arc"
        case .boredHostilia: return "Bored Hostilia"
        case .survivedNightmare: return "Survived the Nightmare"
        case .silenceChihuahua: return "Silence the Chihuahua"
        case .umAvalanche: return "Um Avalanche"
        case .statue: return "The Statue"
        case .auctioneer: return "The Auctioneer"
        case .whisperMode: return "Whisper Mode"
        case .starburst: return "Starburst"
        case .robotMode: return "Robot Mode"
        case .plotTwist: return "Plot Twist"
        case .lateRehearsal: return "3 a.m. Rehearsal"
        case .methodActor: return "Method Actor"
        case .fullHouse: return "Full House"
        }
    }

    /// How to earn it, shown once it is earned or, for one that isn't secret, as the goal.
    var detail: String {
        switch self {
        case .roguesGallery: return "Make every villain crack at least once."
        case .redemptionArc: return "Beat a villain on the same piece they once gave you a Hall of Shame card for."
        case .boredHostilia: return "A take so clean that Hostilia got bored waiting for a slip."
        case .survivedNightmare: return "Finish a take with five or more villains in the room."
        case .silenceChihuahua: return "Finish a take with the Chihuahua in the room without setting him off."
        case .umAvalanche: return "Thirty or more ums in one take."
        case .statue: return "A pause of more than 15 seconds."
        case .auctioneer: return "Speak faster than 220 words a minute."
        case .whisperMode: return "Your quietest take on record."
        case .starburst: return "A very expressive take, with a print to match."
        case .robotMode: return "A take so flat its print is almost a perfect circle."
        case .plotTwist: return "Your worst take ever, then your best ever straight after."
        case .lateRehearsal: return "Record a take after midnight."
        case .methodActor: return "Take the same piece ten times."
        case .fullHouse: return "See every face in The Room at least once."
        }
    }

    var symbol: String {
        switch self {
        case .roguesGallery: return "person.3.sequence.fill"
        case .redemptionArc: return "arrow.uturn.up"
        case .boredHostilia: return "zzz"
        case .survivedNightmare: return "moon.stars.fill"
        case .silenceChihuahua: return "pawprint.fill"
        case .umAvalanche: return "snowflake"
        case .statue: return "figure.stand"
        case .auctioneer: return "hammer.fill"
        case .whisperMode: return "speaker.wave.1.fill"
        case .starburst: return "sparkles"
        case .robotMode: return "circle"
        case .plotTwist: return "arrow.up.right"
        case .lateRehearsal: return "moon.fill"
        case .methodActor: return "theatermasks.fill"
        case .fullHouse: return "square.grid.3x3.fill"
        }
    }

    /// Hidden until earned.
    var isSecret: Bool {
        switch self {
        case .boredHostilia, .plotTwist, .lateRehearsal, .robotMode: return true
        default: return false
        }
    }

    enum Group: String, CaseIterable {
        case villains = "Beating villains"
        case shame = "Proud of your shame"
        case prints = "Voice print collecting"
        case moments = "Moments"
    }

    var group: Group {
        switch self {
        case .roguesGallery, .redemptionArc, .boredHostilia, .survivedNightmare, .silenceChihuahua: return .villains
        case .umAvalanche, .statue, .auctioneer, .whisperMode: return .shame
        case .starburst, .robotMode: return .prints
        case .plotTwist, .lateRehearsal, .methodActor, .fullHouse: return .moments
        }
    }
}

/// What one saved take earns, worked out from the take, the takes before it and what has been
/// collected so far. Pure, so it can be checked without the app.
enum AchievementRules {
    static let chihuahua = "villain-17"
    static let hostilia = "hostilia"

    /// Everything the take itself qualifies for. Collection achievements (Rogues' Gallery, Full
    /// House, Redemption Arc) are settled by `TrophyStore`, which knows the collection.
    static func earned(entry: HistoryEntry, earlier: [HistoryEntry], finished: Bool,
                       calendar: Calendar = .current) -> Set<Achievement> {
        var out: Set<Achievement> = []
        let measures = entry.take?.measures
        let villains = entry.extras?.room?.villains ?? []

        if villains.contains(where: { $0.id == hostilia && ($0.clips ?? []).contains(RoomPerson.bored) }) {
            out.insert(.boredHostilia)
        }
        if finished, villains.count >= 5 { out.insert(.survivedNightmare) }
        if finished, let dog = villains.first(where: { $0.id == chihuahua }), !dog.reacted, !(dog.clips ?? []).contains("growl") {
            out.insert(.silenceChihuahua)
        }

        if let measures {
            if (measures.fillerCount ?? 0) >= 30 { out.insert(.umAvalanche) }
            if measures.longestPause > 15 { out.insert(.statue) }
            if (measures.wordsPerMinute ?? 0) > 220 { out.insert(.auctioneer) }
            // Quieter than every earlier take, with at least three to compare and real speech.
            if let level = measures.loudLevelDB, measures.speakingSeconds >= 10 {
                let others = earlier.compactMap { $0.take?.measures.loudLevelDB }
                if others.count >= 3, level < (others.min() ?? level) { out.insert(.whisperMode) }
            }
        }

        if let expression = entry.score(.expression) {
            if expression >= 95 { out.insert(.starburst) }
            if expression <= 10 { out.insert(.robotMode) }
        }

        // The take before was the worst so far; this one beats every earlier take.
        if earlier.count >= 3, let previous = earlier.last {
            let totals = earlier.map(\.total)
            if previous.total == totals.min(), entry.total > (totals.max() ?? Int.max) { out.insert(.plotTwist) }
        }

        let hour = calendar.component(.hour, from: entry.date)
        if hour < 5 { out.insert(.lateRehearsal) }

        if let piece = entry.piece, earlier.filter({ $0.piece == piece }).count + 1 >= 10 {
            out.insert(.methodActor)
        }
        return out
    }

    /// A take ran its course: to the time limit; for a piece read aloud, to (nearly) the end of the
    /// text; otherwise (a prompt or a Stage take) for at least 20 seconds and most of the time
    /// allowed. Only saved takes are judged, so a cancelled take never counts.
    static func finished(duration: Double, maxSeconds: Double, wordsSpoken: Int?, scriptWords: Int?) -> Bool {
        if duration >= maxSeconds - 1.5 { return true }
        if let scriptWords, scriptWords > 0 {
            guard let wordsSpoken else { return false }
            return Double(wordsSpoken) >= Double(scriptWords) * 0.9
        }
        return duration >= max(20, maxSeconds * 0.6)
    }
}
