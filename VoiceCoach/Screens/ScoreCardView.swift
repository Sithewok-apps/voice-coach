import SwiftUI

/// The share card, laid out for exactly 1080 × 1920: the voiceprint, the voice type, the score and a
/// small app name. No names, dates or other personal details. It uses fixed sizes, explicit colours
/// and no environment objects or animation, so `ImageRenderer` can draw it.
struct ScoreCardView: View {
    static let size = CGSize(width: 1080, height: 1920)

    let appName: String
    let total: Int
    let typeName: String
    let summary: String
    let voiceprint: VoiceprintData

    var body: some View {
        ZStack {
            Theme.background
            RadialGradient(
                colors: [Theme.glow, Theme.background],
                center: UnitPoint(x: 0.5, y: 0.36),
                startRadius: 0,
                endRadius: 1200
            )
            VStack(spacing: 0) {
                Text("VOICEPRINT")
                    .font(.system(size: 34, weight: .medium, design: .monospaced))
                    .tracking(12)
                    .foregroundStyle(Theme.muted)
                    .padding(.top, 150)
                VoiceprintView(data: voiceprint, score: total)
                    .frame(width: 940, height: 940)
                    .padding(.top, 50)
                Text("MY VOICE IS")
                    .font(.system(size: 34, weight: .medium, design: .monospaced))
                    .tracking(12)
                    .foregroundStyle(Theme.muted)
                    .padding(.top, 40)
                Text(typeName)
                    .displayFont(size: 92)
                    .foregroundStyle(Theme.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                    .frame(width: 960)
                    .padding(.top, 22)
                Text(summary)
                    .font(.system(size: 42, weight: .regular))
                    .lineSpacing(12)
                    .foregroundStyle(Theme.soft)
                    .multilineTextAlignment(.center)
                    .frame(width: 880)
                    .padding(.top, 36)
                Spacer(minLength: 0)
                Text(appName.uppercased())
                    .font(.system(size: 30, weight: .semibold, design: .monospaced))
                    .tracking(10)
                    .foregroundStyle(Theme.lilac)
                    .padding(.bottom, 110)
            }
        }
        .frame(width: Self.size.width, height: Self.size.height)
    }
}
