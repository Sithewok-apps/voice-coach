import SwiftUI

/// The result of one Voice Score check: the voiceprint drawing in, the voice type, the score,
/// sub-score chips, tips and the share card.
/// Free users see the voiceprint, the type, the total and one sub-score. The rest is part of Pro.
@MainActor
struct ResultView: View {
    let analysis: Analysis
    /// Which saved take this is (1 for the first), for the header line.
    let number: Int
    let onAgain: () -> Void

    @EnvironmentObject private var entitlements: Entitlements
    @State private var showPaywall = false
    @State private var shared: SharedImage?
    @State private var shareFailed = false

    private var voiceType: VoiceType { analysis.voiceType }

    /// The sub-scores this user can see: all of them with Pro, otherwise the first one measured.
    private var visible: [Metric] {
        entitlements.isPro ? analysis.available : Array(analysis.available.prefix(1))
    }

    private var locked: [Metric] {
        analysis.available.filter { !visible.contains($0) }
    }

    private var tips: [CoachTip] {
        Tips.tips(for: analysis).filter { visible.contains($0.metric) }
    }

    private var numberLine: String {
        let digits = String(max(number, 1))
        return "Voiceprint Nº " + String(repeating: "0", count: max(0, 4 - digits.count)) + digits
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 22) {
                HStack {
                    Text(numberLine).capsLabel()
                    Spacer()
                    Text(Date().formatted(.dateTime.day(.twoDigits).month(.abbreviated))).capsLabel()
                }
                FormingVoiceprint(data: analysis.voiceprint, score: analysis.total)
                    .frame(maxWidth: 380)
                identity
                chips
                if !locked.isEmpty {
                    Button {
                        showPaywall = true
                    } label: {
                        Label("See all your scores and tips with Pro", systemImage: "lock.open")
                    }
                    .buttonStyle(.voiceQuiet)
                }
                if let note = analysis.skipNote {
                    Label(note, systemImage: "info.circle")
                        .font(.footnote)
                        .foregroundStyle(Theme.muted)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                if !tips.isEmpty || entitlements.isPro { tipsSection }

                Button {
                    share()
                } label: {
                    Label("Share my voiceprint", systemImage: "square.and.arrow.up")
                }
                .buttonStyle(.voicePrimary)
                Button("Record again", action: onAgain)
                    .buttonStyle(.voiceQuiet)
            }
            .padding(20)
        }
        .sheet(isPresented: $showPaywall) { PaywallView(config: AppConfig.paywall) }
        .sheet(item: $shared) { item in ShareSheet(items: [item.image]) }
        .alert("Couldn't make the share image", isPresented: $shareFailed) {
            Button("OK", role: .cancel) {}
        }
    }

    /// "YOUR VOICE IS", the type name and what it means.
    private var identity: some View {
        VStack(spacing: 10) {
            Text("Your voice is").capsLabel(tracking: 4)
            Text(voiceType.name)
                .displayFont(.title)
                .foregroundStyle(Theme.ink)
                .multilineTextAlignment(.center)
                .minimumScaleFactor(0.7)
                .accessibilityAddTraits(.isHeader)
            Text(voiceType.summary)
                .font(.body)
                .lineSpacing(4)
                .foregroundStyle(Theme.soft)
                .multilineTextAlignment(.center)
            if let register = VoiceType.registerLine(medianHz: analysis.measures.medianPitchHz) {
                Text(register)
                    .font(.footnote)
                    .foregroundStyle(Theme.muted)
                    .multilineTextAlignment(.center)
            }
            Text(Tips.headline(for: analysis))
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.ink)
                .multilineTextAlignment(.center)
                .padding(.top, 4)
        }
        .frame(maxWidth: .infinity)
    }

    /// One chip per measured sub-score. Locked ones open the paywall.
    private var chips: some View {
        VStack(alignment: .leading, spacing: 12) {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 100), spacing: 10)], spacing: 10) {
                ForEach(visible) { metric in
                    ScoreChip(metric: metric, score: analysis.scores[metric])
                }
                ForEach(locked) { metric in
                    Button {
                        showPaywall = true
                    } label: {
                        ScoreChip(metric: metric, score: nil)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("\(metric.title), locked")
                    .accessibilityHint("Opens Pro options")
                }
            }
            ForEach(visible) { metric in
                Text("\(metric.title): \(metric.blurb)")
                    .font(.footnote)
                    .foregroundStyle(Theme.muted)
            }
        }
    }

    private var tipsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Tips").displayFont(.title3).foregroundStyle(Theme.ink)
            if entitlements.isPro {
                tipCard(title: "For \(voiceType.name)", text: voiceType.growthTip)
            }
            ForEach(tips) { tip in
                tipCard(title: tip.metric.title, text: tip.text)
            }
        }
    }

    private func tipCard(title: String, text: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).capsLabel(tracking: 1.5)
            Text(text).foregroundStyle(Theme.ink)
        }
        .themeCard()
    }

    private func share() {
        let card = ScoreCardView(
            appName: AppConfig.appName,
            total: analysis.total,
            typeName: voiceType.name,
            summary: voiceType.summary,
            voiceprint: analysis.voiceprint
        )
        if let image = ShareCard.render(card, size: ScoreCardView.size) {
            shared = SharedImage(image: image)
        } else {
            shareFailed = true
        }
    }
}
