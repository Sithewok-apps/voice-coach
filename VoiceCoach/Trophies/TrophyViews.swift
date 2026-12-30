import SwiftUI

/// The trophy room: the Rogues' Gallery, the Hall of Shame album, faces seen in The Room and the
/// achievements. Shown under Trophies on the Gallery tab.
@MainActor
struct TrophiesView: View {
    @EnvironmentObject private var trophies: TrophyStore
    @Environment(\.dismiss) private var dismiss

    private var palette: Palette { Theme.nerve }

    /// Shown on its own (with Done), or inline under the Gallery's Trophies switch.
    var inline = false

    var body: some View {
        if inline {
            content
        } else {
            NavigationStack {
                ScrollView {
                    content.padding(20)
                }
                .stageBackground()
                .navigationTitle("Trophies")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
                }
            }
        }
    }

    private var content: some View {
        VStack(alignment: .leading, spacing: 28) {
            RoguesGallery()
            wonOverLink
            albumLink
            fullHouse
            ForEach(Achievement.Group.allCases, id: \.self) { group in
                achievements(in: group)
            }
        }
        .testID("screen.trophies", container: true)
    }

    private var albumLink: some View {
        let cards = trophies.state.cards
        return albumRow(
            title: "Hall of Shame", icon: "rectangle.portrait.on.rectangle.portrait.angled.fill", color: palette.pink,
            line: cards.isEmpty
                ? "No cards yet. A villain rates a take that goes badly."
                : "\(cards.count) \(cards.count == 1 ? "card" : "cards") · \(Set(cards.map(\.slot)).count) slots filled",
            wonOver: false)
    }

    private var wonOverLink: some View {
        let cards = trophies.state.wonOverCards
        return albumRow(
            title: "Won Over", icon: "hand.thumbsup.fill", color: Color(hex: VillainVoices.wonOverGold),
            line: cards.isEmpty
                ? "No cards yet. Win back a villain who turned on you."
                : "\(cards.count) \(cards.count == 1 ? "card" : "cards") · \(Set(cards.map(\.villainID)).count) villains won over",
            wonOver: true)
    }

    private func albumRow(title: String, icon: String, color: Color, line: String, wonOver: Bool) -> some View {
        NavigationLink {
            ShameAlbumView(wonOver: wonOver)
        } label: {
            HStack(spacing: 14) {
                Image(systemName: icon)
                    .font(.title2).foregroundStyle(color)
                    .frame(width: 34)
                VStack(alignment: .leading, spacing: 4) {
                    Text(title).font(Theme.body(18, semibold: true)).foregroundStyle(palette.text)
                    Text(line).font(Theme.body(14, relativeTo: .footnote)).foregroundStyle(palette.muted)
                }
                Spacer()
                Image(systemName: "arrow.right").foregroundStyle(palette.muted)
            }
            .padding(16)
            .background(palette.surface.opacity(0.85), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private var fullHouse: some View {
        let total = TrophyStore.everyone.count
        let seen = trophies.state.seen.intersection(TrophyStore.everyone.map(\.id)).count
        return VStack(alignment: .leading, spacing: 8) {
            Text("Faces seen in The Room · \(seen) of \(total)").capsLabel(size: 11, tracking: 1.5, color: palette.muted)
            ProgressView(value: Double(seen), total: Double(max(total, 1))).tint(palette.pink)
        }
        .accessibilityElement(children: .combine)
    }

    private func achievements(in group: Achievement.Group) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(group.rawValue).capsLabel(bold: true, color: palette.soft)
            ForEach(Achievement.allCases.filter { $0.group == group }) { achievement in
                AchievementRow(achievement: achievement, earned: trophies.earnedDate(achievement))
            }
        }
    }
}

/// One achievement: earned (in colour, with the date), to go, or secret (hidden until earned).
struct AchievementRow: View {
    let achievement: Achievement
    let earned: Date?

    private var palette: Palette { Theme.nerve }
    private var hidden: Bool { earned == nil && achievement.isSecret }

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: hidden ? "questionmark" : achievement.symbol)
                .font(.title3)
                .frame(width: 44, height: 44)
                .foregroundStyle(earned != nil ? palette.onAccent : palette.muted)
                .background(earned != nil ? AnyShapeStyle(Theme.gradient) : AnyShapeStyle(palette.surface), in: Circle())
            VStack(alignment: .leading, spacing: 3) {
                Text(hidden ? "Secret achievement" : achievement.title)
                    .font(Theme.body(17, semibold: true))
                    .foregroundStyle(earned != nil ? palette.text : palette.soft)
                Text(hidden ? "Keep going. You'll know it when it happens." : achievement.detail)
                    .font(Theme.body(14, relativeTo: .footnote))
                    .foregroundStyle(palette.muted)
                    .fixedSize(horizontal: false, vertical: true)
                if let earned {
                    Text("Earned \(earned.formatted(date: .abbreviated, time: .omitted))")
                        .capsLabel(size: 10, tracking: 1.2, bold: true, color: palette.pink)
                }
            }
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .combine)
    }
}

/// A slot for every villain: their "beaten" face once they have cracked, a blank before.
struct RoguesGallery: View {
    @EnvironmentObject private var trophies: TrophyStore
    private var palette: Palette { Theme.nerve }

    var body: some View {
        let rogues = TrophyStore.rogues
        let cracked = rogues.filter { trophies.state.cracked[$0.id] != nil }.count
        VStack(alignment: .leading, spacing: 12) {
            Text("Rogues' Gallery · \(cracked) of \(rogues.count)").capsLabel(bold: true, color: palette.soft)
            Text("Make a villain crack in a Hostile room and their beaten face fills a slot.")
                .font(Theme.body(14, relativeTo: .footnote)).foregroundStyle(palette.muted)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 4), spacing: 8) {
                ForEach(rogues) { villain in
                    RogueSlot(villain: villain, cracked: trophies.state.cracked[villain.id] != nil)
                }
            }
        }
    }
}

struct RogueSlot: View {
    let villain: RoomPerson
    let cracked: Bool
    @State private var image: UIImage?
    private var palette: Palette { Theme.nerve }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 12, style: .continuous)
        ZStack(alignment: .bottom) {
            if cracked, let image {
                Image(uiImage: image).resizable().scaledToFill()
            } else {
                palette.surface
                Image(systemName: "questionmark").font(.title3).foregroundStyle(palette.muted)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            if cracked {
                Text(villain.name ?? "")
                    .font(Theme.label(8, bold: true)).lineLimit(1).minimumScaleFactor(0.6)
                    .foregroundStyle(.white)
                    .padding(.horizontal, 4).padding(.vertical, 3)
                    .frame(maxWidth: .infinity)
                    .background(.black.opacity(0.55))
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .clipShape(shape)
        .overlay(shape.strokeBorder(palette.hairline, lineWidth: 1))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(cracked ? "\(villain.name ?? "Villain"), cracked" : "Empty slot")
        .task(id: cracked) {
            guard cracked else { return }
            image = await ClipStills.image(person: villain.id, reaction: villain.beaten ?? RoomPerson.idle, at: 2.5)
        }
    }
}

/// Every Hall of Shame card, best and worst take pinned at the front, then newest first.
@MainActor
struct ShameAlbumView: View {
    /// The Won Over album instead of the Hall of Shame.
    var wonOver = false
    @EnvironmentObject private var trophies: TrophyStore
    @State private var open: ShameCard?
    private var palette: Palette { Theme.nerve }

    private var cards: [ShameCard] { wonOver ? trophies.state.wonOverCards : trophies.state.cards }

    private var ordered: [ShameCard] {
        let cards = cards
        guard !wonOver, cards.count > 2,
              let best = cards.max(by: { $0.total < $1.total }),
              let worst = cards.min(by: { $0.total < $1.total }), best.id != worst.id else {
            return cards.reversed()
        }
        return [best, worst] + cards.reversed().filter { $0.id != best.id && $0.id != worst.id }
    }

    var body: some View {
        ScrollView {
            if cards.isEmpty {
                Text(wonOver
                     ? "No cards yet. When a villain turns on you in The Room and you win them back by the end of the take, their card lands here."
                     : "No cards yet. When a take goes badly in a Hostile room, a villain rates it and the card lands here.")
                    .font(Theme.body(16)).foregroundStyle(palette.soft).padding(20)
            } else {
                let cards = ordered
                let pinned = cards.count > 2 ? 2 : 0
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 14), GridItem(.flexible(), spacing: 14)], spacing: 14) {
                    ForEach(Array(cards.enumerated()), id: \.element.id) { index, card in
                        Button { open = card } label: {
                            VStack(alignment: .leading, spacing: 6) {
                                CardThumb(card: card)
                                if index < pinned {
                                    Text(index == 0 ? "Best take" : "Worst take")
                                        .capsLabel(size: 10, tracking: 1.2, bold: true, color: palette.pink)
                                }
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(20)
            }
        }
        .stageBackground()
        .navigationTitle(wonOver ? "Won Over" : "Hall of Shame")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $open) { card in ShameCardSheet(card: card) }
    }
}

/// A small card in the album, with its villain's photo.
struct CardThumb: View {
    let card: ShameCard
    @EnvironmentObject private var history: HistoryStore
    @State private var photo: UIImage?

    var body: some View {
        let entry = history.entries.first { $0.id == card.entryID }
        ScaledCard(card: card, photo: photo, print: entry?.take?.voiceprint ?? demoPrint(card), ink: entry?.voiceType?.ink ?? VoiceType.storyteller.ink)
            .task { photo = await ClipStills.image(person: card.villainID, reaction: ClipStills.cardReaction(for: card)) }
    }
}

/// A card at full size, with the Tall | Wide switch, the name switch and Share. Shared only through
/// the iOS share sheet; nothing is ever posted by itself.
@MainActor
struct ShameCardSheet: View {
    let card: ShameCard

    @EnvironmentObject private var history: HistoryStore
    @Environment(\.dismiss) private var dismiss
    @AppStorage("cardShape") private var shapeRaw = CardShape.tall.rawValue
    @AppStorage(CardName.key) private var preferredName = ""
    @State private var includeName = true
    @State private var photo: UIImage?
    /// The photo has been looked for, so a share now includes it.
    @State private var photoReady = false
    @State private var shared: SharedImage?

    private var palette: Palette { Theme.nerve }
    private var shape: CardShape { CardShape(rawValue: shapeRaw) ?? .tall }
    private var name: String? {
        let trimmed = preferredName.trimmingCharacters(in: .whitespacesAndNewlines)
        return includeName && !trimmed.isEmpty ? trimmed : nil
    }

    var body: some View {
        let entry = history.entries.first { $0.id == card.entryID }
        let print = entry?.take?.voiceprint ?? demoPrint(card)
        let ink = entry?.voiceType?.ink ?? VoiceType.storyteller.ink
        NavigationStack {
            VStack(spacing: 18) {
                ScaledCard(card: card, shape: shape, photo: photo, print: print, ink: ink, name: name)
                    .frame(maxHeight: .infinity)
                Picker("Shape", selection: $shapeRaw) {
                    ForEach(CardShape.allCases) { Text($0.title).tag($0.rawValue) }
                }
                .pickerStyle(.segmented)
                if !preferredName.trimmingCharacters(in: .whitespaces).isEmpty {
                    Toggle("Show my name on this card", isOn: $includeName)
                        .font(Theme.body(15)).tint(palette.pink)
                }
                Button("Share card") {
                    let view = ShameCardView(card: card, shape: shape, photo: photo, print: print, ink: ink, name: name)
                    if let image = ShareCard.render(view, size: shape.size) {
                        #if DEBUG
                        // Lets a simulator run check the shared picture itself.
                        try? image.pngData()?.write(to: FileManager.default.temporaryDirectory.appendingPathComponent("last-card.png"))
                        #endif
                        shared = SharedImage(image: image)
                    }
                }
                .buttonStyle(.voicePrimary)
                .disabled(!photoReady)
            }
            .padding(20)
            .stageBackground()
            .navigationTitle(card.number)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }
        .task {
            photo = await ClipStills.image(person: card.villainID, reaction: ClipStills.cardReaction(for: card))
            photoReady = true
        }
        .sheet(item: $shared) { item in ShareSheet(items: [item.image]) }
    }
}

/// The sample print for demo cards in debug builds; nil otherwise.
private func demoPrint(_ card: ShameCard) -> VoiceprintData? {
    #if DEBUG
    return card.entryID == TrophyStore.demoEntryID ? .sample : nil
    #else
    return nil
    #endif
}

/// The optional name on Hall of Shame cards. Off (empty) by default; kept on this phone only.
enum CardName {
    static let key = "preferredName"
}

/// Settings: the name on Hall of Shame cards.
struct CardNameSettings: View {
    @AppStorage(CardName.key) private var preferredName = ""

    var body: some View {
        Section {
            TextField("First name or nickname", text: $preferredName)
                .textContentType(.nickname)
                .autocorrectionDisabled()
                .listRowBackground(Theme.card)
        } header: {
            Text("Name on your cards")
        } footer: {
            Text("Optional. A card then reads, for example, “Sam's take”. It stays on this iPhone and in your backups of it, and you can leave it off any card when you share it.")
        }
    }
}

/// On the result: what the take just earned, with the way to its card.
struct TakeAwardsPanel: View {
    let awards: TakeAwards
    @State private var openCard: ShameCard?
    @State private var showTrophies = false
    private var palette: Palette { Theme.nerve }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let card = awards.wonOverCard {
                Button { openCard = card } label: {
                    HStack(spacing: 14) {
                        CardThumb(card: card).frame(width: 64)
                        VStack(alignment: .leading, spacing: 4) {
                            Text("You won over \(card.villainName)").capsLabel(size: 11, tracking: 1.4, bold: true, color: Color(hex: VillainVoices.wonOverGold))
                            Text("\(card.verdict) \(card.verdictTwist)").font(Theme.body(17, semibold: true)).foregroundStyle(palette.text)
                            Text("See your Won Over card").font(Theme.body(14, relativeTo: .footnote)).foregroundStyle(palette.muted)
                        }
                        Spacer(minLength: 0)
                    }
                }
                .buttonStyle(.plain)
            }
            if let card = awards.card {
                Button { openCard = card } label: {
                    HStack(spacing: 14) {
                        CardThumb(card: card).frame(width: 64)
                        VStack(alignment: .leading, spacing: 4) {
                            Text("\(card.villainName) rated your take").capsLabel(size: 11, tracking: 1.4, bold: true, color: palette.pink)
                            Text("\(card.verdict) \(card.verdictTwist)").font(Theme.body(17, semibold: true)).foregroundStyle(palette.text)
                            Text("See your Hall of Shame card").font(Theme.body(14, relativeTo: .footnote)).foregroundStyle(palette.muted)
                        }
                        Spacer(minLength: 0)
                    }
                }
                .buttonStyle(.plain)
            }
            ForEach(awards.achievements) { achievement in
                Button { showTrophies = true } label: {
                    AchievementRow(achievement: achievement, earned: Date())
                }
                .buttonStyle(.plain)
            }
            if !awards.newRogues.isEmpty {
                let names = awards.newRogues.compactMap { id in TrophyStore.rogues.first { $0.id == id }?.name }
                Button { showTrophies = true } label: {
                    Text("New in your Rogues' Gallery: \(names.joined(separator: ", "))")
                        .font(Theme.body(15, semibold: true)).foregroundStyle(palette.text)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(16)
        .background(palette.surface.opacity(0.85), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(palette.hairline, lineWidth: 1))
        .sheet(item: $openCard) { card in ShameCardSheet(card: card) }
        .sheet(isPresented: $showTrophies) { TrophiesView() }
    }
}
