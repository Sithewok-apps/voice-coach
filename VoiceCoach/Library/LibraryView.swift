import SwiftUI

/// The Library tab: the collections as cards. Each opens its list of pieces.
@MainActor
struct LibraryView: View {
    @EnvironmentObject private var history: HistoryStore
    @EnvironmentObject private var entitlements: Entitlements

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
                    if Library.collections.isEmpty {
                        empty
                    } else {
                        ForEach(Array(Library.collections.enumerated()), id: \.element.id) { index, collection in
                            NavigationLink {
                                CollectionView(collection: collection)
                            } label: {
                                CollectionCard(number: index + 1, collection: collection, taken: Library.count(of: taken, in: collection), palette: palette)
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
            .stageBackground()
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
