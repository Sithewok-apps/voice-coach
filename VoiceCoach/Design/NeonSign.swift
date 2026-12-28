import CoreText
import SwiftUI

/// The app's name as a pink neon sign: each letter drawn as a hollow glass tube with a white-hot
/// core and a pink glow. When the home screen first appears in a launch, the sign strikes on,
/// sputtering in a different random pattern every launch, then warms up to full glow; with
/// Reduce Motion it is simply lit.
@MainActor
struct NeonSign: View {
    let text: String
    /// The sign's width; tubes and glow scale with it. 344 is the home screen's size.
    var width: CGFloat = 344
    /// Lit from the start with no flicker, for pictures such as the Hall of Shame cards.
    var steady = false
    /// Extra space at the first word break, as a share of the letter size: room for something
    /// placed between the words (see `TextOutline.gapCentre`).
    var gap: CGFloat = 0
    /// Strength of the haze the sign throws on the wall behind it: 1 on the home screen; the
    /// Hall of Shame cards use less so their dark background stays clean.
    var haze: Double = 1
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// 0 is an unlit tube, 1 fully lit.
    @State private var lit: Double = NeonSign.played ? 1 : 0
    /// How warmed up the glow is. It trails `lit`, so a freshly lit tube looks thin at first.
    @State private var warm: Double = NeonSign.played ? 1 : 0

    /// The flicker plays once per launch, not on every return to the tab.
    private static var played = false

    static let tracking: CGFloat = 0.17
    private static let core = Color(red: 1, green: 0.95, blue: 0.98)
    private static let tube = Color(red: 1, green: 0.44, blue: 0.82)
    private static let glow = Color(red: 0.75, green: 0.30, blue: 1)

    init(text: String, width: CGFloat = 344, steady: Bool = false, gap: CGFloat = 0, haze: Double = 1) {
        self.text = text
        self.width = width
        self.steady = steady
        self.gap = gap
        self.haze = haze
        if steady {
            _lit = State(initialValue: 1)
            _warm = State(initialValue: 1)
        }
    }

    var body: some View {
        let k = width / 344
        let shape = TextOutline(text: text.uppercased(), fontName: Theme.FontName.body, tracking: Self.tracking, gap: gap)
        // A dim sputter lights the core more than the glow around it.
        let glowLevel = lit * lit * (0.55 + 0.45 * warm)
        ZStack {
            // The haze the sign throws on the wall behind it.
            Ellipse()
                .fill(RadialGradient(colors: [Self.tube.opacity(0.22), .clear], center: .center, startRadius: 0, endRadius: 170 * k))
                .frame(height: 90 * k)
                .padding(.horizontal, -20 * k)
                .blur(radius: 6 * k)
                .opacity(lit * warm * haze)
            shape.stroke(Self.glow, lineWidth: 6 * k).blur(radius: 14 * k).opacity(0.9 * glowLevel)
            shape.stroke(Self.tube, lineWidth: 4.6 * k).blur(radius: 6 * k).opacity(glowLevel)
            shape.stroke(Self.tube, lineWidth: 3.2 * k).blur(radius: 1.2 * k).opacity(lit * (0.75 + 0.25 * warm))
            // The glass itself stays faintly visible when the sign is off.
            shape.stroke(Self.core, lineWidth: 1.5 * k).opacity(0.18 + 0.82 * lit)
        }
        .frame(maxWidth: width)
        .frame(height: 32 * k)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(text)
        .accessibilityAddTraits(.isHeader)
        .task { if !steady { await switchOn() } }
    }

    /// A tube striking: a short pause, a few sputters of uneven brightness and length (sometimes a
    /// quick buzz), then on, the glow swelling in. Now and then it drops out once just after catching.
    private func switchOn() async {
        guard !Self.played else { return }
        Self.played = true
        if reduceMotion {
            lit = 1
            warm = 1
            return
        }
        defer {
            // If the screen goes away mid-flicker, leave the sign lit.
            if Task.isCancelled { lit = 1; warm = 1 }
        }
        func hold(_ seconds: Double) async -> Bool {
            try? await Task.sleep(for: .seconds(seconds))
            return !Task.isCancelled
        }

        guard await hold(Double.random(in: 0.28...0.42)) else { return }
        for _ in 0..<Int.random(in: 2...4) {
            if Double.random(in: 0...1) < 0.3 {
                // A buzz: very fast, shallow flutter.
                for _ in 0..<Int.random(in: 3...5) {
                    lit = Double.random(in: 0.45...0.8)
                    guard await hold(Double.random(in: 0.025...0.045)) else { return }
                    lit = Double.random(in: 0.1...0.3)
                    guard await hold(Double.random(in: 0.02...0.04)) else { return }
                }
            } else {
                lit = Double.random(in: 0.3...0.95)
                guard await hold(Double.random(in: 0.03...0.11)) else { return }
            }
            lit = Double.random(in: 0...0.12)
            guard await hold(Double.random(in: 0.04...0.2)) else { return }
        }
        // Caught: on, with the glow swelling in over a moment.
        lit = 1
        withAnimation(.easeOut(duration: Double.random(in: 0.5...0.8))) { warm = 1 }
        if Double.random(in: 0...1) < 0.4 {
            // One last hiccup after it seemed settled.
            guard await hold(Double.random(in: 0.35...0.7)) else { return }
            lit = Double.random(in: 0.2...0.45)
            guard await hold(Double.random(in: 0.04...0.07)) else { return }
            lit = 1
        }
    }
}

/// The outlines of a line of text, scaled to fit the frame and centred in it.
struct TextOutline: Shape {
    /// Outlines already built, so layout and the flicker only rescale them.
    private static let cache = NSCache<NSString, CGPath>()

    let text: String
    let fontName: String
    /// Extra space between letters, as a share of the font size.
    var tracking: CGFloat = 0
    /// Extra space at the first space, as a share of the font size.
    var gap: CGFloat = 0

    func path(in rect: CGRect) -> Path {
        let key = "\(fontName)|\(tracking)|\(gap)|\(text)" as NSString
        let outline: CGPath
        if let cached = Self.cache.object(forKey: key) {
            outline = cached
        } else {
            outline = Self.build(text: text, fontName: fontName, tracking: tracking, gap: gap).path
            Self.cache.setObject(outline, forKey: key)
        }
        let box = outline.boundingBoxOfPath
        guard box.width > 0, box.height > 0, rect.width > 0, rect.height > 0 else { return Path() }
        let scale = min(rect.width / box.width, rect.height / box.height)
        // Core Text draws upward; flip it and centre it.
        var transform = CGAffineTransform(translationX: rect.midX, y: rect.midY)
            .scaledBy(x: scale, y: -scale)
            .translatedBy(x: -box.midX, y: -box.midY)
        return Path(outline.copy(using: &transform) ?? outline)
    }

    /// The middle of the gap between the first two words, as a share of the drawn width (the
    /// outline is scaled to fill its frame's width, so this is also a share of that width).
    static func gapCentre(text: String, fontName: String, tracking: CGFloat, gap: CGFloat) -> CGFloat? {
        let built = build(text: text, fontName: fontName, tracking: tracking, gap: gap)
        let box = built.path.boundingBoxOfPath
        guard let left = built.leftInk, let right = built.rightInk, box.width > 0 else { return nil }
        return ((left + right) / 2 - box.minX) / box.width
    }

    /// The outline, and where the ink before and after the first space ends and starts.
    private static func build(text: String, fontName: String, tracking: CGFloat, gap: CGFloat = 0) -> (path: CGPath, leftInk: CGFloat?, rightInk: CGFloat?) {
        let size: CGFloat = 100
        let font = CTFontCreateWithName(fontName as CFString, size, nil)
        let attributes: [NSAttributedString.Key: Any] = [
            NSAttributedString.Key(kCTFontAttributeName as String): font,
            NSAttributedString.Key(kCTKernAttributeName as String): tracking * size
        ]
        let string = NSMutableAttributedString(string: text, attributes: attributes)
        let space = (text as NSString).range(of: " ")
        if gap > 0, space.location != NSNotFound {
            string.addAttribute(NSAttributedString.Key(kCTKernAttributeName as String), value: (tracking + gap) * size, range: space)
        }
        let line = CTLineCreateWithAttributedString(string)
        let outline = CGMutablePath()
        var leftInk: CGFloat?
        var rightInk: CGFloat?
        for run in (CTLineGetGlyphRuns(line) as? [CTRun]) ?? [] {
            let runAttributes = CTRunGetAttributes(run) as NSDictionary
            let runFont = runAttributes[kCTFontAttributeName as String].map { $0 as! CTFont } ?? font
            let count = CTRunGetGlyphCount(run)
            var glyphs = [CGGlyph](repeating: 0, count: count)
            var positions = [CGPoint](repeating: .zero, count: count)
            CTRunGetGlyphs(run, CFRange(location: 0, length: 0), &glyphs)
            CTRunGetPositions(run, CFRange(location: 0, length: 0), &positions)
            var indices = [CFIndex](repeating: 0, count: count)
            CTRunGetStringIndices(run, CFRange(location: 0, length: 0), &indices)
            for index in 0..<count {
                guard let glyph = CTFontCreatePathForGlyph(runFont, glyphs[index], nil) else { continue }
                outline.addPath(glyph, transform: CGAffineTransform(translationX: positions[index].x, y: positions[index].y))
                guard space.location != NSNotFound, !glyph.isEmpty else { continue }
                let ink = glyph.boundingBoxOfPath.offsetBy(dx: positions[index].x, dy: positions[index].y)
                if indices[index] < space.location {
                    leftInk = max(leftInk ?? ink.maxX, ink.maxX)
                } else if indices[index] > space.location {
                    rightInk = min(rightInk ?? ink.minX, ink.minX)
                }
            }
        }
        return (outline, leftInk, rightInk)
    }
}

/// A stage spotlight: a soft beam widening downward from the top of the frame.
struct SpotlightBeam: View {
    var body: some View {
        BeamShape()
            .fill(LinearGradient(
                stops: [
                    .init(color: Color(red: 1, green: 0.86, blue: 1).opacity(0.30), location: 0),
                    .init(color: Color(red: 0.78, green: 0.55, blue: 1).opacity(0.12), location: 0.7),
                    .init(color: .clear, location: 1)
                ],
                startPoint: .top, endPoint: .bottom))
            .blur(radius: 6)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }

    private struct BeamShape: Shape {
        func path(in rect: CGRect) -> Path {
            var path = Path()
            path.move(to: CGPoint(x: rect.minX + rect.width * 0.38, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.minX + rect.width * 0.62, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
            path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
            path.closeSubpath()
            return path
        }
    }
}
