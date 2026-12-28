import SwiftUI

/// One collection: its pieces as a list. Tapping a piece opens its recording screen.
@MainActor
struct CollectionView: View {
    let collection: PieceCollection

    @EnvironmentObject private var history: HistoryStore
    /// The piece being recorded: tapping a piece goes straight to its recording screen.
    @State private var launch: TakeLaunch?

    private var palette: Palette { Theme.nerve }

    var body: some View {
        let taken = history.takenPieces
        return ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                header(takenCount: Library.count(of: taken, in: collection))
                    .padding(.bottom, 16)
                ForEach(Array(collection.pieces.enumerated()), id: \.element.id) { index, piece in
                    Rule(color: palette.hairline, thickness: 1)
                    row(piece, number: index + 1, taken: taken.contains(piece.id))
                }
                Rule(color: palette.hairline, thickness: 1)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
        }
        .stageBackground()
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.visible, for: .navigationBar)
        .fullScreenCover(item: $launch) { launch in
            CheckFlowView(piece: launch.piece, surprise: launch.surprise)
        }
    }

    /// "Taken 2 times · latest score 74". Nil before the first take of this piece.
    private func takenLine(_ piece: Piece) -> String? {
        let takes = history.entries.filter { $0.piece == piece.id }
        guard let latest = takes.last else { return nil }
        let times = takes.count == 1 ? "once" : "\(takes.count) times"
        return "Taken \(times) · latest score \(latest.total)"
    }

    private func header(takenCount: Int) -> some View {
        let count = collection.pieces.count
        let label = (count == 1 ? "1 piece" : "\(count) pieces") + " · \(takenCount) done"
        return VStack(alignment: .leading, spacing: 8) {
            Text(label).capsLabel(color: palette.muted)
            Text(collection.title)
                .displayFont(.title)
                .foregroundStyle(palette.text)
                .accessibilityAddTraits(.isHeader)
            if !collection.blurb.isEmpty {
                Text(collection.blurb)
                    .font(Theme.body(17))
                    .foregroundStyle(palette.soft)
            }
        }
        .padding(.top, 12)
    }

    private func row(_ piece: Piece, number: Int, taken: Bool) -> some View {
        Button {
            launch = TakeLaunch(piece: piece)
        } label: {
            PieceRow(piece: piece, number: number, taken: taken, palette: palette, takenLine: takenLine(piece))
        }
        .buttonStyle(.plain)
        .accessibilityHint("Opens the recording screen")
    }
}

/// One line of the list: number, title, the author and year where the piece has them, its
/// level, and a mark: taken or an arrow.
struct PieceRow: View {
    let piece: Piece
    let number: Int
    let taken: Bool
    let palette: Palette
    /// "Taken 2 times · latest score 74", once the piece has been taken.
    var takenLine: String? = nil

    private var numberText: String { (number < 10 ? "0" : "") + String(number) }

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            Text(numberText)
                .capsLabel(size: 12, tracking: 1, bold: true, color: palette.muted)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                Text(piece.title)
                    .font(Theme.body(17, semibold: true))
                    .foregroundStyle(palette.text)
                    .multilineTextAlignment(.leading)
                Text(piece.detailLine).capsLabel(size: 10.5, tracking: 1.2, color: palette.muted)
                if let focus = piece.focus {
                    Text("Good practice for · \(focus)").capsLabel(size: 10.5, tracking: 1.2, color: palette.muted)
                }
                if let takenLine {
                    Text(takenLine).capsLabel(size: 10.5, tracking: 1.2, bold: true, color: palette.pink)
                }
            }
            Spacer(minLength: 8)
            mark
        }
        .padding(.vertical, 10)
        .frame(minHeight: 56)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityValue(taken ? "Taken" : "")
    }

    @ViewBuilder
    private var mark: some View {
        if taken {
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(Theme.good)
                .accessibilityHidden(true)
        } else {
            Image(systemName: "arrow.right")
                .font(.footnote)
                .foregroundStyle(palette.muted)
                .accessibilityHidden(true)
        }
    }
}
