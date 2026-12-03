import SwiftUI

/// The Library tab: the collections as albums on a shelf. Each opens its list of pieces.
@MainActor
struct LibraryView: View {
    @EnvironmentObject private var history: HistoryStore
    @EnvironmentObject private var entitlements: Entitlements
    @Environment(\.colorScheme) private var colorScheme

    private var palette: Palette { Theme.palette(for: colorScheme) }

    private var countLine: String {
        let count = Library.pieceCount
        return count == 1 ? "1 piece" : "\(count) pieces"
    }

    var body: some View {
        let pressed = history.pressedPieces
        return NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    header
                    if Library.collections.isEmpty {
                        empty
                    } else {
                        ForEach(Array(Library.collections.enumerated()), id: \.element.id) { index, collection in
                            NavigationLink {
                                CollectionView(collection: collection)
                            } label: {
                                AlbumCard(number: index + 1, collection: collection, pressed: Library.count(of: pressed, in: collection), palette: palette)
                            }
                            .buttonStyle(.plain)
                        }
                        if !entitlements.isPro {
                            Text("The first \(Library.freePerCollection) pieces of every collection are free.")
                                .capsLabel(size: 11, tracking: 1.5, color: palette.muted)
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 24)
            }
            .pageBackground()
            // The header below stands in for the system title bar.
            .toolbar(.hidden, for: .navigationBar)
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("The library").capsLabel(color: palette.muted)
                Spacer()
                if !Library.collections.isEmpty { Text(countLine).capsLabel(color: palette.muted) }
            }
            .padding(.top, 18)
            Text("Library")
                .displayFont(.largeTitle)
                .foregroundStyle(palette.text)
                .accessibilityAddTraits(.isHeader)
            Text("Speeches, poems, questions and tongue twisters to press a take of.")
                .font(Theme.body(17))
                .foregroundStyle(palette.soft)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// Shown when `collections.json` is missing from the app or can't be read.
    private var empty: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("The shelves are empty")
                .displayFont(.title3)
                .foregroundStyle(palette.text)
            Text("This version of the app came without its collections. The Studio and Practice work as usual.")
                .font(Theme.body(17))
                .foregroundStyle(palette.soft)
        }
        .themeCard()
    }
}

/// One collection as an album: a square sleeve, its number, title and blurb, how many pieces it
/// holds and how many of them have been pressed.
struct AlbumCard: View {
    let number: Int
    let collection: PieceCollection
    /// How many of its pieces have at least one take.
    let pressed: Int
    let palette: Palette

    private var countLine: String {
        let count = collection.pieces.count
        return (count == 1 ? "1 piece" : "\(count) pieces") + " · \(pressed) pressed"
    }

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            AlbumSleeve(rings: 3 + (number % 3), palette: palette)
                .frame(width: 76, height: 76)
            VStack(alignment: .leading, spacing: 6) {
                Text("Collection \(LabelText.number(number))").capsLabel(size: 10, tracking: 2, color: palette.muted)
                Text(collection.title)
                    .font(Theme.display(17, relativeTo: .title3))
                    .foregroundStyle(palette.text)
                    .fixedSize(horizontal: false, vertical: true)
                if !collection.blurb.isEmpty {
                    Text(collection.blurb)
                        .font(Theme.body(15, relativeTo: .subheadline))
                        .foregroundStyle(palette.soft)
                        .fixedSize(horizontal: false, vertical: true)
                }
                HStack(spacing: 6) {
                    Text(countLine).capsLabel(size: 11, tracking: 1.5, bold: true, color: palette.text)
                    Spacer(minLength: 4)
                    Image(systemName: "arrow.right")
                        .font(.footnote)
                        .foregroundStyle(palette.muted)
                        .accessibilityHidden(true)
                }
                .padding(.top, 2)
            }
        }
        .themeCard()
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityHint("Opens this collection")
    }
}

/// The square sleeve of an album: a solid block with the rings of a record and a red label.
struct AlbumSleeve: View {
    /// How many rings are drawn, so neighbouring sleeves differ a little.
    let rings: Int
    let palette: Palette

    var body: some View {
        ZStack {
            Rectangle().fill(palette.accent)
            ForEach(0..<max(rings, 1), id: \.self) { ring in
                Circle()
                    .strokeBorder(palette.onAccent.opacity(0.85), lineWidth: 1.5)
                    .padding(CGFloat(7 + ring * 6))
            }
            Circle()
                .fill(palette.red)
                .frame(width: 9, height: 9)
        }
        .accessibilityHidden(true)
    }
}
