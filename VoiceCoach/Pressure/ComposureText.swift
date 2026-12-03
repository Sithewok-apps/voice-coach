import Foundation

/// The words the Composure panel shows for a result.
extension ComposureResult {
    /// The plain verdict, for example "Held steady" or "Froze for 2.1 s".
    var headline: String {
        switch outcome {
        case .steady: return "Held steady"
        case .spedUp: return "Sped up"
        case .slowedDown: return "Slowed down"
        case .louder: return "Got louder"
        case .quieter: return "Went quieter"
        case .paused: return "Paused for \(ComposureResult.seconds(silence ?? 0))"
        case .froze: return "Froze for \(ComposureResult.seconds(silence ?? 0))"
        case .unknown: return "Not enough to go on"
        }
    }

    /// What the verdict rests on, in one or two plain sentences.
    var detail: String {
        var lines: [String] = []
        switch basis {
        case .none:
            return "There was too little speech in the 4 seconds before or after this card to say what happened."
        case .words:
            if let before, let after, silence == nil {
                lines.append("Pace went from about \(Int(before)) to \(Int(after)) words a minute.")
            }
        case .sound:
            lines.append("No timed words for this take, so this is judged from the sound alone.")
            if let before, let after, silence == nil {
                let change = after - before
                lines.append("Your level changed by \(change >= 0 ? "+" : "−")\(ComposureResult.oneDecimal(abs(change))) dB.")
            }
        }
        if silence != nil {
            if let recovery {
                lines.append("You were speaking again \(ComposureResult.seconds(recovery)) after the card.")
            } else {
                lines.append("You had not started again when the take ended.")
            }
        } else if let recovery {
            lines.append("Back near your earlier pace \(ComposureResult.seconds(recovery)) after the card.")
        } else if outcome == .spedUp || outcome == .slowedDown {
            lines.append("Your pace had not settled back by the end of the take.")
        }
        return lines.joined(separator: " ")
    }

    static func oneDecimal(_ value: Double) -> String {
        String(format: "%.1f", value)
    }

    static func seconds(_ value: Double) -> String {
        oneDecimal(value) + " s"
    }
}
