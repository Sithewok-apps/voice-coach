#if DEBUG
import SwiftUI

/// Debug builds launched with `-exportCards`: renders a tall Hall of Shame card and a Won Over card
/// for every villain, with made-up stats, into `tmp/cards/` (for the ad and previews).
struct CardExport: View {
    static var isOn: Bool { ProcessInfo.processInfo.arguments.contains("-exportCards") }
    @State private var status = "Exporting cards…"

    var body: some View {
        Text(status).padding().task { await run() }
    }

    @MainActor private func run() async {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("cards")
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        var measures = Measures()
        measures.fillerCount = 11
        measures.fillersPerMinute = 9
        measures.longestPause = 9.2
        measures.longPauseCount = 4
        measures.wordsPerMinute = 212
        let fill = { (text: String) in ShameCards.fillIn(text, measures: measures) }
        var count = 0
        for (index, id) in VillainVoices.villainIDs.enumerated() {
            let name = RoomLibrary.people.first { $0.id == id }?.name ?? id
            let slip = VillainVoices.ownSlips(villain: id).first ?? .fillers
            let line = VillainVoices.line(villain: id, slip: slip)
            let score = 30 + (index * 7) % 30
            let shame = ShameCard(
                id: UUID(), serial: 40 + index, date: Date(), entryID: TrophyStore.demoEntryID, villainID: id, villainName: name,
                slip: slip, stamp: line.stamp, verdict: fill(line.verdict), verdictTwist: fill(line.twist), subline: fill(line.sub),
                stats: [["UMS", "11"], ["LONGEST PAUSE", "9.2 s"], ["PACE", "212 wpm"], ["SCORE", String(score)]],
                color: line.color, rare: false, pieceID: nil, total: score)
            let fame = VillainVoices.wonOver(villain: id)
            let won = ShameCard(
                id: UUID(), serial: 1 + index, date: Date(), entryID: TrophyStore.demoEntryID, villainID: id, villainName: name,
                slip: slip, stamp: fame.stamp, verdict: fame.verdict, verdictTwist: fame.twist, subline: fame.sub,
                stats: [["UMS", "1"], ["LONGEST PAUSE", "1.2 s"], ["PACE", "148 wpm"], ["SCORE", String(80 + index % 15)]],
                color: fame.color, rare: false, pieceID: nil, total: 80 + index % 15, wonOver: true)
            for (card, kind) in [(shame, "shame"), (won, "wonover")] {
                let photo = await ClipStills.image(person: id, reaction: ClipStills.cardReaction(for: card))
                let view = ShameCardView(card: card, shape: .tall, photo: photo, print: .sample, ink: VoiceType.storyteller.ink)
                if let image = ShareCard.render(view, size: CardShape.tall.size), let data = image.pngData() {
                    try? data.write(to: folder.appendingPathComponent("\(kind)-\(id).png"))
                    count += 1
                }
            }
            status = "Exported \(count) cards"
        }
        try? "done \(count)".write(to: folder.appendingPathComponent("DONE.txt"), atomically: true, encoding: .utf8)
        status = "Done: \(count) cards"
    }
}
#endif
