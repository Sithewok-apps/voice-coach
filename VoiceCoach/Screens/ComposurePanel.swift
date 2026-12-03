import SwiftUI

/// "Composure" on a result: what happened around each curveball card, in plain words.
/// Without the purchase only the first card's result is shown; the rest are part of the unlock.
struct ComposurePanel: View {
    let results: [ComposureResult]
    let unlocked: Bool
    let onUnlock: () -> Void

    private var palette: Palette { Theme.nerve }
    private var shown: [ComposureResult] { unlocked ? results : Array(results.prefix(1)) }
    private var hiddenCount: Int { results.count - shown.count }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Composure")
                .displayFont(.title3)
                .foregroundStyle(palette.text)
                .accessibilityAddTraits(.isHeader)
            Text("The 4 seconds before each curveball against the 4 seconds after it.")
                .font(Theme.body(14, relativeTo: .footnote))
                .foregroundStyle(palette.muted)
            ForEach(shown) { result in
                card(result)
            }
            if hiddenCount > 0 {
                Button(action: onUnlock) {
                    HStack(spacing: 8) {
                        Image(systemName: "lock.fill")
                        Text(hiddenCount == 1 ? "1 more card · Locked" : "\(hiddenCount) more cards · Locked")
                    }
                }
                .buttonStyle(.voiceQuiet)
                .accessibilityHint("Opens the unlock page")
            }
        }
    }

    private func card(_ result: ComposureResult) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("\(LabelText.clock(result.time)) · \(result.card)")
                .capsLabel(size: 11, tracking: 1.5, color: palette.muted)
                .fixedSize(horizontal: false, vertical: true)
            Text(result.headline)
                .font(Theme.display(22, relativeTo: .title3, italic: true))
                .foregroundStyle(result.outcome == .unknown ? palette.soft : palette.text)
            Text(result.detail)
                .font(Theme.body(15, relativeTo: .subheadline))
                .foregroundStyle(palette.soft)
                .fixedSize(horizontal: false, vertical: true)
        }
        .themeCard()
        .accessibilityElement(children: .combine)
    }
}
