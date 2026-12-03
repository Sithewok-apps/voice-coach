import SwiftUI

/// The red rubber stamp on a pressed print: the voice type over "PRESSED · SCORE 74", in a double
/// frame, set at a slight angle. Fixed sizes (it is part of the artwork); `scale` enlarges all of it.
struct StampView: View {
    let typeName: String
    let score: Int
    let palette: Palette
    var scale: CGFloat = 1

    var body: some View {
        let red = palette.isNight ? palette.redText : palette.red
        return VStack(spacing: 5 * scale) {
            Text(typeName.uppercased())
                .font(Theme.display(15 * scale, fixed: true))
                .tracking(1.5 * scale)
            Text("PRESSED · SCORE \(score)")
                .font(Theme.label(10 * scale, bold: true, fixed: true))
                .tracking(2.5 * scale)
        }
        .lineLimit(1)
        // The lettering uses the red that passes 4.5:1 on this surface; the frame keeps record red.
        .foregroundStyle(palette.redText)
        .padding(.horizontal, 18 * scale)
        .padding(.vertical, 13 * scale)
        .background(palette.background.opacity(0.86))
        .overlay(Rectangle().strokeBorder(red, lineWidth: 1 * scale).padding(5.5 * scale))
        .overlay(Rectangle().strokeBorder(red, lineWidth: 3.5 * scale))
        .fixedSize()
        .rotationEffect(.degrees(-7))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(typeName). Voice Score \(score) out of 100")
    }
}
