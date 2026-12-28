import AVFoundation
import SwiftUI
import UIKit

/// The two shapes a card can be shared in. Same content either way.
enum CardShape: String, CaseIterable, Identifiable {
    case tall, wide
    var id: String { rawValue }
    var title: String { self == .tall ? "Tall" : "Wide" }
    /// Trading-card proportions, 5:7, at share size.
    var size: CGSize { self == .tall ? CGSize(width: 1080, height: 1512) : CGSize(width: 1512, height: 1080) }
}

/// A still from a Room clip, for the villain's photo on a card and the Rogues' Gallery.
@MainActor
enum ClipStills {
    private static let cache = NSCache<NSString, UIImage>()

    static func image(person: String, reaction: String, at seconds: Double = 1.2) async -> UIImage? {
        let key = "\(person)-\(reaction)-\(seconds)" as NSString
        if let cached = cache.object(forKey: key) { return cached }
        guard let url = RoomLibrary.playableURL(person: person, reaction: reaction) else { return nil }
        let generator = AVAssetImageGenerator(asset: AVURLAsset(url: url))
        generator.appliesPreferredTrackTransform = true
        generator.maximumSize = CGSize(width: 720, height: 720)
        guard let made = try? await generator.image(at: CMTime(seconds: seconds, preferredTimescale: 600)).image else { return nil }
        let image = UIImage(cgImage: made)
        cache.setObject(image, forKey: key)
        return image
    }

    /// The clip a card's photo comes from: the villain's "beaten" clip on a Won Over card (when
    /// they have one), otherwise the first of their hostile clips.
    static func cardReaction(for card: ShameCard) -> String {
        if card.isWonOver, let person = RoomLibrary.people.first(where: { $0.id == card.villainID }),
           let beaten = person.beaten, person.has(beaten) {
            return beaten
        }
        return cardReaction(for: card.villainID)
    }

    /// The clip a villain's card photo comes from: the first of their hostile clips.
    static func cardReaction(for villain: String) -> String {
        let person = RoomLibrary.people.first { $0.id == villain }
        return person?.hostile?.first { person?.has($0) == true } ?? RoomPerson.idle
    }
}

extension Color {
    /// "#f472b6" → colour. Falls back to pink.
    init(hex: String) {
        let digits = UInt32(hex.trimmingCharacters(in: CharacterSet(charactersIn: "#")), radix: 16) ?? 0xF472B6
        self.init(red: Double((digits >> 16) & 0xFF) / 255, green: Double((digits >> 8) & 0xFF) / 255, blue: Double(digits & 0xFF) / 255)
    }
}

/// A Hall of Shame card at its share size (1080×1512 tall, 1512×1080 wide). Draws only what it is
/// given, so `ImageRenderer` can render it. Scale it down to show it on screen (`ScaledCard`).
struct ShameCardView: View {
    let card: ShameCard
    var shape: CardShape = .tall
    var photo: UIImage?
    var print: VoiceprintData?
    var ink: Ink = VoiceType.storyteller.ink
    /// "Sam" → "Sam's take" on the card. Nil to leave it off.
    var name: String?

    private var tint: Color { Color(hex: card.color) }
    private static let deep = Color(red: 0.05, green: 0.03, blue: 0.15)
    private static let violet = Color(red: 0.16, green: 0.07, blue: 0.40)
    private static let lilac = Color(red: 0.73, green: 0.65, blue: 1)
    /// The green end of a Won Over card's gold-to-green frame.
    private static let mint = Color(red: 0.20, green: 0.83, blue: 0.60)
    /// Room between STAGE and FRIGHT on the tall card for the butterfly, as a share of the letter size.
    private static let signGap: CGFloat = 1.6
    /// How strong the neon sign's wall haze is on cards (1 is the home screen's). Debug builds
    /// launched with `-cardHaze 0.25` use that instead, to compare settings.
    private static var haze: Double {
        #if DEBUG
        if let text = UserDefaults.standard.string(forKey: "cardHaze"), let value = Double(text) { return value }
        #endif
        return 0
    }

    var body: some View {
        let size = shape.size
        ZStack {
            RoundedRectangle(cornerRadius: 36, style: .continuous)
                .fill(LinearGradient(colors: card.isWonOver ? [tint, Self.violet, Self.mint] : [tint, Self.violet, tint],
                                     startPoint: .topLeading, endPoint: .bottomTrailing))
            ZStack(alignment: .topTrailing) {
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(RadialGradient(colors: [Self.violet, Self.deep], center: .top, startRadius: 0, endRadius: 900))
                if shape == .tall { tallLayout } else { wideLayout }
            }
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            .padding(34)
        }
        .frame(width: size.width, height: size.height)
        .environment(\.colorScheme, .dark)
    }

    private var tallLayout: some View {
        VStack(alignment: .leading, spacing: 0) {
            topLine.frame(height: 44, alignment: .leading)
            photoBlock.frame(height: 716).padding(.top, 20)
            HStack(alignment: .center, spacing: 24) {
                verdictBlock(size: 60)
                Spacer(minLength: 0)
                seal(size: 300)
            }
            .frame(height: 316)
            .padding(.top, 16)
            statsRow.padding(.top, 12)
            Spacer(minLength: 12)
            footer
        }
        .padding(.horizontal, 46)
        .padding(.vertical, 36)
    }

    private var wideLayout: some View {
        HStack(alignment: .top, spacing: 36) {
            photoBlock.frame(width: 560)
            VStack(alignment: .leading, spacing: 0) {
                topLine.padding(.top, 8)
                verdictBlock(size: 76).padding(.top, 30)
                Spacer(minLength: 12)
                HStack(alignment: .center, spacing: 28) {
                    seal(size: 400)
                    statsGrid
                }
                Spacer(minLength: 12)
                footer
            }
        }
        .padding(40)
    }

    private var topLine: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 0) {
                if card.isWonOver {
                    Text("WON ").foregroundStyle(Self.lilac)
                    Text("OVER").foregroundStyle(tint)
                } else {
                    Text("HALL OF ").foregroundStyle(Self.lilac)
                    Text("SHAME").foregroundStyle(Theme.pink)
                }
                Text(" · \(card.number.uppercased())").foregroundStyle(Self.lilac)
                Spacer(minLength: 16)
                Text(card.date.formatted(.dateTime.day().month(.abbreviated).year()).uppercased())
                    .foregroundStyle(Self.lilac)
            }
            .font(Theme.label(24, bold: true, fixed: true))
            .tracking(5)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
        }
    }

    /// The villain's photo with their name on a banner. Takes exactly the space it is given: the
    /// photo is cropped to fit it. (The villain's stamp is kept in the card's data but no longer
    /// drawn: the owner preferred the photo clear.)
    private var photoBlock: some View {
        Color.clear
            .overlay {
                if let photo {
                    Image(uiImage: photo).resizable().scaledToFill()
                } else {
                    Self.violet
                }
            }
            .clipped()
            .overlay(alignment: .bottomLeading) {
                Text(card.villainName.uppercased())
                    .font(Theme.label(28, bold: true, fixed: true)).tracking(6)
                    .foregroundStyle(Self.deep)
                    .padding(.vertical, 14).padding(.horizontal, 40)
                    .background(tint)
                    .padding(.bottom, 30)
            }
            .overlay(alignment: .topLeading) {
                if card.rare || name != nil {
                    HStack(spacing: 14) {
                        if card.rare {
                            Text("RARE")
                                .font(Theme.label(22, bold: true, fixed: true)).tracking(4)
                                .foregroundStyle(Self.deep)
                                .padding(.horizontal, 14).padding(.vertical, 6)
                                .background(Color(hex: "#facc15"), in: Capsule())
                        }
                        if let name {
                            Text("\(name)'s take")
                                .font(Theme.body(26, semibold: true, fixed: true))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 14).padding(.vertical, 6)
                                .background(Self.deep.opacity(0.7), in: Capsule())
                        }
                    }
                    .padding(26)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(.white.opacity(0.12), lineWidth: 3))
    }

    private func verdictBlock(size: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            (Text(card.verdict + " ").font(Theme.display(size, fixed: true)).foregroundColor(.white)
             + Text(card.verdictTwist).font(Theme.display(size, italic: true, fixed: true)).foregroundColor(Theme.pink))
                .lineSpacing(-4)
                .lineLimit(3)
                .minimumScaleFactor(0.6)
            Text(card.subline)
                .font(Theme.body(28, fixed: true))
                .foregroundStyle(Color(red: 0.8, green: 0.74, blue: 0.96))
                .lineLimit(2)
                .minimumScaleFactor(0.7)
        }
    }

    private var statsRow: some View {
        HStack(spacing: 12) {
            ForEach(Array(card.stats.enumerated()), id: \.offset) { _, stat in statCell(stat) }
        }
    }

    /// The stats two by two, beside the print in the wide shape.
    private var statsGrid: some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
            ForEach(Array(card.stats.enumerated()), id: \.offset) { _, stat in statCell(stat) }
        }
    }

    private func statCell(_ stat: [String]) -> some View {
        VStack(spacing: 4) {
            Text(stat.first ?? "").font(Theme.label(15, fixed: true)).tracking(2)
                .foregroundStyle(Color(red: 0.64, green: 0.58, blue: 0.85))
                .lineLimit(1).minimumScaleFactor(0.6)
            Text(stat.last ?? "").font(Theme.body(36, semibold: true, fixed: true))
                .foregroundStyle(.white)
                .lineLimit(1).minimumScaleFactor(0.5)
        }
        .padding(.vertical, 14).padding(.horizontal, 8)
        .frame(maxWidth: .infinity)
        .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(Self.lilac.opacity(0.35), lineWidth: 1))
    }

    /// The butterfly and the app's neon sign across the foot of the card. In the tall shape the
    /// pair spans the full width, lining up with the photo and stats above it.
    @ViewBuilder
    private var footer: some View {
        if shape == .tall {
            // "STAGE  FRIGHT" across the content column (920), the butterfly in the gap.
            let width: CGFloat = 920
            let centre = TextOutline.gapCentre(text: AppConfig.appName.uppercased(), fontName: Theme.FontName.body,
                                               tracking: NeonSign.tracking, gap: Self.signGap) ?? 0.5
            NeonSign(text: AppConfig.appName, width: width, steady: true, gap: Self.signGap, haze: Self.haze)
                .overlay(alignment: .leading) {
                    butterfly(size: 140)
                        .offset(x: centre * width - 70)
                }
                .frame(maxWidth: .infinity)
                .frame(height: 140)
        } else {
            // 108 + 20 + 640 = 768, the width of the right-hand column. At 108 the butterfly's
            // wings stand about 1.25 times the letters' height, as on the tall card (measured on
            // the rendered cards; owner found wings the same height as the letters too small).
            HStack(spacing: 20) {
                butterfly(size: 108)
                NeonSign(text: AppConfig.appName, width: 640, steady: true, haze: Self.haze)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 108)
        }
    }

    /// The owner's butterfly with a soft glow of its own colours behind it, so it sits in light
    /// like the neon letters beside it rather than in a dark patch between them.
    private func butterfly(size: CGFloat) -> some View {
        let art = Image("Butterfly").resizable().scaledToFit().frame(width: size, height: size)
        return art
            .background(art.blur(radius: size * 0.16).opacity(0.9 * Self.butterflyGlow))
            .shadow(color: Color(red: 0.75, green: 0.30, blue: 1).opacity(0.7 * Self.butterflyGlow), radius: size * 0.2)
    }

    /// Strength of the butterfly's glow (owner picked 0.5 of the first version). Debug builds launched with `-butterflyGlow 0.5` use that
    /// instead, to compare settings.
    private static var butterflyGlow: Double {
        #if DEBUG
        if let text = UserDefaults.standard.string(forKey: "butterflyGlow"), let value = Double(text) { return value }
        #endif
        return 0.5
    }

    /// The take's ring print as a round seal, ringed in the villain's colour. Not drawn when the
    /// take is gone.
    @ViewBuilder
    private func seal(size: CGFloat) -> some View {
        if let print {
            ZStack {
                Circle().fill(RadialGradient(colors: [Color(red: 0.1, green: 0.05, blue: 0.24), Self.deep], center: .center, startRadius: 0, endRadius: size / 2))
                VoiceprintView(data: print, ink: ink).padding(size * 0.08)
            }
            .frame(width: size, height: size)
            .overlay(Circle().strokeBorder(tint, lineWidth: 5))
            .shadow(color: .black.opacity(0.6), radius: 15, y: 12)
        }
    }
}

/// A card shrunk to fit the space it is given.
struct ScaledCard: View {
    let card: ShameCard
    var shape: CardShape = .tall
    var photo: UIImage?
    var print: VoiceprintData?
    var ink: Ink = VoiceType.storyteller.ink
    var name: String?

    var body: some View {
        let size = shape.size
        GeometryReader { geometry in
            let scale = min(geometry.size.width / size.width, geometry.size.height / size.height)
            ShameCardView(card: card, shape: shape, photo: photo, print: print, ink: ink, name: name)
                .scaleEffect(scale, anchor: .topLeading)
                .frame(width: size.width * scale, height: size.height * scale, alignment: .topLeading)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .aspectRatio(size.width / size.height, contentMode: .fit)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(card.kindName) \(card.number), \(card.villainName): \(card.verdict) \(card.verdictTwist) \(card.subline)")
    }
}
