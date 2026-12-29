import SwiftUI

/// The Library tab: the collections as cards. Each opens its list of pieces.
@MainActor
struct LibraryView: View {
    @EnvironmentObject private var history: HistoryStore
    @EnvironmentObject private var speeches: OwnSpeechStore

    private var palette: Palette { Theme.nerve }

    private var countLine: String {
        let count = Library.pieceCount
        return count == 1 ? "1 piece" : "\(count) pieces"
    }

    var body: some View {
        let taken = history.takenPieces
        return NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    header
                    // Great Speeches leads the page (owner: "an amazing feature"), then the
                    // user's own speeches, then the other collections.
                    let ordered = Self.ordered(Library.collections)
                    ForEach(Array(ordered.prefix(1).enumerated()), id: \.element.id) { index, collection in
                        collectionLink(collection, number: index + 1, taken: taken)
                    }
                    NavigationLink {
                        OwnSpeechesView()
                    } label: {
                        OwnSpeechesCard(count: speeches.speeches.count, palette: palette)
                    }
                    .buttonStyle(.plain)
                    if ordered.isEmpty {
                        empty
                    } else {
                        ForEach(Array(ordered.enumerated()).dropFirst(), id: \.element.id) { index, collection in
                            collectionLink(collection, number: index + 1, taken: taken)
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 24)
            }
            .stageBackground()
            // The header below stands in for the system title bar.
            .toolbar(.hidden, for: .navigationBar)
        }
        .testID("screen.library", container: true)
    }

    /// The collections in the order the Library shows them: Great Speeches first, the rest as
    /// `collections.json` lists them.
    static func ordered(_ collections: [PieceCollection]) -> [PieceCollection] {
        collections.filter { $0.id == "speeches" } + collections.filter { $0.id != "speeches" }
    }

    private func collectionLink(_ collection: PieceCollection, number: Int, taken: Set<String>) -> some View {
        NavigationLink {
            CollectionView(collection: collection)
        } label: {
            CollectionCard(number: number, collection: collection, taken: Library.count(of: taken, in: collection), palette: palette)
        }
        .buttonStyle(.plain)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Text("The library").capsLabel(color: palette.muted)
                Spacer()
                if !Library.collections.isEmpty { Text(countLine).capsLabel(color: palette.muted) }
                SettingsGear()
            }
            .padding(.top, 6)
            Text("Library")
                .displayFont(.largeTitle)
                .foregroundStyle(palette.text)
                .accessibilityAddTraits(.isHeader)
            Text("Speeches, poems, questions and tongue twisters to record a take of.")
                .font(Theme.body(17))
                .foregroundStyle(palette.soft)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// Shown when `collections.json` is missing from the app or can't be read.
    private var empty: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("The Library is empty")
                .displayFont(.title3)
                .foregroundStyle(palette.text)
            Text("This version of the app came without its collections. The Stage and Practice work as usual.")
                .font(Theme.body(17))
                .foregroundStyle(palette.soft)
        }
        .themeCard()
    }
}

/// One collection as a card: a ring mark, its number, title and blurb, how many pieces it
/// holds and how many of them have a take.
struct CollectionCard: View {
    let number: Int
    let collection: PieceCollection
    /// How many of its pieces have at least one take.
    let taken: Int
    let palette: Palette

    private var countLine: String {
        let count = collection.pieces.count
        return (count == 1 ? "1 piece" : "\(count) pieces") + " · \(taken) done"
    }

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            CollectionMark(rings: 3 + (number % 3), palette: palette)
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
        .contentShape(RoundedRectangle(cornerRadius: ThemeCard.radius, style: .continuous))
        .accessibilityElement(children: .combine)
        .accessibilityHint("Opens this collection")
    }
}

/// The mark of a collection: a rounded tile with a few glowing rings in the accent colours.
struct CollectionMark: View {
    /// How many rings are drawn, so neighbouring marks differ a little.
    let rings: Int
    let palette: Palette

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 16, style: .continuous)
        return ZStack {
            shape.fill(palette.background)
            ForEach(0..<max(rings, 1), id: \.self) { ring in
                Circle()
                    .strokeBorder(Theme.gradient, lineWidth: 1.5)
                    .padding(CGFloat(8 + ring * 6))
                    .opacity(1 - Double(ring) * 0.12)
            }
        }
        .overlay(shape.strokeBorder(palette.hairline, lineWidth: 1))
        .shadow(color: palette.accent.opacity(0.35), radius: 6)
        .accessibilityHidden(true)
    }
}
