import SwiftUI

/// The voice while it is being recorded: stacked glowing lines flowing left to right, all following
/// the same series of values (the live microphone level). A port of `ribbons()` in `design/make4.js`.
/// Pure drawing: the same values, progress and phase always give the same picture.
struct RibbonsView: View {
    /// The series the lines follow, oldest first, each 0...1. Empty draws level lines.
    let values: [Double]
    /// How much of the width has been reached, 0...1. The values are spread over that part.
    var progress: Double = 1
    /// Number of lines.
    var count = 22
    /// How tall the movement is, as a share of the view's height.
    var swing: Double = 0.52
    /// Shifts the small ripple along the lines; animate it to make them drift.
    var phase: Double = 0
    /// One colour for every line. Nil uses the studio's amber-to-orange range.
    var tint: Color? = nil
    /// Draws a thin vertical line where the recording has got to.
    var showsCursor = false

    var body: some View {
        let series = values
        let reached = progress
        let lines = count
        let height = swing
        let shift = phase
        let colour = tint
        let cursor = showsCursor
        return Canvas { context, size in
            RibbonsPainter.draw(series, progress: reached, count: lines, swing: height, phase: shift, tint: colour, cursor: cursor, in: context, size: size)
        }
        .shadow(color: (tint ?? Theme.rgb(0xFF963C)).opacity(tint == nil ? 0.5 : 0.25), radius: 8)
        .accessibilityHidden(true)
    }
}

enum RibbonsPainter {
    /// Points along each full-width line.
    static let steps = 120

    static func draw(_ values: [Double], progress: Double, count: Int, swing: Double, phase: Double, tint: Color?, cursor: Bool, in context: GraphicsContext, size: CGSize) {
        let width = Double(size.width)
        let height = Double(size.height)
        guard width > 4, height > 4, count > 0 else { return }
        let reached = min(max(progress, 0), 1)
        let last = Int((Double(steps) * reached).rounded())
        let middle = height / 2
        let amplitude = height * swing
        let ripple = height * 0.014
        let style = StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round)

        if last > 0 {
            for line in 0..<count {
                let f = count > 1 ? Double(line) / Double(count - 1) : 0.5
                let fromMiddle = abs(f - 0.5)
                var path = Path()
                for step in 0...last {
                    let x = Double(step) / Double(steps) * width
                    let value = sample(values, at: Double(step) / Double(last))
                    let follow = (value - 0.5) * amplitude * (1 - fromMiddle * 1.5)
                    let offset = (f - 0.5) * amplitude * 0.62
                    let wave = ripple * sin(Double(step) * 0.12 + Double(line) * 0.6 + phase)
                    let point = CGPoint(x: x, y: middle - follow + offset + wave)
                    if step == 0 { path.move(to: point) } else { path.addLine(to: point) }
                }
                let lightness = 0.58 + 0.10 * sin(Double(line))
                let colour = tint ?? Theme.hsl(18 + f * 26, 1, lightness)
                context.stroke(path, with: .color(colour.opacity(0.25 + 0.7 * (1 - fromMiddle * 2))), style: style)
            }
        }

        if cursor {
            var line = Path()
            let x = reached * width
            line.move(to: CGPoint(x: x, y: height * 0.12))
            line.addLine(to: CGPoint(x: x, y: height * 0.88))
            context.stroke(line, with: .color(Theme.studio.text.opacity(0.7)), lineWidth: 1.5)
        }
    }

    /// The value at `fraction` (0...1) of the series. An empty series reads as the middle (a level line).
    static func sample(_ values: [Double], at fraction: Double) -> Double {
        guard !values.isEmpty else { return 0.5 }
        let index = Int((min(max(fraction, 0), 1) * Double(values.count - 1)).rounded())
        return min(max(values[min(max(index, 0), values.count - 1)], 0), 1)
    }
}
