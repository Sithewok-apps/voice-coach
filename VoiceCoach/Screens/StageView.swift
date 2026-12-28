import SwiftUI

/// The first tab: the butterfly in a spotlight with the latest take's line through its wings, the
/// name as a neon sign, and the two ways in to a take: Record, and
/// Surprise me (a random prompt with 10 seconds to prepare). The audience and options are chosen
/// on the recording screen itself.
@MainActor
struct StageView: View {
    @EnvironmentObject private var history: HistoryStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize
    /// What to say, fixed when a button is tapped.
    @State private var launch: TakeLaunch?
    @State private var lastSurprise: String?

    private var palette: Palette { Theme.nerve }

    /// The line follows the pitch contour of the latest take. Before the first take it is a fixed sample.
    private var line: [Double] {
        let contour = history.latest?.take?.voiceprint.contour ?? VoiceprintData.sample.contour
        return contour.map { ($0 + 1) / 2 }
    }

    private var countLine: String {
        switch history.entries.count {
        case 0: return "No takes yet"
        case 1: return "1 take"
        default: return "\(history.entries.count) takes"
        }
    }

    var body: some View {
        GeometryReader { geometry in
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    VStack(alignment: .leading, spacing: 0) {
                        HStack(spacing: 8) {
                            Text(countLine).capsLabel(color: palette.muted)
                            Spacer()
                            SettingsGear()
                        }
                        .padding(.top, 6)
                        hero(height: max(200, geometry.size.height * 0.36))
                        NeonSign(text: AppConfig.appName)
                            .frame(maxWidth: .infinity)
                            .padding(.top, 14)
                        headline
                            .frame(maxWidth: .infinity)
                            .padding(.top, 28)
                        Spacer(minLength: 24)
                        Button {
                            launch = TakeLaunch(piece: nil)
                        } label: {
                            HStack(spacing: 12) {
                                Circle().fill(palette.onAccent).frame(width: 12, height: 12)
                                Text("Record")
                            }
                        }
                        .buttonStyle(.voicePrimary)
                        Button {
                            surpriseMe()
                        } label: {
                            HStack(spacing: 10) {
                                Image(systemName: "shuffle")
                                Text("Surprise me")
                            }
                        }
                        .buttonStyle(.voiceQuiet)
                        .padding(.top, 10)
                        .accessibilityHint("A random prompt, 10 seconds to prepare, then recording starts")
                        footer
                            .frame(maxWidth: .infinity)
                            .padding(.top, 14)
                            .padding(.bottom, 20)
                    }
                    .frame(minHeight: geometry.size.height)
                }
                .padding(.horizontal, 24)
            }
        }
        .stageBackground(centerY: 0.36)
        .fullScreenCover(item: $launch) { launch in
            CheckFlowView(piece: launch.piece, surprise: launch.surprise)
        }
        .testID("screen.stage", container: true)
    }

    /// "Turn butterflies into confidence.", centred, the last word in the accent gradient.
    private var headline: some View {
        VStack(spacing: 0) {
            Text("Turn butterflies")
                .font(Theme.display(34, relativeTo: .largeTitle))
                .foregroundStyle(palette.text)
            HStack(alignment: .firstTextBaseline, spacing: 9) {
                Text("into")
                    .font(Theme.display(34, relativeTo: .largeTitle))
                    .foregroundStyle(palette.text)
                Text("confidence.")
                    .font(Theme.display(34, relativeTo: .largeTitle, italic: true))
                    .foregroundStyle(Theme.gradient)
            }
        }
        .multilineTextAlignment(.center)
        // At the largest text sizes the words wrap instead of being cut off.
        .lineLimit(typeSize.isAccessibilitySize ? nil : 1)
        .minimumScaleFactor(0.6)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Turn butterflies into confidence.")
        .accessibilityAddTraits(.isHeader)
    }

    /// Draws a Surprise Topic from every prompt in the Library. With none to draw, an ordinary
    /// take opens.
    private func surpriseMe() {
        let drawn = SurpriseTopic.draw(avoiding: lastSurprise)
        if let drawn { lastSurprise = drawn.id }
        launch = TakeLaunch(piece: drawn, surprise: drawn != nil)
    }

    /// The butterfly in a spotlight on the stage, with the latest take's line running softly
    /// through its wings. The beam reaches up to the top of the screen; the line drifts gently,
    /// and with Reduce Motion it stays still.
    private func hero(height: CGFloat) -> some View {
        let wings = min(210, height * 0.72)
        return ZStack {
            Ellipse()
                .fill(EllipticalGradient(colors: [Color(red: 0.9, green: 0.67, blue: 1).opacity(0.45), .clear], center: .center, startRadiusFraction: 0, endRadiusFraction: 0.5))
                .frame(height: 46)
                .blur(radius: 4)
                .frame(maxHeight: .infinity, alignment: .bottom)
            TimelineView(.animation(minimumInterval: 1.0 / 24, paused: reduceMotion)) { timeline in
                let seconds = timeline.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 3600)
                RibbonsView(values: line, count: 7, swing: 0.3, phase: reduceMotion ? 0 : seconds * 0.9)
            }
            .frame(height: wings * 0.62)
            .opacity(0.5)
            .offset(y: -height * 0.1)
            Circle()
                .fill(RadialGradient(colors: [Color(red: 0.75, green: 0.35, blue: 1).opacity(0.40), .clear], center: .center, startRadius: 0, endRadius: wings * 0.48))
                .frame(width: wings, height: wings)
                .offset(y: -height * 0.1)
            Image("Butterfly")
                .resizable()
                .scaledToFit()
                .frame(width: wings, height: wings)
                .offset(y: -height * 0.1)
        }
        .frame(height: height)
        .frame(maxWidth: .infinity)
        .background(alignment: .bottom) {
            SpotlightBeam()
                .frame(height: height + 110)
                .padding(.horizontal, -24)
        }
        .accessibilityHidden(true)
    }

    private var footer: some View {
        VStack(spacing: 6) {
            // One line on every phone and text size (owner disliked it wrapping): shrink to fit.
            Text("Your voice never leaves your phone").capsLabel(size: 11, tracking: 2, color: palette.muted)
                .lineLimit(1).minimumScaleFactor(0.6)
            if let latest = history.latest {
                Text("Last take · \(LabelText.number(history.entries.count)) · Score \(latest.total)")
                    .capsLabel(size: 11, tracking: 2, color: palette.muted)
                    .lineLimit(1).minimumScaleFactor(0.6)
                    .accessibilityLabel("Last take: Voice Score \(latest.total) out of 100")
            }
            if history.saveFailed {
                Text("Your latest take couldn't be saved to this iPhone's storage.")
                    .font(Theme.body(13, relativeTo: .footnote))
                    .foregroundStyle(Theme.warning)
            }
        }
    }
}
