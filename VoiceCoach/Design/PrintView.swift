import SwiftUI

/// How a print is finished: ink on paper by day, the same lines glowing on black by night.
enum PrintFinish: String, CaseIterable, Identifiable {
    case day, night

    var id: String { rawValue }

    init(_ scheme: ColorScheme) {
        self = scheme == .dark ? .night : .day
    }

    var palette: Palette { self == .night ? Theme.studio : Theme.paper }
    var title: String { self == .night ? "Night print" : "Day print" }
}

/// The print: concentric lines shaped by one take (see `PrintGeometry`), in the voice type's ink.
///
/// Everything drawn is a pure function of `data`, `ink`, `finish` and `progress`, so the same take
/// always gives the same picture, and with `progress` 1 (the default) it renders through
/// `ImageRenderer` with no animation state. The view draws lines only; the page behind it supplies
/// the paper or the dark.
struct VoiceprintView: View {
    let data: VoiceprintData
    var ink: Ink = VoiceType.storyteller.ink
    var finish: PrintFinish = .day
    /// How much of the print has been drawn, ring by ring from the centre: 0 nothing, 1 all of it.
    var progress: Double = 1

    var body: some View {
        // Plain copies, so the drawing closure needs nothing from the view itself.
        let layout = PrintGeometry.layout(for: data)
        let night = finish == .night
        var colours: [Color] = []
        for ring in 0..<layout.rings {
            let fraction = layout.rings > 1 ? Double(ring) / Double(layout.rings - 1) : 0
            colours.append(ink.color(at: fraction, night: night))
        }
        let ringColours = colours
        let shown = progress
        let glow = ink.nightColor
        return GeometryReader { geometry in
            let side = min(geometry.size.width, geometry.size.height)
            Canvas { context, size in
                PrintPainter.draw(layout, colours: ringColours, progress: shown, in: context, size: size)
            }
            .opacity(night ? 1 : 0.93)
            .shadow(color: night ? glow.opacity(0.55) : Color.clear, radius: night ? side * 0.018 : 0)
            .frame(width: geometry.size.width, height: geometry.size.height)
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Voiceprint")
    }
}

/// Draws a print into a canvas. Kept apart from the view so it can run wherever the canvas draws.
enum PrintPainter {
    static func draw(_ layout: PrintGeometry.RingPlan, colours: [Color], progress: Double, in context: GraphicsContext, size: CGSize) {
        let half = Double(min(size.width, size.height)) / 2
        guard half > 4, layout.rings > 0 else { return }
        let center = CGPoint(x: size.width / 2, y: size.height / 2)
        // Quiet prints sit inside the frame; wide ones are scaled so their furthest line just fits.
        let base = half * 0.97 / max(1, layout.reach)
        let style = StrokeStyle(lineWidth: CGFloat(max(0.6, layout.lineWidth * base)), lineCap: .round, lineJoin: .round)
        let formed = min(max(progress, 0), 1) * Double(layout.rings)
        for ring in 0..<layout.rings {
            let drawn = min(1, formed - Double(ring))
            guard drawn > 0 else { break }
            let path = PrintGeometry.path(ring: ring, layout: layout, center: center, base: base, drawn: drawn)
            let colour = ring < colours.count ? colours[ring] : Color.primary
            context.stroke(path, with: .color(colour), style: style)
        }
    }
}

/// The print being pressed, for the result screen: the take's ribbons fade while the rings draw
/// outward one by one over about 1.2 seconds. `onPressed` fires once when the print is complete.
/// With Reduce Motion, or with `animated` false, the finished print simply appears.
struct FormingVoiceprint: View {
    static let seconds = 1.2

    let data: VoiceprintData
    let ink: Ink
    let finish: PrintFinish
    var animated = true
    var onPressed: () -> Void = {}

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var started: Date?
    @State private var finished = false

    var body: some View {
        Group {
            if finished || reduceMotion || !animated {
                VoiceprintView(data: data, ink: ink, finish: finish)
            } else {
                TimelineView(.animation) { timeline in
                    let t = time(at: timeline.date)
                    ZStack {
                        RibbonsView(values: data.contour.map { ($0 + 1) / 2 }, count: 14, swing: 0.3, tint: ink.color(at: 0.5, night: finish == .night))
                            .opacity(max(0, 1 - t * 3))
                            .scaleEffect(x: 1 - 0.5 * t, y: 1 - 0.5 * t)
                        VoiceprintView(data: data, ink: ink, finish: finish, progress: 1 - (1 - t) * (1 - t))
                    }
                }
            }
        }
        .task {
            guard !finished else { return }
            if animated && !reduceMotion {
                started = Date()
                try? await Task.sleep(nanoseconds: 1_250_000_000)
            }
            finished = true
            onPressed()
        }
    }

    /// 0 when the pressing starts, 1 when it is done.
    private func time(at date: Date) -> Double {
        guard let started else { return 0 }
        return min(max(date.timeIntervalSince(started) / Self.seconds, 0), 1)
    }
}
