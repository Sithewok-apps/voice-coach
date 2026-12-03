import Foundation

/// A named character for a take, chosen by fixed rules from what was measured (see `assign`).
/// The descriptions only say things the measurements support. No invented statistics.
enum VoiceType: String, CaseIterable, Sendable {
    case firecracker, storyteller, spark, sage, velvet, anchor, navigator, diplomat

    // The thresholds behind the rules, in one place so they can be tuned.
    /// Pitch spread (standard deviation in semitones) from which a voice counts as lively.
    static let livelySemitones = 2.5
    /// Pitch spread under which a voice counts as even.
    static let evenSemitones = 1.5
    static let fastWordsPerMinute = 165.0
    static let slowWordsPerMinute = 120.0
    static let gentleWordsPerMinute = 140.0
    /// Share of speaking time spent in pauses from which a slow speaker counts as deliberate.
    static let roomyPauseShare = 0.15
    static let steadyScore = 75
    static let fewFillersPerMinute = 2.0

    var name: String {
        switch self {
        case .firecracker: return "The Firecracker"
        case .storyteller: return "The Storyteller"
        case .spark: return "The Spark"
        case .sage: return "The Sage"
        case .velvet: return "The Velvet"
        case .anchor: return "The Anchor"
        case .navigator: return "The Navigator"
        case .diplomat: return "The Diplomat"
        }
    }

    /// One or two flattering sentences that are true to the rule that picked this type.
    var summary: String {
        switch self {
        case .firecracker:
            return "Quick and full of movement. Your words came fast and your pitch travelled a long way, which gives a take real energy."
        case .storyteller:
            return "Your pitch rises and falls a lot. That movement is what keeps a story alive and a listener following."
        case .spark:
            return "You speak quickly and keep things moving. This take had real pace and drive."
        case .sage:
            return "Unhurried, with real pauses between thoughts. You leave room for an idea to land before the next one."
        case .velvet:
            return "Smooth and even. Your pitch stayed close to home, which gives a calm, settled sound."
        case .anchor:
            return "Even loudness and well-placed pauses. This take was composed and easy to follow."
        case .navigator:
            return "Direct and tidy. Very few filler words made it into this take, so each point arrived clean."
        case .diplomat:
            return "Balanced. Nothing we measured in this take was pushed to an extreme, which makes for an even, easy listen."
        }
    }

    /// One thing to try next.
    var growthTip: String {
        switch self {
        case .firecracker:
            return "Give your best line some room: slow down for one sentence and pause after it."
        case .storyteller:
            return "Land your key sentence on silence: stop for one full beat right after it."
        case .spark:
            return "Add colour: lift your pitch on the one word that matters most in each sentence."
        case .sage:
            return "Keep the pauses, but move a little faster inside each phrase so the energy holds."
        case .velvet:
            return "Pick one key word in each sentence and lift your pitch on it to add shape."
        case .anchor:
            return "Let your pitch move a touch more, so steady never turns into flat."
        case .navigator:
            return "Work on evenness next: keep your loudness level right to the end of each sentence."
        case .diplomat:
            return "Exaggerate one thing, a longer pause or a bigger pitch lift, and see how the take changes."
        }
    }

    /// The rules, checked in this order; the first that fits wins. A measurement that was skipped
    /// (nil) never satisfies a rule, so a take with no transcript can only be a Storyteller, Velvet,
    /// Anchor or Diplomat.
    /// 1. Firecracker: lively pitch (≥ 2.5 st) and fast (≥ 165 wpm).
    /// 2. Storyteller: lively pitch.
    /// 3. Spark: fast.
    /// 4. Sage: slow (< 120 wpm) with at least 15% of the time in pauses.
    /// 5. Velvet: even pitch (< 1.5 st) and not quick (< 140 wpm, or pace unknown).
    /// 6. Anchor: Steadiness score of 75 or more.
    /// 7. Navigator: 2 fillers a minute or fewer.
    /// 8. Diplomat: everything else.
    static func assign(measures: Measures, scores: [Metric: Int]) -> VoiceType {
        let spread = measures.pitchSemitoneSD
        let pace = measures.wordsPerMinute
        let lively = spread.map { $0 >= livelySemitones } ?? false
        let fast = pace.map { $0 >= fastWordsPerMinute } ?? false

        if lively && fast { return .firecracker }
        if lively { return .storyteller }
        if fast { return .spark }
        if let pace, pace < slowWordsPerMinute, measures.pauseShare >= roomyPauseShare { return .sage }
        if let spread, spread < evenSemitones, (pace ?? 0) < gentleWordsPerMinute { return .velvet }
        if let steadiness = scores[.steadiness], steadiness >= steadyScore { return .anchor }
        if let fillers = measures.fillersPerMinute, fillers <= fewFillersPerMinute { return .navigator }
        return .diplomat
    }

    /// Where the voice sat in the speaking range, in plain words. Pitch level never changes the type
    /// (that would mostly sort people by sex); it only adds this line. Nil when pitch wasn't measured.
    static func registerLine(medianHz: Double?) -> String? {
        guard let medianHz, medianHz > 0 else { return nil }
        let hertz = Int(medianHz.rounded())
        if medianHz < 130 { return "Your pitch sat low in the speaking range, around \(hertz) Hz." }
        if medianHz < 200 { return "Your pitch sat in the middle of the speaking range, around \(hertz) Hz." }
        return "Your pitch sat high in the speaking range, around \(hertz) Hz."
    }
}

extension Analysis {
    /// The voice type for this take. Same take, same type.
    var voiceType: VoiceType { VoiceType.assign(measures: measures, scores: scores) }
}
