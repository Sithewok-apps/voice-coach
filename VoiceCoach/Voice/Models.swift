import Foundation

/// The five parts of the Voice Score.
enum Metric: String, CaseIterable, Codable, Identifiable, Sendable {
    case pace, fillers, expression, steadiness, clarity

    var id: String { rawValue }

    var title: String {
        switch self {
        case .pace: return "Pace"
        case .fillers: return "Fillers"
        case .expression: return "Expression"
        case .steadiness: return "Steadiness"
        case .clarity: return "Clarity"
        }
    }

    /// One line on what the number means.
    var blurb: String {
        switch self {
        case .pace: return "How fast you speak, in words per minute."
        case .fillers: return "How often \"um\" and \"uh\" slip in."
        case .expression: return "How much your pitch moves, so you don't sound flat."
        case .steadiness: return "Your pauses and how even your loudness is."
        case .clarity: return "How easily the phone recognised your words. Shown for interest; it isn't part of the score."
        }
    }

    var symbol: String {
        switch self {
        case .pace: return "speedometer"
        case .fillers: return "ellipsis.bubble"
        case .expression: return "waveform"
        case .steadiness: return "pause.circle"
        case .clarity: return "checkmark.seal"
        }
    }

    /// True for the scores that need the on-device transcript.
    var needsTranscript: Bool {
        switch self {
        case .pace, .fillers, .clarity: return true
        case .expression, .steadiness: return false
        }
    }
}

/// One recognised word with its timing and how sure the recogniser was (0 when unknown).
struct SpokenWord: Sendable, Equatable {
    let text: String
    let start: Double
    let duration: Double
    let confidence: Double
}

/// Everything captured from one take. It is the only input to the analysis, so the same
/// `Recording` always gives the same score.
struct Recording: Sendable {
    let samples: [Float]
    let sampleRate: Double
    /// Nil when there is no transcript (speech recognition denied, unavailable or not on-device).
    let words: [SpokenWord]?
    /// Why there is no transcript, in words the user can read.
    let transcriptNote: String?
    /// The take was cut short by something other than the user (a call, a microphone change).
    var endedEarly = false

    var duration: Double { sampleRate > 0 ? Double(samples.count) / sampleRate : 0 }
}

/// The raw measurements behind the scores. Saved with each take so its result can be opened again.
struct Measures: Sendable, Equatable, Codable {
    var speakingSeconds: Double = 0
    var wordCount: Int?
    var wordsPerMinute: Double?
    var fillerCount: Int?
    var fillersPerMinute: Double?
    var pitchSemitoneSD: Double?
    var medianPitchHz: Double?
    var pauseCount = 0
    var longPauseCount = 0
    var longestPause: Double = 0
    var pauseShare: Double = 0
    var loudnessSD: Double?
    var confidence: Double?

    // How the take is shaped over time (from `TakeShape`). These pick the rarer voice types and
    // shape the print; no score uses them. Optional, so anything added later still decodes.
    /// Level of the loud frames in dBFS.
    var loudLevelDB: Double?
    /// Stretches of speech between pauses.
    var phraseCount: Int?
    /// Spread of phrase lengths divided by their mean. 0 means every phrase was the same length.
    var phraseSpread: Double?
    /// Speech level in the last third of the take minus the first third, in dB.
    var loudnessRiseDB: Double?
    /// Mean pitch in the last third minus the first third, in semitones.
    var pitchRiseSemitones: Double?
    /// Pitch spread (standard deviation in semitones) within the first and the last third.
    var earlySemitoneSD: Double?
    var lateSemitoneSD: Double?
}

/// The result of analysing one recording.
struct Analysis: Sendable, Equatable {
    let total: Int
    /// Only the scores that could be measured.
    let scores: [Metric: Int]
    /// Tells the user which scores were skipped and why. Nil when all five were measured.
    let skipNote: String?
    let measures: Measures
    let duration: Double
    /// What the voiceprint drawing is made from.
    let voiceprint: VoiceprintData
    /// The words of the take with their timing, for the marked-up view. Nil for a take saved before
    /// words were kept.
    let spoken: TakeWords?

    /// The same result with one more note for the user, first.
    func noting(_ note: String) -> Analysis {
        Analysis(total: total, scores: scores, skipNote: [note, skipNote].compactMap { $0 }.joined(separator: " "),
                 measures: measures, duration: duration, voiceprint: voiceprint, spoken: spoken)
    }

    /// Measured scores, in the fixed display order.
    var available: [Metric] { Metric.allCases.filter { scores[$0] != nil } }
    var skipped: [Metric] { Metric.allCases.filter { scores[$0] == nil } }
}

enum AnalysisFailure: Error, Equatable, Sendable {
    case tooShort
    case noSpeech
    /// Too few recognised words for a fair total. Carries the recogniser's own reason, when there is one.
    case fewWords(String?)
    /// The classifier heard music, humming, singing or machine noise more than speech.
    case notSpeech
    /// Words were heard, but a part of the total (usually Expression) couldn't be measured.
    case cantFollowVoice

    var message: String {
        switch self {
        case .tooShort:
            return "That was a bit short. Please keep talking for at least \(Int(Analyzer.minimumSeconds)) seconds so there's enough to measure."
        case .noSpeech:
            return "We couldn't hear enough speech. Hold the phone a little closer, find a quieter spot and try again."
        case .fewWords(let reason):
            if let reason { return "We couldn't score this take. \(reason)" }
            return "We couldn't make out enough words to give a fair score. Speak a little closer to the phone, keep going for the whole take and try again."
        case .notSpeech:
            return "That sounded more like music, humming or background noise than speech, so there's no score this time. Find a quieter spot and talk to the phone."
        case .cantFollowVoice:
            return "We heard your words but couldn't follow your voice clearly enough to score every part. A quieter room and holding the phone a little closer usually helps."
        }
    }
}
