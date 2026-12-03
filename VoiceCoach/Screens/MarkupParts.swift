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
            part.swiftUI.backgroundColor = palette.pink.opacity(0.35)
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
        case .freeze: part.swiftUI.foregroundColor = palette.pink
        }
        return part
    }
}

/// The three counts over the marked-up words, as a ruled row in label lettering.
struct MarkupCounts: View {
    let take: MarkedTake
    /// Free: the counts are locked and show as "—".
    let locked: Bool
    let palette: Palette

    private func shown(_ count: Int, needsTiming: Bool) -> String {
        if locked || (needsTiming && !take.hasTiming) { return "—" }
        return String(count)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                cell("Fillers", shown(take.fillerCount, needsTiming: false))
                cell("Rushed", shown(take.rushedCount, needsTiming: true))
                cell("Pauses", shown(take.pauseCount, needsTiming: true))
            }
            .fixedSize(horizontal: false, vertical: true)
            if !locked, take.hasTiming, take.pauseCount > 0 {
                Text("\(take.usefulPauses) useful · \(take.freezes) long \(take.freezes == 1 ? "freeze" : "freezes")")
                    .capsLabel(size: 11, tracking: 1.5, color: palette.muted)
            }
        }
    }

    private func cell(_ title: String, _ value: String) -> some View {
        let shape = RoundedRectangle(cornerRadius: 18, style: .continuous)
        return VStack(spacing: 4) {
            Text(value)
                .font(Theme.display(28, relativeTo: .title2))
                .foregroundStyle(value == "—" ? palette.muted : palette.text)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            Text(title)
                .capsLabel(size: 10, tracking: 1.5, color: palette.muted)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .padding(.vertical, 14)
        .frame(maxWidth: .infinity)
        .background(palette.surface.opacity(0.85), in: shape)
        .overlay(shape.strokeBorder(palette.hairline, lineWidth: 1))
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
