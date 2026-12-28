import SwiftUI
import UIKit

/// A thin line that fills with the accent gradient as the take runs. `fraction` is 0...1.
struct TakeProgressLine: View {
    let fraction: Double

    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .leading) {
                Capsule().fill(Theme.nerve.hairline)
                Capsule().fill(Theme.gradient).frame(width: geometry.size.width * CGFloat(min(max(fraction, 0), 1)))
            }
        }
        .frame(height: 4)
        .accessibilityHidden(true)
    }
}

/// The line under the record control: what to do now, how long is left, or what went wrong.
struct RecordStatusView: View {
    let phase: Recorder.Phase
    /// The number showing in a countdown, if one is running.
    let countdownLeft: Int?
    /// A One Take that ended without a recording.
    let lost: Bool
    let stopHint: String
    let remaining: Int
    let maxSeconds: Double
    /// One small line for the short messages, beside a small control under The Room.
    var compact = false

    @Environment(\.openURL) private var openURL

    private var palette: Palette { Theme.nerve }

    /// A short status in small capitals: on one line, shrunk to fit, when compact.
    @ViewBuilder
    private func short(_ text: String, _ color: Color) -> some View {
        if compact {
            Text(text).capsLabel(size: 11, tracking: 1.5, color: color).lineLimit(1).minimumScaleFactor(0.7)
        } else {
            Text(text).capsLabel(color: color)
        }
    }

    @ViewBuilder
    var body: some View {
        switch phase {
        case .idle:
            if let countdownLeft {
                short("Starting in \(countdownLeft)", palette.text)
            } else if lost {
                Text("The take was interrupted, so there is nothing to keep. Close, then record again when you are ready.")
                    .font(Theme.body(16, relativeTo: .callout))
                    .multilineTextAlignment(compact ? .leading : .center)
                    .foregroundStyle(Theme.warning)
            } else {
                short("Tap to record · up to \(Int(maxSeconds)) seconds", palette.muted)
            }
        case .starting:
            short("Getting ready…", palette.muted)
        case .recording:
            short("\(stopHint) · \(remaining) seconds left", palette.text)
        case .finishing:
            short("Finishing…", palette.muted)
        case .microphoneDenied:
            VStack(alignment: compact ? .leading : .center, spacing: 10) {
                Text("\(AppConfig.appName) needs the microphone to hear you. Turn it on in iPhone Settings, then come back.")
                    .font(Theme.body(16, relativeTo: .callout))
                    .multilineTextAlignment(compact ? .leading : .center)
                    .foregroundStyle(palette.text)
                Button("Open iPhone Settings") {
                    if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                }
                .buttonStyle(.voiceQuiet)
            }
        case .failed(let message):
            Text(message)
                .font(Theme.body(16, relativeTo: .callout))
                .multilineTextAlignment(compact ? .leading : .center)
                .foregroundStyle(Theme.warning)
        }
    }
}

/// One sentence (or line of verse) of the text being read, with the number of words up to its end.
struct ScriptChunk: Identifiable {
    let id: Int
    let text: String
    let endWord: Int

    /// The scroll anchor for a sentence.
    static func anchor(_ id: Int) -> String { "script-\(id)" }

    /// Cuts a script at line breaks and after sentence-ending punctuation that is followed by a space.
    static func split(_ script: String) -> [ScriptChunk] {
        var pieces: [String] = []
        var current = ""
        for character in script {
            if character == "\n" {
                pieces.append(current)
                current = ""
            } else if character == " ", let last = current.last, last == "." || last == "!" || last == "?" {
                pieces.append(current)
                current = ""
            } else {
                current.append(character)
            }
        }
        pieces.append(current)

        var chunks: [ScriptChunk] = []
        var words = 0
        for piece in pieces {
            let trimmed = piece.trimmingCharacters(in: .whitespacesAndNewlines)
            if trimmed.isEmpty { continue }
            words += trimmed.split(separator: " ").count
            chunks.append(ScriptChunk(id: chunks.count, text: trimmed, endWord: words))
        }
        return chunks
    }
}
