import SwiftUI

/// Generative art drawn from one take: three glowing blobs shaped by the pitch contour, a ring of
/// ticks that follows the loudness, and a dark disc in the middle for the score. The blobs lie over
/// each other like coloured gels, and the whole print is screen-blended onto the dark page so it glows.
///
/// Everything drawn is a pure function of `data` and `progress`, so the same take always gives the
/// same picture, and with `progress` 1 (the default) it renders through `ImageRenderer` with no
/// animation state. The mapping from measurements to shape is in `VoiceprintShape` and NOTES.md.
struct VoiceprintView: View {
    let data: VoiceprintData
    /// Shown in the centre disc. Nil leaves the disc empty (the record button sits there).
    var score: Int? = nil
    /// How much of the print has formed, going round the circle: 0 is nothing, 1 is the whole print.
    var progress: Double = 1

    var body: some View {
        // Plain copies, so the drawing closure needs nothing from the view itself.
        let shown = data
        let formedPart = progress
        return GeometryReader { geometry in
            let side = min(geometry.size.width, geometry.size.height)
            ZStack {
                Canvas { context, size in
                    VoiceprintPainter.draw(shown, progress: formedPart, in: context, size: size)
                }
                .blendMode(.screen)
                Circle()
                    .fill(Theme.background)
                    .frame(width: side * VoiceprintPainter.discShare, height: side * VoiceprintPainter.discShare)
                if let score {
                    Text("\(score)")
                        .displayFont(size: side * 0.1)
                        .foregroundStyle(Color.white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                        .frame(width: side * VoiceprintPainter.discShare * 0.86)
                }
            }
            .frame(width: geometry.size.width, height: geometry.size.height)
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(score.map { "Voiceprint. Voice Score \($0) out of 100" } ?? "Voiceprint")
    }
}

/// Draws a voiceprint into a canvas. Kept apart from the view so it can run wherever the canvas draws.
enum VoiceprintPainter {
    /// Diameter of the dark centre disc as a share of the print's width.
    static let discShare: CGFloat = 0.245

    static func draw(_ data: VoiceprintData, progress: Double, in context: GraphicsContext, size: CGSize) {
        let radius = Double(min(size.width, size.height)) / 2
        guard radius > 4 else { return }
        let center = CGPoint(x: size.width / 2, y: size.height / 2)

        // The tick ring. Fewer filler words make it brighter.
        let ring = VoiceprintShape.ticks(
            center: center,
            inner: radius * 0.76,
            shortest: radius * 0.03,
            longest: radius * 0.22,
            loudness: data.loudness,
            progress: progress
        )
        let stroke = StrokeStyle(lineWidth: CGFloat(max(1, radius * 0.008)), lineCap: .round)
        var waiting = context
        waiting.opacity = 0.22
        waiting.stroke(ring.waiting, with: .color(Theme.lilac), style: stroke)
        var formed = context
        formed.opacity = 0.5 + 0.4 * data.fillers
        formed.stroke(ring.formed, with: .color(Theme.lilac), style: stroke)

        // The three blobs. Expression sets how far they reach; Clarity sets how sharp the edges are;
        // Steadiness widens the inner (sun) layer.
        let amplitude = 0.4 + 0.6 * data.expression
        let blur = CGFloat(radius * (0.01 + 0.02 * (1 - data.clarity)))
        for layer in VoiceprintShape.layers {
            let profile = VoiceprintShape.profile(data, layer: layer.index, progress: progress)
            let base = radius * (layer.base + (layer.index == 2 ? 0.05 * data.steadiness : 0))
            let reach = radius * layer.reach * amplitude
            let path = VoiceprintShape.blob(
                center: center,
                base: base,
                amplitude: reach,
                profile: profile,
                startAngle: layer.startAngle,
                clockwise: layer.clockwise
            )
            var paint = context
            paint.opacity = layer.opacity
            paint.addFilter(.blur(radius: blur))
            paint.fill(
                path,
                with: .radialGradient(
                    Gradient(colors: layer.colors),
                    center: center,
                    startRadius: CGFloat(radius * 0.2),
                    endRadius: CGFloat(base + reach)
                )
            )
        }
    }
}

/// The finished print drawing itself in over about 1.2 seconds, for the result screen.
/// With Reduce Motion it simply appears.
struct FormingVoiceprint: View {
    static let seconds = 1.2

    let data: VoiceprintData
    let score: Int

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var started: Date?
    @State private var finished = false

    var body: some View {
        Group {
            if reduceMotion || finished {
                VoiceprintView(data: data, score: score)
            } else {
                TimelineView(.animation) { timeline in
                    VoiceprintView(data: data, score: score, progress: progress(at: timeline.date))
                }
            }
        }
        .task {
            started = Date()
            try? await Task.sleep(nanoseconds: 1_300_000_000)
            finished = true
        }
    }

    /// Eases out: quick at first, settling at the end.
    private func progress(at date: Date) -> Double {
        guard let started else { return 0 }
        let t = min(max(date.timeIntervalSince(started) / Self.seconds, 0), 1)
        return 1 - (1 - t) * (1 - t)
    }
}
