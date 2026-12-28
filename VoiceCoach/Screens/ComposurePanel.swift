import SwiftUI

/// "Composure" on a result: what happened around each curveball card, in plain words.
struct ComposurePanel: View {
    let results: [ComposureResult]

    private var palette: Palette { Theme.nerve }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Composure")
                .displayFont(.title3)
                .foregroundStyle(palette.text)
                .accessibilityAddTraits(.isHeader)
            Text("The 4 seconds before each curveball against the 4 seconds after it.")
                .font(Theme.body(14, relativeTo: .footnote))
                .foregroundStyle(palette.muted)
            ForEach(results) { result in
                card(result)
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
