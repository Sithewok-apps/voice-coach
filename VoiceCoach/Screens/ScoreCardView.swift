import SwiftUI

/// The share card, laid out for exactly 1080 × 1920: the glowing print on the dark stage, the voice
/// type in italic serif, what it means, the score and a small app name.
/// No names, dates, take numbers or other personal details. It uses fixed sizes, explicit colours
/// and no environment objects or animation, so `ImageRenderer` can draw it.
struct ScoreCardView: View {
    static let size = CGSize(width: 1080, height: 1920)

    let appName: String
    let total: Int
    let voiceType: VoiceType
    let voiceprint: VoiceprintData

    var body: some View {
        let palette = Theme.nerve
        let ink = voiceType.ink
        return ZStack {
            StageBackground(glow: ink.stageGlow, centerY: 0.34)
            VStack(alignment: .leading, spacing: 0) {
                Text("MY VOICE PRINT")
                    .font(Theme.label(28, bold: true, fixed: true))
                    .tracking(7)
                    .foregroundStyle(palette.muted)
                    .padding(.top, 130)

                VoiceprintView(data: voiceprint, ink: ink)
                    .frame(width: 900, height: 900)
                    .frame(width: 940)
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
                            .foregroundStyle(palette.pink)
                            .padding(.horizontal, 20)
                            .padding(.vertical, 8)
                            .overlay(Capsule().strokeBorder(palette.pink, lineWidth: 3))
                    }
                }
                .padding(.top, 70)

                Text(voiceType.name)
                    .font(Theme.display(100, italic: true, fixed: true))
                    .foregroundStyle(palette.text)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                    .padding(.top, 14)

                Text(voiceType.summary)
                    .font(Theme.body(40, fixed: true))
                    .lineSpacing(12)
                    .foregroundStyle(palette.soft)
                    .padding(.top, 26)

                Spacer(minLength: 0)

                Rule(color: palette.hairline, thickness: 3)
                HStack {
                    Text(appName.uppercased())
                        .foregroundStyle(palette.text)
                    Spacer()
                    Text("SCORE \(total)")
                        .foregroundStyle(palette.pink)
                }
                .font(Theme.label(28, bold: true, fixed: true))
                .tracking(7)
                .padding(.top, 28)
                .padding(.bottom, 100)
            }
            .padding(.horizontal, 70)
        }
        .frame(width: Self.size.width, height: Self.size.height)
        .clipped()
    }
}

/// Before sharing: a preview of the card and the share button.
@MainActor
struct SharePrintView: View {
    let total: Int
    let voiceType: VoiceType
    let voiceprint: VoiceprintData

    @Environment(\.dismiss) private var dismiss
    @State private var shared: SharedImage?
    @State private var shareFailed = false

    private var card: ScoreCardView {
        ScoreCardView(appName: AppConfig.appName, total: total, voiceType: voiceType, voiceprint: voiceprint)
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 18) {
                GeometryReader { geometry in
                    let scale = min(geometry.size.width / ScoreCardView.size.width, geometry.size.height / ScoreCardView.size.height)
                    card
                        .scaleEffect(scale)
                        .frame(width: ScoreCardView.size.width * scale, height: ScoreCardView.size.height * scale)
                        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Preview of your share card")
                Button("Share") { share() }
                    .buttonStyle(.voicePrimary)
            }
            .padding(20)
            .stageBackground()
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
