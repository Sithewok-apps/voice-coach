import SwiftUI

/// The geometry of a voiceprint. Pure functions of the data: the same take always gives the same paths.
///
/// Mapping (also in NOTES.md):
/// - the pitch contour drives the outline of the blobs;
/// - Expression drives how far the outline reaches (set in `VoiceprintView`);
/// - pace drives the number of lobes;
/// - the loudness envelope drives the tick lengths and half of the inner layer.
enum VoiceprintShape {
    /// Outline points per blob and ticks in the ring.
    static let pointCount = 180
    static let tickCount = 120

    /// One of the three blobs. Sizes are fractions of the print's radius.
    struct Layer {
        let index: Int
        /// Radius where the outline sits when the contour is at its lowest.
        let base: Double
        /// Extra radius at the contour's highest, before Expression scales it.
        let reach: Double
        /// Where on the circle this layer starts reading the take, and which way it goes round.
        let startAngle: Double
        let clockwise: Bool
        let opacity: Double
        let colors: [Color]
    }

    private static let top = -Double.pi / 2
    private static let third = 2 * Double.pi / 3

    /// Back to front: cool (cyan to blue), warm (coral to pink), sun (yellow to orange).
    /// Each reads the same take from a different third of the circle; the warm one goes the other way round.
    static let layers: [Layer] = [
        Layer(index: 0, base: 0.36, reach: 0.47, startAngle: top, clockwise: true, opacity: 0.85, colors: Theme.cool),
        Layer(index: 1, base: 0.33, reach: 0.42, startAngle: top + third, clockwise: false, opacity: 0.80, colors: Theme.warm),
        Layer(index: 2, base: 0.28, reach: 0.30, startAngle: top + 2 * third, clockwise: true, opacity: 0.75, colors: Theme.sun)
    ]

    /// The value of a series at a position from 0 to 1 along it. 0 for an empty series.
    static func sample(_ values: [Double], at fraction: Double) -> Double {
        guard !values.isEmpty else { return 0 }
        let index = Int(fraction * Double(values.count))
        return values[min(max(index, 0), values.count - 1)]
    }

    /// How far out (0...1) each outline point of one layer sits. Points after `progress` have not
    /// formed yet and stay at 0.
    ///
    /// Layers 0 and 1: the take is cut into `lobes` equal slices. Each slice is one lobe; its height is
    /// the mean pitch of that slice (compared with the other slices) and its edge follows the contour.
    /// Layer 1's slices are shifted by half a lobe. Layer 2 has no lobes: half contour, half loudness,
    /// stretched over its own range so quiet-and-low sits on the base and loud-and-high reaches furthest.
    static func profile(_ data: VoiceprintData, layer: Int, progress: Double) -> [Double] {
        let count = pointCount
        let lobes = max(3, data.lobes)
        let offset = layer == 1 ? 0.5 : 0.0
        var out = [Double](repeating: 0, count: count)
        var unit = [Double](repeating: 0, count: count)
        var sums = [Double](repeating: 0, count: lobes)
        var sizes = [Int](repeating: 0, count: lobes)

        for index in 0..<count {
            let fraction = Double(index) / Double(count)
            guard fraction < progress else { break }
            let value = (sample(data.contour, at: fraction) + 1) / 2
            unit[index] = min(max(value, 0), 1)
            let slice = Int(fraction * Double(lobes) + offset) % lobes
            sums[slice] += unit[index]
            sizes[slice] += 1
        }

        var means = [Double](repeating: 0, count: lobes)
        var lowest = 1.0
        var highest = 0.0
        for slice in 0..<lobes where sizes[slice] > 0 {
            means[slice] = sums[slice] / Double(sizes[slice])
            lowest = min(lowest, means[slice])
            highest = max(highest, means[slice])
        }

        var formed = 0
        for index in 0..<count {
            let fraction = Double(index) / Double(count)
            guard fraction < progress else { break }
            formed = index + 1
            if layer == 2 {
                out[index] = 0.5 * unit[index] + 0.5 * sample(data.loudness, at: fraction)
            } else {
                let phase = fraction * Double(lobes) + offset
                let lobe = (0.5 - 0.5 * cos(2 * Double.pi * phase)).squareRoot()
                let mean = means[Int(phase) % lobes]
                let height = highest > lowest ? 0.45 + 0.55 * (mean - lowest) / (highest - lowest) : 0.75
                out[index] = lobe * (0.55 * height + 0.45 * unit[index])
            }
        }
        if layer == 2, formed > 0 {
            let low = out[0..<formed].min() ?? 0
            let high = out[0..<formed].max() ?? 0
            for index in 0..<formed {
                out[index] = high > low ? (out[index] - low) / (high - low) : 0.5
            }
        }
        return out
    }

    /// A closed, smoothed outline in polar coordinates: radius = base + amplitude × profile value.
    static func blob(center: CGPoint, base: Double, amplitude: Double, profile: [Double], startAngle: Double, clockwise: Bool) -> Path {
        let count = profile.count
        guard count >= 3 else { return Path() }
        var points: [CGPoint] = []
        points.reserveCapacity(count)
        for index in 0..<count {
            let turn = Double(index) / Double(count) * 2 * Double.pi
            let angle = startAngle + (clockwise ? turn : -turn)
            let radius = base + amplitude * profile[index]
            points.append(point(center, angle: angle, radius: radius))
        }
        var path = Path()
        path.move(to: middle(points[count - 1], points[0]))
        for index in 0..<count {
            path.addQuadCurve(to: middle(points[index], points[(index + 1) % count]), control: points[index])
        }
        path.closeSubpath()
        return path
    }

    /// The ring of radial ticks. Formed ticks are as long as the loudness at that moment of the take;
    /// ticks after `progress` are short stubs that show where the ring will be.
    static func ticks(center: CGPoint, inner: Double, shortest: Double, longest: Double, loudness: [Double], progress: Double) -> (formed: Path, waiting: Path) {
        var formed = Path()
        var waiting = Path()
        for index in 0..<tickCount {
            let fraction = Double(index) / Double(tickCount)
            let angle = top + fraction * 2 * Double.pi
            if fraction < progress {
                let length = shortest + (longest - shortest) * min(max(sample(loudness, at: fraction), 0), 1)
                formed.move(to: point(center, angle: angle, radius: inner))
                formed.addLine(to: point(center, angle: angle, radius: inner + length))
            } else {
                waiting.move(to: point(center, angle: angle, radius: inner))
                waiting.addLine(to: point(center, angle: angle, radius: inner + shortest))
            }
        }
        return (formed, waiting)
    }

    private static func point(_ center: CGPoint, angle: Double, radius: Double) -> CGPoint {
        CGPoint(x: Double(center.x) + cos(angle) * radius, y: Double(center.y) + sin(angle) * radius)
    }

    private static func middle(_ a: CGPoint, _ b: CGPoint) -> CGPoint {
        CGPoint(x: (a.x + b.x) / 2, y: (a.y + b.y) / 2)
    }
}
