import SwiftUI

/// The share card, laid out for exactly 1080 × 1920: the print, the stamp, the voice type, what it
/// means and a small app name, as ink on paper (day) or light on black (night).
/// No names, dates, take numbers or other personal details. It uses fixed sizes, explicit colours
/// and no environment objects or animation, so `ImageRenderer` can draw it.
struct ScoreCardView: View {
    static let size = CGSize(width: 1080, height: 1920)

    let appName: String
    let total: Int
    let voiceType: VoiceType
    let voiceprint: VoiceprintData
    let finish: PrintFinish

    var body: some View {
        let palette = finish.palette
        let ink = voiceType.ink
        return ZStack {
            if finish == .night {
                StudioBackground(glow: ink.nightGlow, centerY: 0.34)
            } else {
                PaperBackground()
            }
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    Text("MY VOICE, PRESSED")
                    Spacer()
                    Text(finish.title.uppercased())
                }
                .font(Theme.label(28, bold: true, fixed: true))
                .tracking(7)
                .foregroundStyle(palette.muted)
                .padding(.top, 130)

                ZStack(alignment: .bottomTrailing) {
                    VoiceprintView(data: voiceprint, ink: ink, finish: finish)
                        .frame(width: 900, height: 900)
                        .frame(width: 940)
                    StampView(typeName: voiceType.name, score: total, palette: palette, scale: 2.5)
                        .padding(.bottom, 26)
                }
                .padding(.top, 40)

                HStack(spacing: 24) {
                    Text("MY VOICE IS")
                        .font(Theme.label(30, fixed: true))
                        .tracking(10)
                        .foregroundStyle(palette.muted)
                    if let tier = voiceType.tier.label {
                        Text(tier.uppercased())
                            .font(Theme.label(24, bold: true, fixed: true))
                            .tracking(5)
                            .foregroundStyle(palette.redText)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 7)
                            .overlay(Rectangle().strokeBorder(palette.redText, lineWidth: 3))
                    }
                }
                .padding(.top, 70)

                Text(voiceType.name)
                    .font(Theme.display(84, fixed: true))
                    .foregroundStyle(finish == .night ? palette.text : ink.dayColor)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                    .padding(.top, 18)

                Text(voiceType.summary)
                    .font(Theme.body(40, fixed: true))
                    .lineSpacing(12)
                    .foregroundStyle(palette.soft)
                    .padding(.top, 30)

                Spacer(minLength: 0)

                Rule(color: palette.rule, thickness: 4)
                HStack {
                    Text(appName.uppercased())
                    Spacer()
                    Text("SCORE \(total)")
                }
                .font(Theme.label(28, bold: true, fixed: true))
                .tracking(7)
                .foregroundStyle(palette.text)
                .padding(.top, 28)
                .padding(.bottom, 100)
            }
            .padding(.horizontal, 70)
        }
        .frame(width: Self.size.width, height: Self.size.height)
        .clipped()
    }
}

/// Choosing the finish before sharing: a preview of the card, a day/night switch and the share button.
@MainActor
struct SharePrintView: View {
    let total: Int
    let voiceType: VoiceType
    let voiceprint: VoiceprintData
    /// The finish that matches the screen the user came from.
    let initial: PrintFinish

    @Environment(\.dismiss) private var dismiss
    @State private var chosen: PrintFinish?
    @State private var shared: SharedImage?
    @State private var shareFailed = false

    private var finish: PrintFinish { chosen ?? initial }

    private var card: ScoreCardView {
        ScoreCardView(appName: AppConfig.appName, total: total, voiceType: voiceType, voiceprint: voiceprint, finish: finish)
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 18) {
                GeometryReader { geometry in
                    let scale = min(geometry.size.width / ScoreCardView.size.width, geometry.size.height / ScoreCardView.size.height)
                    card
                        .scaleEffect(scale)
                        .frame(width: ScoreCardView.size.width * scale, height: ScoreCardView.size.height * scale)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Preview of your share card, \(finish.title)")
                SquareSwitch(
                    options: PrintFinish.allCases,
                    title: { $0.title },
                    selection: Binding(get: { finish }, set: { chosen = $0 })
                )
                .accessibilityElement(children: .contain)
                .accessibilityLabel("Finish")
                Button("Share") { share() }
                    .buttonStyle(.voicePrimary)
            }
            .padding(20)
            .pageBackground()
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } }
            }
            .sheet(item: $shared) { item in ShareSheet(items: [item.image]) }
            .alert("Couldn't make the share image", isPresented: $shareFailed) {
                Button("OK", role: .cancel) {}
            }
        }
    }

    private func share() {
        if let image = ShareCard.render(card, size: ScoreCardView.size) {
            shared = SharedImage(image: image)
        } else {
            shareFailed = true
        }
    }
}
