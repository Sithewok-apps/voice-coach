import Foundation

/// A named character for a take, chosen by fixed rules from what was measured (`VoiceTypeRules.swift`).
/// Sixteen types in three tiers. The tier is a design choice set by thresholds, not a statistic:
/// nothing leaves the phone, so the app has no idea how common any type is and never says so.
enum VoiceType: String, CaseIterable, Sendable {
    // Common: cover most takes and should be stable from one take to the next.
    case firecracker, storyteller, spark, sage, velvet, anchor, navigator, diplomat
    // Rare: one measurement at an extreme.
    case auctioneer, metronome, rollercoaster, sphinx
    // Very rare: several extremes at once.
    case siren, oracle, phoenix, kraken

    enum Tier: String, Sendable {
        case common, rare, veryRare

        /// The small label on the result. Common types carry none.
        var label: String? {
            switch self {
            case .common: return nil
            case .rare: return "Rare"
            case .veryRare: return "Very rare"
            }
        }
    }

    var tier: Tier {
        switch self {
        case .firecracker, .storyteller, .spark, .sage, .velvet, .anchor, .navigator, .diplomat: return .common
        case .auctioneer, .metronome, .rollercoaster, .sphinx: return .rare
        case .siren, .oracle, .phoenix, .kraken: return .veryRare
        }
    }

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
        case .auctioneer: return "The Auctioneer"
        case .metronome: return "The Metronome"
        case .rollercoaster: return "The Rollercoaster"
        case .sphinx: return "The Sphinx"
        case .siren: return "The Siren"
        case .oracle: return "The Oracle"
        case .phoenix: return "The Phoenix"
        case .kraken: return "The Kraken"
        }
    }

    /// Names that were used once and are gone, mapped to the nearest current type, so a take saved
    /// under an old name still opens.
    private static let retired: [String: VoiceType] = [
        "whisper": .velvet,
        "dragon": .kraken
    ]

    /// The type saved with a take. An unknown name falls back to the Diplomat (the "everything else" type).
    init(saved name: String) {
        self = VoiceType(rawValue: name) ?? VoiceType.retired[name] ?? .diplomat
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
