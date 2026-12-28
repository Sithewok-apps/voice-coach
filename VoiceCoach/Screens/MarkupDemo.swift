#if DEBUG
import SwiftUI

/// Debug builds launched with `-demoMarkup`: the marked-up words of a made-up take whose recording
/// and word times were copied into the Recordings folder beforehand (`demo-words.json` and
/// `<demoID>.m4a`), to try tapping marks in the simulator, which cannot record a take.
enum MarkupDemo {
    static let id = UUID(uuidString: "00000000-0000-0000-0000-00000000DE70")!
    static let script = "Good evening everyone. Thank you all for coming tonight. I want to tell you a story about the night I almost forgot my speech. Thank you."

    static var isOn: Bool { ProcessInfo.processInfo.arguments.contains("-demoMarkup") }

    static var words: TakeWords? {
        guard let url = TakeAudio.folder?.appendingPathComponent("demo-words.json"),
              let data = try? Data(contentsOf: url),
              let words = try? JSONDecoder().decode([TimedWord].self, from: data) else { return nil }
        return TakeWords(words: words, note: nil)
    }

    static var view: some View {
        MarkedUpView(spoken: words, number: 7, date: Date(), script: script, takeID: id)
    }
}
#endif

#if DEBUG
/// Debug builds launched with `-demoProgress`: the progress card for a made-up speech with eight
/// takes (no saved prints, so the Ums row is left out).
enum ProgressDemo {
    static var isOn: Bool { ProcessInfo.processInfo.arguments.contains("-demoProgress") }

    static var view: some View {
        let totals = [52, 58, 55, 63, 71, 68, 77, 74]
        let steady = [40, 48, 45, 60, 66, 63, 75, 72]
        let times = [168.0, 151, 149, 140, 131, 126, 122, 119]
        let takes = totals.indices.map { i in
            HistoryEntry(id: UUID(), date: Date().addingTimeInterval(Double(i - 8) * 86_400), total: totals[i],
                         scores: [Metric.steadiness.rawValue: steady[i]], duration: times[i], take: nil, piece: "own-demo", extras: nil)
        }
        return ScrollView {
            SpeechProgressCard(progress: SpeechProgress(takes: takes, target: 120), count: takes.count, palette: Theme.nerve)
                .padding(20)
        }
        .stageBackground()
    }
}
#endif
