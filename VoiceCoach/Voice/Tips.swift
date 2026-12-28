import Foundation

/// One plain-language tip for one sub-score.
struct CoachTip: Identifiable, Equatable {
    let metric: Metric
    let text: String

    var id: String { metric.rawValue }
}

/// Rule-based tips: one per weak sub-score (under `Scoring.weakBelow`). No randomness.
enum Tips {
    static func tips(for analysis: Analysis) -> [CoachTip] {
        var out: [CoachTip] = []
        for metric in analysis.available {
            guard let score = analysis.scores[metric], score < Scoring.weakBelow else { continue }
            out.append(CoachTip(metric: metric, text: tip(for: metric, measures: analysis.measures)))
        }
        return out
    }

    /// A short line for the top of the result screen.
    static func headline(for analysis: Analysis) -> String {
        switch analysis.total {
        case 85...: return "Clear and confident. Keep it up."
        case 70..<85: return "A solid take, with a little room to polish."
        case 50..<70: return "A good start. A few small habits will lift this."
        default: return "Everyone starts somewhere. Pick one tip and try again."
        }
    }

    /// The tip for one metric, worded for the direction it was off in.
    static func tip(for metric: Metric, measures: Measures) -> String {
        switch metric {
        case .pace:
            let wpm = Int((measures.wordsPerMinute ?? 0).rounded())
            if wpm > 175 {
                return "You spoke at about \(wpm) words a minute, which is quick. Aim for about 110 to 175: finish each sentence, breathe, then start the next."
            }
            return "You spoke at about \(wpm) words a minute, which is on the slow side. Aim for about 110 to 175: keep your pauses, but move through each phrase without stopping mid-thought."
        case .fillers:
            let count = measures.fillerCount ?? 0
            return "We counted \(count) filler \(count == 1 ? "word" : "words"). When you feel one coming, close your mouth and pause instead. A short silence sounds more confident than \"um\"."
        case .expression:
            return "Your pitch stayed fairly flat. Pick one important word in each sentence and lift your voice on it, then let the end of the sentence come down."
        case .steadiness:
            if measures.longPauseCount > Scoring.freeLongPauses {
                let seconds = Int(measures.longestPause.rounded())
                return "There were \(measures.longPauseCount) long pauses, the longest about \(seconds) seconds. One or two are fine for effect, but try to keep most pauses under two seconds. Knowing your next point helps."
            }
            if measures.pauseShare > 0.30 {
                return "Pauses took up a lot of this take. Try linking a few more words together before each stop."
            }
            if measures.pauseShare < 0.08, (measures.loudnessSD ?? 0) <= 5 {
                return "You hardly paused. Add a short breath at each full stop and comma. It gives listeners time to keep up."
            }
            return "Your loudness rose and fell quite a bit. Take a full breath before each sentence and keep the same energy through to its last word."
        case .clarity:
            return "The phone had trouble with some words. That can be the room, the microphone or names it doesn't know, so it isn't part of your score. If you want crisper words, open your mouth a little more and finish the ends of words."
        }
    }
}
