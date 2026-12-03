import SwiftUI

/// Pure geometry for the print: concentric closed lines whose shape comes from one take.
/// A port of `print()` in `design/make5.js`, with the take's own pitch contour in place of the
/// mockup's sine waves. No randomness: the same data always gives the same lines.
///
/// What drives what (also in NOTES.md):
/// - outline: the pitch contour, wrapped once round the circle starting at the top;
/// - how far it pushes in and out: `movement` (pitch spread);
/// - number of lobes: `lobes` (pace), by smoothing away anything narrower than a lobe;
/// - breaks in the outer rings: `gaps` (pauses, at the angle where each one happened);
/// - line weight, ring count and the size of the centre hole: `weight` (loudness);
/// - uneven ring spacing: `swing` (loudness swings);
/// - ripple along the lines: `steadiness`.
enum PrintGeometry {
    /// Points round each ring.
    static let points = 360
    /// The ripple makes exactly this many waves round a ring, so every ring closes cleanly.
    static let rippleWaves = 20.0
    /// A pause is drawn at least this wide (a share of the circle), so short ones still show.
    static let minimumGap = 0.012

    /// Everything needed to draw one print at any size. Lengths are shares of the base radius.
    struct RingPlan {
        /// How far the outline sits in or out at each of `points` angles, -0.5...0.5.
        let outline: [Double]
        let rings: Int
        let hole: Double
        let amplitude: Double
        let ripple: Double
        let band: Double
        let lineWidth: Double
        let gaps: [VoiceprintData.Gap]
        /// The furthest any line reaches from the centre.
        let reach: Double
    }

    static func layout(for data: VoiceprintData) -> RingPlan {
        let weight = min(max(data.weight, 0), 1)
        let shape = outline(contour: data.contour, lobes: data.lobes)
        let amplitude = 0.15 + 0.85 * min(max(data.movement, 0), 1)
        let ripple = 0.004 + 0.03 * (1 - min(max(data.steadiness, 0), 1))
        let hole = 0.12 + 0.08 * (1 - weight)
        let gaps = data.gaps.map { gap -> VoiceprintData.Gap in
            guard gap.end - gap.start < minimumGap else { return gap }
            let middle = (gap.start + gap.end) / 2
            return VoiceprintData.Gap(start: middle - minimumGap / 2, end: middle + minimumGap / 2, depth: gap.depth)
        }
        return RingPlan(
            outline: shape,
            rings: 12 + Int((16 * weight).rounded()),
            hole: hole,
            amplitude: amplitude,
            ripple: ripple,
            band: min(max(data.swing, 0), 1),
            lineWidth: 0.0075 + 0.0085 * weight,
            gaps: gaps,
            reach: hole + 0.62 + max(0.05, shape.max() ?? 0) * amplitude + ripple
        )
    }

    /// The outline round the circle, from the pitch contour: the ends are joined, anything narrower
    /// than a lobe is smoothed into the broad shape, and the finer movement is laid back over it.
    static func outline(contour: [Double], lobes: Int) -> [Double] {
        let count = points
        guard contour.count >= 2 else { return [Double](repeating: 0, count: count) }

        // Ease the end of the take into its start, so the line closes without a step.
        var source = contour
        let blend = max(2, source.count / 12)
        for step in 0..<blend {
            let index = source.count - blend + step
            let t = Double(step + 1) / Double(blend + 1)
            let ease = t * t * (3 - 2 * t)
            source[index] = source[index] * (1 - ease) + source[0] * ease
        }

        var wrapped = [Double](repeating: 0, count: count)
        for index in 0..<count {
            let position = Double(index) / Double(count) * Double(source.count)
            let low = min(Int(position), source.count - 1)
            let high = (low + 1) % source.count
            let t = position - Double(low)
            wrapped[index] = source[low] * (1 - t) + source[high] * t
        }

        let lobeCount = max(lobes, 2)
        let wide = smooth(wrapped, window: count / lobeCount)
        let fine = smooth(wrapped, window: max(3, count / (lobeCount * 5)))
        let mean = wide.reduce(0, +) / Double(count)
        let broad = scaled(wide.map { $0 - mean })
        var residue = [Double](repeating: 0, count: count)
        for index in 0..<count { residue[index] = fine[index] - wide[index] }
        let detail = scaled(residue)

        var out = [Double](repeating: 0, count: count)
        for index in 0..<count {
            out[index] = min(0.5, max(-0.5, 0.36 * broad[index] + 0.17 * detail[index]))
        }
        return out
    }

    /// A moving average round the circle with a triangular window `window` points wide.
    static func smooth(_ values: [Double], window: Int) -> [Double] {
        let count = values.count
        guard count > 0 else { return [] }
        let half = max(1, window / 2)
        var out = [Double](repeating: 0, count: count)
        for index in 0..<count {
            var sum = 0.0
            var weights = 0.0
            for offset in -half...half {
                let weight = Double(half + 1 - abs(offset))
                sum += values[((index + offset) % count + count) % count] * weight
                weights += weight
            }
            out[index] = sum / weights
        }
        return out
    }

    /// Divides by 1.6 × the root mean square and clamps to -1...1, so one spike can't flatten the rest.
    static func scaled(_ values: [Double]) -> [Double] {
        guard !values.isEmpty else { return [] }
        let power = values.reduce(0) { $0 + $1 * $1 } / Double(values.count)
        let scale = 1.6 * power.squareRoot()
        guard scale > 1e-9 else { return [Double](repeating: 0, count: values.count) }
        return values.map { min(1, max(-1, $0 / scale)) }
    }

    /// Where ring `ring` sits between the centre hole (0) and the edge (1), after banding.
    static func level(ring: Int, layout: RingPlan) -> Double {
        let even = layout.rings > 1 ? Double(ring) / Double(layout.rings - 1) : 1
        guard layout.band > 0 else { return even }
        return min(1, max(0, even + layout.band * sin(even * Double.pi * 5) / 5))
    }

    /// Distance from the centre, as a share of the base radius, of point `index` on ring `ring`.
    static func radius(ring: Int, index: Int, layout: RingPlan) -> Double {
        let f = level(ring: ring, layout: layout)
        let phase: Double = Double(index) / Double(points) * 2 * Double.pi * rippleWaves
        let wave: Double = sin(phase + Double(ring) * 0.9)
        let ringRadius: Double = layout.hole + f * 0.62
        let push: Double = layout.outline[index] * layout.amplitude * f * (0.35 + 0.65 * f)
        return ringRadius + push + layout.ripple * wave * f
    }

    /// One ring as a path. `drawn` (0...1) is how much of it has been drawn, clockwise from the top.
    static func path(ring: Int, layout: RingPlan, center: CGPoint, base: Double, drawn: Double = 1) -> Path {
        var path = Path()
        let even = layout.rings > 1 ? Double(ring) / Double(layout.rings - 1) : 1
        let last = Int((min(max(drawn, 0), 1) * Double(points)).rounded())
        guard last > 0 else { return path }
        var penDown = false
        var broken = false
        for step in 0...last {
            let index = step % points
            let turn = Double(index) / Double(points)
            if layout.gaps.contains(where: { even > $0.depth && turn >= $0.start && turn <= $0.end }) {
                penDown = false
                broken = true
                continue
            }
            let distance = radius(ring: ring, index: index, layout: layout) * base
            let angle = turn * 2 * Double.pi - Double.pi / 2
            let point = CGPoint(x: center.x + CGFloat(distance * cos(angle)), y: center.y + CGFloat(distance * sin(angle)))
            if penDown {
                path.addLine(to: point)
            } else {
                path.move(to: point)
                penDown = true
            }
        }
        if last >= points && !broken { path.closeSubpath() }
        return path
    }
}
