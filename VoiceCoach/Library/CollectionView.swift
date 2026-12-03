import SwiftUI

/// One collection: its pieces as a ruled track list. Free pieces and, once unlocked, all the
/// others open the piece; locked ones show a small lock and open the purchase page.
@MainActor
struct CollectionView: View {
    let collection: PieceCollection

    @EnvironmentObject private var history: HistoryStore
    @EnvironmentObject private var entitlements: Entitlements
    @Environment(\.colorScheme) private var colorScheme
    @State private var showPaywall = false

    private var palette: Palette { Theme.palette(for: colorScheme) }

    var body: some View {
        let pressed = history.pressedPieces
        return ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                header(pressedCount: Library.count(of: pressed, in: collection))
                    .padding(.bottom, 16)
                ForEach(Array(collection.pieces.enumerated()), id: \.element.id) { index, piece in
                    Rule(color: palette.hairline, thickness: 1)
                    row(piece, number: index + 1, pressed: pressed.contains(piece.id))
                }
                Rule(color: palette.hairline, thickness: 1)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
        }
        .pageBackground()
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.visible, for: .navigationBar)
        .sheet(isPresented: $showPaywall) { PaywallView(config: AppConfig.paywall) }
    }

    private func header(pressedCount: Int) -> some View {
        let count = collection.pieces.count
        let label = (count == 1 ? "1 piece" : "\(count) pieces") + " · \(pressedCount) pressed"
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
            if !entitlements.isPro && count > Library.freePerCollection {
                Text("The first \(Library.freePerCollection) are free")
                    .capsLabel(size: 11, tracking: 1.5, bold: true, color: palette.redText)
            }
        }
        .padding(.top, 12)
    }

    /// A free or unlocked piece opens; a locked one opens the purchase page.
    @ViewBuilder
    private func row(_ piece: Piece, number: Int, pressed: Bool) -> some View {
        let locked = !entitlements.isPro && !Library.isFree(piece)
        if locked {
            Button {
                showPaywall = true
            } label: {
                PieceRow(piece: piece, number: number, pressed: pressed, locked: true, palette: palette)
            }
            .buttonStyle(.plain)
            .accessibilityHint("Locked. Opens the unlock page")
        } else {
            NavigationLink {
                PieceView(piece: piece)
            } label: {
                PieceRow(piece: piece, number: number, pressed: pressed, locked: false, palette: palette)
            }
            .buttonStyle(.plain)
        }
    }
}

/// One line of the track list: number, title, the author and year where the piece has them, its
/// level, and a mark: pressed, locked, or an arrow.
struct PieceRow: View {
    let piece: Piece
    let number: Int
    let pressed: Bool
    let locked: Bool
    let palette: Palette

    private var numberText: String { (number < 10 ? "0" : "") + String(number) }

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            Text(numberText)
                .capsLabel(size: 12, tracking: 1, bold: true, color: palette.muted)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                Text(piece.title)
                    .font(Theme.body(17, semibold: true))
                    .foregroundStyle(locked ? palette.soft : palette.text)
                    .multilineTextAlignment(.leading)
                Text(piece.detailLine).capsLabel(size: 10.5, tracking: 1.2, color: palette.muted)
            }
            Spacer(minLength: 8)
            mark
        }
        .padding(.vertical, 10)
        .frame(minHeight: 56)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityValue(pressed ? "Pressed" : "")
    }

    @ViewBuilder
    private var mark: some View {
        if locked {
            Image(systemName: "lock.fill")
                .font(.footnote)
                .foregroundStyle(palette.muted)
                .accessibilityLabel("Locked")
        } else if pressed {
            Image(systemName: "checkmark.square.fill")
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
