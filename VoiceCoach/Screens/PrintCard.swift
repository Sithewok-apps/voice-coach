import SwiftUI

/// One take on the wall of prints: a rounded dark card with the glowing print in its type's own
/// colours, the type in italic serif, the score, its Nº and date, the title of the Library piece
/// when the take was of one, and "One take" when it was recorded with no retakes.
struct PrintCard: View {
    let entry: HistoryEntry
    let number: Int

    private var palette: Palette { Theme.nerve }
    /// The title of the Library piece or own speech this take was of. Nil for any other take.
    private var pieceTitle: String? { Pieces.find(entry.piece)?.title }
    private var isOneTake: Bool { entry.extras?.oneTake == true }

    var body: some View {
        let type = entry.voiceType
        let shape = RoundedRectangle(cornerRadius: ThemeCard.radius, style: .continuous)
        return VStack(alignment: .leading, spacing: 8) {
            if let take = entry.take, let type {
                VoiceprintView(data: take.voiceprint, ink: type.ink)
            } else {
                // A take saved before prints were kept: there is nothing true to draw.
                Color.clear
                    .aspectRatio(1, contentMode: .fit)
                    .overlay(
                        Text("No print kept")
                            .capsLabel(size: 10, tracking: 2, color: palette.muted)
                    )
            }
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(type?.name ?? "Early take")
                    .font(Theme.display(17, relativeTo: .headline, italic: true))
                    .foregroundStyle(palette.text)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                Spacer(minLength: 2)
                Text("\(entry.total)")
                    .font(Theme.display(20, relativeTo: .title3))
                    .foregroundStyle(palette.text)
                    .lineLimit(1)
            }
            VStack(alignment: .leading, spacing: 3) {
                Text("\(LabelText.number(number)) · \(LabelText.shortDate(entry.date))")
                    .capsLabel(size: 9.5, tracking: 1.2, color: palette.muted)
                if isOneTake {
                    Text("One take").capsLabel(size: 9.5, tracking: 1.2, bold: true, color: palette.pink)
                }
                if let pieceTitle {
                    Text(pieceTitle).capsLabel(size: 9, tracking: 0.8, color: palette.muted)
                }
            }
            .lineLimit(1)
            .minimumScaleFactor(0.7)
        }
        .padding(12)
        .background(palette.surface.opacity(0.85), in: shape)
        .overlay(shape.strokeBorder(palette.hairline, lineWidth: 1))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spoken(type))
    }

    private func spoken(_ type: VoiceType?) -> String {
        let day = entry.date.formatted(date: .abbreviated, time: .omitted)
        let name = type.map { $0.name + ", " } ?? ""
        let piece = pieceTitle.map { $0 + ", " } ?? ""
        let oneTake = isOneTake ? "one take, " : ""
        return "Print number \(number), \(day), \(piece)\(name)\(oneTake)Voice Score \(entry.total) out of 100"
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
