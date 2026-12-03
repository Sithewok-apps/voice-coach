import SwiftUI

/// One take on the wall of prints: a paper card with the print, its Nº, date, type and score,
/// and the title of the Library piece when the take was pressed from one.
/// Cards are always paper, like prints pinned to a wall, whatever the appearance of the screen.
struct PrintCard: View {
    let entry: HistoryEntry
    let number: Int
    /// True on the dark wall, where the card needs no border.
    let onDarkWall: Bool

    private var paper: Palette { Theme.paper }
    /// The title of the Library piece this take was pressed from. Nil for any other take.
    private var pieceTitle: String? { Library.piece(entry.piece)?.title }

    var body: some View {
        let type = entry.voiceType
        return VStack(alignment: .leading, spacing: 8) {
            if let take = entry.take, let type {
                VoiceprintView(data: take.voiceprint, ink: type.ink, finish: .day)
            } else {
                // A take saved before prints were kept: there is nothing true to draw.
                Color.clear
                    .aspectRatio(1, contentMode: .fit)
                    .overlay(
                        Text("No print kept")
                            .capsLabel(size: 10, tracking: 2, color: paper.muted)
                    )
            }
            HStack(alignment: .lastTextBaseline, spacing: 4) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("\(LabelText.number(number)) · \(LabelText.shortDate(entry.date))")
                        .capsLabel(size: 9.5, tracking: 1.2, bold: true, color: paper.text)
                    Text(type?.name ?? "Early take")
                        .capsLabel(size: 9.5, tracking: 1.2, bold: true, color: paper.redText)
                    if let pieceTitle {
                        Text(pieceTitle)
                            .capsLabel(size: 9, tracking: 0.8, color: paper.muted)
                    }
                }
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                Spacer(minLength: 2)
                Text("\(entry.total)")
                    .font(Theme.display(22, relativeTo: .title2))
                    .foregroundStyle(paper.text)
                    .lineLimit(1)
            }
        }
        .padding(12)
        .background(PaperBackground(color: onDarkWall ? paper.background : paper.surface))
        .overlay(Rectangle().strokeBorder(paper.hairline, lineWidth: onDarkWall ? 0 : 1))
        .shadow(color: Color.black.opacity(onDarkWall ? 0.5 : 0.14), radius: 6, x: 0, y: 3)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spoken(type))
    }

    private func spoken(_ type: VoiceType?) -> String {
        let day = entry.date.formatted(date: .abbreviated, time: .omitted)
        let name = type.map { $0.name + ", " } ?? ""
        let piece = pieceTitle.map { $0 + ", " } ?? ""
        return "Print number \(number), \(day), \(piece)\(name)Voice Score \(entry.total) out of 100"
    }
}

/// The headline over the wall of prints. Real numbers only: it says nothing until there is enough to say.
enum PrintsHeadline {
    private static let words = ["Two", "Three", "Four", "Five", "Six", "Seven", "Eight", "Nine", "Ten", "Eleven", "Twelve"]

    /// How many different days have at least one take, as "Six days." Nil with fewer than two.
    static func days(_ entries: [HistoryEntry], calendar: Calendar = .autoupdatingCurrent) -> String? {
        var days = Set<Date>()
        for entry in entries { days.insert(calendar.startOfDay(for: entry.date)) }
        guard days.count >= 2 else { return nil }
        let count = days.count
        let amount = count <= 12 ? words[count - 2] : String(count)
        return "\(amount) days."
    }

    /// The latest take's score against the first take's, as "+16 points." Nil with fewer than two takes.
    static func change(_ entries: [HistoryEntry]) -> String? {
        guard entries.count >= 2, let first = entries.first, let last = entries.last else { return nil }
        let difference = last.total - first.total
        if difference == 0 { return "Level score." }
        let size = abs(difference)
        return (difference > 0 ? "+" : "−") + "\(size) " + (size == 1 ? "point." : "points.")
    }
}
