import SwiftUI

/// Turns a marked take into one flowing piece of styled text, and supplies the legend's samples
/// in exactly the same styles.
enum MarkupText {
    static let size: CGFloat = 19

    static func build(_ take: MarkedTake, palette: Palette) -> AttributedString {
        var out = AttributedString()
        for piece in take.pieces {
            switch piece {
            case .word(let text, let filler, let rushed):
                out.append(word(text, filler: filler, rushed: rushed, palette: palette))
            case .pause(let seconds, let kind):
                out.append(pause(seconds, kind: kind, palette: palette))
            }
            out.append(AttributedString(" "))
        }
        return out
    }

    static func word(_ text: String, filler: Bool, rushed: Bool, palette: Palette) -> AttributedString {
        var part = AttributedString(text)
        part.swiftUI.foregroundColor = palette.text
        if filler {
            part.swiftUI.backgroundColor = palette.red.opacity(palette.isNight ? 0.5 : 0.22)
            part.swiftUI.font = Theme.body(size, semibold: true)
        }
        if rushed { part.swiftUI.underlineStyle = Text.LineStyle.single }
        return part
    }

    /// "/ 0.8s" for a pause, "// 3.1s" for a freeze, in label lettering.
    static func pause(_ seconds: Double, kind: MarkedTake.PauseKind, palette: Palette) -> AttributedString {
        let length = String(format: "%.1fs", seconds)
        var part = AttributedString(kind == .freeze ? "// " + length : "/ " + length)
        part.swiftUI.font = Theme.label(13, relativeTo: .footnote, bold: kind != .longer)
        switch kind {
        case .useful: part.swiftUI.foregroundColor = Theme.good
        case .longer: part.swiftUI.foregroundColor = palette.muted
        case .freeze: part.swiftUI.foregroundColor = palette.redText
        }
        return part
    }
}

/// The three counts over the marked-up words, as a ruled row in label lettering.
struct MarkupCounts: View {
    let take: MarkedTake
    /// Free plan: the counts are part of Pro and show as "—".
    let locked: Bool
    let palette: Palette

    private func shown(_ count: Int, needsTiming: Bool) -> String {
        if locked || (needsTiming && !take.hasTiming) { return "—" }
        return String(count)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            VStack(spacing: 0) {
                Rule(color: palette.rule)
                HStack(spacing: 0) {
                    cell("Fillers", shown(take.fillerCount, needsTiming: false), first: true)
                    Rectangle().fill(palette.rule).frame(width: 2)
                    cell("Rushed", shown(take.rushedCount, needsTiming: true), first: false)
                    Rectangle().fill(palette.rule).frame(width: 2)
                    cell("Pauses", shown(take.pauseCount, needsTiming: true), first: false)
                }
                .fixedSize(horizontal: false, vertical: true)
                Rule(color: palette.rule)
            }
            if !locked, take.hasTiming, take.pauseCount > 0 {
                Text("\(take.usefulPauses) useful · \(take.freezes) long \(take.freezes == 1 ? "freeze" : "freezes")")
                    .capsLabel(size: 11, tracking: 1.5, color: palette.muted)
            }
        }
    }

    private func cell(_ title: String, _ value: String, first: Bool) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(title)
                .capsLabel(size: 10, tracking: 1.5, color: palette.muted)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(value)
                .font(Theme.display(24, relativeTo: .title2))
                .foregroundStyle(value == "—" ? palette.muted : palette.text)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
        }
        .padding(.vertical, 12)
        .padding(.leading, first ? 0 : 12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(value == "—" ? "\(title): not shown" : "\(title): \(value)")
    }
}

/// What each mark means, shown with the mark itself.
struct MarkupLegend: View {
    let palette: Palette
    /// False when the take has no word timing, so only the filler mark applies.
    let showsTiming: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            row(MarkupText.word("um", filler: true, rushed: false, palette: palette), "A filler word")
            if showsTiming {
                row(MarkupText.word("fast", filler: false, rushed: true, palette: palette),
                    "A rushed stretch: \(Int(Markup.rushedAbove)) words a minute or more, or well above your own average")
                row(MarkupText.pause(0.8, kind: .useful, palette: palette), "A pause that helps (0.4 to 1.5 seconds)")
                row(MarkupText.pause(3.1, kind: .freeze, palette: palette), "A long freeze (over 2.5 seconds)")
            }
        }
        .accessibilityElement(children: .combine)
    }

    private func row(_ sample: AttributedString, _ meaning: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Text(sample)
                .font(Theme.body(15, relativeTo: .subheadline))
                .frame(width: 64, alignment: .leading)
            Text(meaning)
                .font(Theme.body(14, relativeTo: .footnote))
                .foregroundStyle(palette.soft)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}
