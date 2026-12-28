import SwiftUI

/// A take's marks laid over the text that was read: the user's own words, with fillers dropped in
/// where they were said, rushed words underlined, pauses shown (useful ones praised) and the
/// words that were not heard greyed out.
struct ScriptMarks: Equatable {
    enum Mark: Equatable {
        /// A word of the script that was heard. `rushed` when it fell in a rushed stretch.
        case word(String, rushed: Bool)
        /// A word of the script that was not heard: skipped, or missed by the phone.
        case missed(String)
        /// A filler said between the script's words.
        case filler(String)
        case pause(Double, MarkedTake.PauseKind)
    }

    let marks: [Mark]
    /// When each mark happened in the take (see `MarkedTake.times`); nil for a word not heard, and
    /// all nil when the take has no word timing.
    var times: [Double?] = []
    let heard: Int
    let total: Int

    /// Words that count as the same: lower case, letters and digits only, and a number written in
    /// digits spelled out, so "25" said matches "twenty-five" written.
    static func key(_ word: String) -> String {
        let plain = String(word.lowercased().filter { $0.isLetter || $0.isNumber })
        if !plain.isEmpty, plain.count <= 9, plain.allSatisfy(\.isASCII), let number = Int(plain),
           let spelled = speller.string(from: NSNumber(value: number)) {
            return String(spelled.lowercased().filter(\.isLetter))
        }
        return plain
    }

    private static let speller: NumberFormatter = {
        let formatter = NumberFormatter()
        formatter.locale = Locale(identifier: "en_US")
        formatter.numberStyle = .spellOut
        return formatter
    }()

    /// Lines the heard words up with the script by the best overall match (the longest run of
    /// words in common, in order), so a stray or misheard word never throws the rest out, and a
    /// skipped stretch is picked up again where the speaker came back in. A script word may also
    /// match two heard words together ("well-known" heard as "well known").
    static func align(script: String, take: MarkedTake) -> ScriptMarks {
        let words = script.split(whereSeparator: \.isWhitespace).map(String.init)
        let keys = words.map(key)
        let counted = keys.indices.filter { !keys[$0].isEmpty }

        // The heard words the script is matched against, by their place in the take.
        var heardKeys: [String] = []
        var heardAt: [Int] = []
        for (index, piece) in take.pieces.enumerated() {
            if case .word(let text, let filler, _) = piece, !filler {
                let wanted = key(text)
                if !wanted.isEmpty { heardKeys.append(wanted); heardAt.append(index) }
            }
        }

        // Best match from script word i and heard word j onward, filled from the end.
        let n = counted.count, m = heardKeys.count
        let width = m + 1
        var best = [Int32](repeating: 0, count: (n + 1) * width)
        func pair(_ i: Int, _ j: Int) -> Bool {
            j + 1 < m && keys[counted[i]] == heardKeys[j] + heardKeys[j + 1]
        }
        if n > 0 && m > 0 {
            for i in stride(from: n - 1, through: 0, by: -1) {
                for j in stride(from: m - 1, through: 0, by: -1) {
                    var value = max(best[(i + 1) * width + j], best[i * width + j + 1])
                    if keys[counted[i]] == heardKeys[j] { value = max(value, best[(i + 1) * width + j + 1] + 1) }
                    if pair(i, j) { value = max(value, best[(i + 1) * width + j + 2] + 1) }
                    best[i * width + j] = value
                }
            }
        }
        // Which script word each matched heard word stands for (the second of a pair gets none).
        var matchOf: [Int: Int] = [:]
        var i = 0, j = 0
        while i < n && j < m {
            let here = best[i * width + j]
            if keys[counted[i]] == heardKeys[j] && here == best[(i + 1) * width + j + 1] + 1 {
                matchOf[heardAt[j]] = counted[i]; i += 1; j += 1
            } else if pair(i, j) && here == best[(i + 1) * width + j + 2] + 1 {
                matchOf[heardAt[j]] = counted[i]; i += 1; j += 2
            } else if best[(i + 1) * width + j] >= best[i * width + j + 1] {
                i += 1
            } else {
                j += 1
            }
        }

        var marks: [Mark] = []
        var times: [Double?] = []
        var next = 0
        var heard = 0
        for (index, piece) in take.pieces.enumerated() {
            let time: Double? = index < take.times.count ? take.times[index] : nil
            switch piece {
            case .pause(let seconds, let kind):
                // A pause before the first word or after the end is not between words.
                if next > 0 && next < words.count { marks.append(.pause(seconds, kind)); times.append(time) }
            case .word(let text, let filler, let rushed):
                if filler {
                    marks.append(.filler(text))
                    times.append(time)
                    continue
                }
                guard let found = matchOf[index] else { continue }
                for skipped in next..<found where !keys[skipped].isEmpty { marks.append(.missed(words[skipped])); times.append(nil) }
                marks.append(.word(words[found], rushed: rushed))
                times.append(time)
                heard += 1
                next = found + 1
            }
        }
        for rest in next..<words.count where !keys[rest].isEmpty { marks.append(.missed(words[rest])); times.append(nil) }
        return ScriptMarks(marks: marks, times: times, heard: heard, total: counted.count)
    }

    /// `playable` links every mark (filler, rushed word, pause) to those few seconds of the take.
    func text(palette: Palette, playable: Bool = false) -> AttributedString {
        var out = AttributedString()
        for (index, mark) in marks.enumerated() {
            let time = playable && index < times.count ? times[index] : nil
            switch mark {
            case .word(let word, let rushed):
                var part = MarkupText.word(word, filler: false, rushed: rushed, palette: palette)
                if rushed { MarkClip.attach(to: &part, at: time, length: 0) }
                out.append(part)
            case .filler(let word):
                var part = MarkupText.word(word, filler: true, rushed: false, palette: palette)
                MarkClip.attach(to: &part, at: time, length: 0)
                out.append(part)
            case .missed(let word):
                var part = AttributedString(word)
                part.swiftUI.foregroundColor = palette.muted.opacity(0.7)
                part.swiftUI.strikethroughStyle = Text.LineStyle.single
                out.append(part)
            case .pause(let seconds, let kind):
                var part = MarkupText.pause(seconds, kind: kind, palette: palette)
                MarkClip.attach(to: &part, at: time, length: seconds)
                out.append(part)
            }
            out.append(AttributedString(" "))
        }
        return out
    }
}
