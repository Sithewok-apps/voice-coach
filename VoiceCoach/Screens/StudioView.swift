import SwiftUI

/// The first tab: the dark studio, one living line and the way in to recording a take.
@MainActor
struct StudioView: View {
    @EnvironmentObject private var history: HistoryStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var showCheck = false

    private var palette: Palette { Theme.studio }

    /// The line follows the pitch contour of the latest take. Before the first take it is a fixed sample.
    private var line: [Double] {
        let contour = history.latest?.take?.voiceprint.contour ?? VoiceprintData.sample.contour
        return contour.map { ($0 + 1) / 2 }
    }

    private var countLine: String {
        switch history.entries.count {
        case 0: return "No takes yet"
        case 1: return "1 take pressed"
        default: return "\(history.entries.count) takes pressed"
        }
    }

    var body: some View {
        GeometryReader { geometry in
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    HStack {
                        Text("The studio").capsLabel(color: palette.muted)
                        Spacer()
                        Text(countLine).capsLabel(color: palette.muted)
                    }
                    .padding(.top, 18)
                    ribbons
                        .frame(height: max(140, geometry.size.height * 0.3))
                        .padding(.vertical, 12)
                    Spacer(minLength: 12)
                    Text("What does your voice look like?")
                        .font(Theme.display(34, relativeTo: .largeTitle))
                        .foregroundStyle(palette.text)
                        .minimumScaleFactor(0.7)
                        .accessibilityAddTraits(.isHeader)
                    Text("Read for 30 seconds. We press it into a print that’s yours alone.")
                        .font(Theme.body(18))
                        .lineSpacing(4)
                        .foregroundStyle(palette.soft)
                        .padding(.top, 14)
                    Button {
                        showCheck = true
                    } label: {
                        HStack(spacing: 12) {
                            Circle().fill(palette.red).frame(width: 12, height: 12)
                            Text("Record a take")
                            Spacer(minLength: 8)
                            Image(systemName: "arrow.right")
                        }
                    }
                    .buttonStyle(.voicePrimary)
                    .padding(.top, 26)
                    footer
                        .padding(.top, 14)
                        .padding(.bottom, 20)
                }
                .padding(.horizontal, 24)
                .frame(minHeight: geometry.size.height)
            }
        }
        .studioBackground(centerY: 0.42)
        .environment(\.colorScheme, .dark)
        .fullScreenCover(isPresented: $showCheck) { CheckFlowView() }
    }

    /// The line drifts gently. With Reduce Motion it stays still.
    private var ribbons: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 24, paused: reduceMotion)) { timeline in
            let seconds = timeline.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 3600)
            RibbonsView(values: line, count: 9, swing: 0.3, phase: reduceMotion ? 0 : seconds * 0.9)
        }
    }

    private var footer: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Nothing leaves your phone").capsLabel(size: 11, tracking: 2, color: palette.muted)
            if let latest = history.latest {
                Text("Last take · \(LabelText.number(history.entries.count)) · Score \(latest.total)")
                    .capsLabel(size: 11, tracking: 2, color: palette.muted)
                    .accessibilityLabel("Last take: Voice Score \(latest.total) out of 100")
            }
            if history.saveFailed {
                Text("Your latest take couldn't be saved to this iPhone's storage.")
                    .font(Theme.body(13, relativeTo: .footnote))
                    .foregroundStyle(palette.redText)
            }
        }
    }
}
