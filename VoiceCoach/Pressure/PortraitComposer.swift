import CoreGraphics
import CoreImage
import Foundation
import Vision

/// Talking Portrait's drawing, kept free of UIKit and the camera so the same code can be tried on
/// a Mac with still photos.

/// Where a feature sits on a square portrait, as fractions of its side: the centre, the width
/// and the height of the box around it, measured from the top left.
struct PortraitFeature: Codable, Equatable, Sendable {
    var x: Double
    var y: Double
    var w: Double
    var h: Double
}

/// One portrait: who it shows, whose pieces it goes with, who made it, and where the eyes and
/// mouth are. Read from Content/portraits.json; the picture is "portrait-<id>.jpg".
struct Portrait: Codable, Equatable, Identifiable, Sendable {
    let id: String
    /// Who the portrait shows, for example "Socrates".
    let name: String
    /// The Library authors whose pieces get this portrait (the speech Plato wrote down is
    /// spoken by Socrates, so "Plato" gets Socrates).
    let authors: [String]
    /// "George P. A. Healy, 1869", for the credit line.
    let credit: String
    /// A black-and-white picture: the eyes and mouth are shown without colour to match.
    let mono: Bool
    let leftEye: PortraitFeature
    let rightEye: PortraitFeature
    let mouth: PortraitFeature
}

/// Where the speaker's eyes and mouth are in a camera frame, in its pixels, measured from the
/// bottom left as Core Image and Vision measure. "Left" is on the viewer's left. The mouth is the
/// middle of its two corners, which stays put while the jaw opens and closes.
struct FacePoints: Equatable, Sendable {
    init(leftEye: CGPoint, rightEye: CGPoint, mouth: CGPoint) {
        self.leftEye = leftEye
        self.rightEye = rightEye
        self.mouth = mouth
    }

    var leftEye: CGPoint
    var rightEye: CGPoint
    var mouth: CGPoint

    /// Part of the way from these points to `next`, to calm the jitter of a face search.
    func moved(toward next: FacePoints, by share: CGFloat) -> FacePoints {
        func step(_ a: CGPoint, _ b: CGPoint) -> CGPoint {
            CGPoint(x: a.x + (b.x - a.x) * share, y: a.y + (b.y - a.y) * share)
        }
        return FacePoints(leftEye: step(leftEye, next.leftEye), rightEye: step(rightEye, next.rightEye), mouth: step(mouth, next.mouth))
    }

    var eyeSpan: CGFloat { hypot(rightEye.x - leftEye.x, rightEye.y - leftEye.y) }

    var eyeMiddle: CGPoint { CGPoint(x: (leftEye.x + rightEye.x) / 2, y: (leftEye.y + rightEye.y) / 2) }

    /// Where the mouth is from the middle of the eyes, measured along the eye line (dx) and across
    /// it (dy), in eye spans: the same for a face however it is turned or near.
    var mouthPlace: CGVector {
        let span = max(eyeSpan, 1)
        let along = CGVector(dx: (rightEye.x - leftEye.x) / span, dy: (rightEye.y - leftEye.y) / span)
        let off = CGVector(dx: mouth.x - eyeMiddle.x, dy: mouth.y - eyeMiddle.y)
        return CGVector(dx: (off.dx * along.dx + off.dy * along.dy) / span, dy: (along.dx * off.dy - along.dy * off.dx) / span)
    }

    /// The point at `place` (as `mouthPlace` measures) from these eyes.
    func mouth(at place: CGVector) -> CGPoint {
        let span = max(eyeSpan, 1)
        let along = CGVector(dx: (rightEye.x - leftEye.x) / span, dy: (rightEye.y - leftEye.y) / span)
        return CGPoint(x: eyeMiddle.x + (place.dx * along.dx - place.dy * along.dy) * span,
                       y: eyeMiddle.y + (place.dx * along.dy + place.dy * along.dx) * span)
    }

    /// Whether the points could be a face: the mouth below the eyes, about square to the eye line,
    /// and about as far from it as the eyes are apart. A misread frame often fails this.
    var isPlausible: Bool {
        let span = eyeSpan
        guard span > 4 else { return false }
        let eyes = CGPoint(x: (leftEye.x + rightEye.x) / 2, y: (leftEye.y + rightEye.y) / 2)
        let across = CGVector(dx: (rightEye.x - leftEye.x) / span, dy: (rightEye.y - leftEye.y) / span)
        let down = CGVector(dx: mouth.x - eyes.x, dy: mouth.y - eyes.y)
        let reach = hypot(down.dx, down.dy)
        guard reach > 0 else { return false }
        let sideways = (across.dx * down.dx + across.dy * down.dy) / reach
        // Measured from the bottom left, "below" is clockwise from the eye line.
        let below = across.dx * down.dy - across.dy * down.dx < 0
        return below && abs(sideways) < 0.5 && (0.55...1.9).contains(reach / span)
    }

    /// The largest distance any of the three points has moved from `other`.
    func farthest(from other: FacePoints) -> CGFloat {
        max(hypot(leftEye.x - other.leftEye.x, leftEye.y - other.leftEye.y),
            hypot(rightEye.x - other.rightEye.x, rightEye.y - other.rightEye.y),
            hypot(mouth.x - other.mouth.x, mouth.y - other.mouth.y))
    }

    /// The points of the largest face Vision found in an image of `size` pixels, or nil.
    init?(_ observations: [VNFaceObservation], imageSize size: CGSize) {
        guard let face = observations.max(by: { $0.boundingBox.width < $1.boundingBox.width }),
              let marks = face.landmarks,
              let a = marks.leftEye, a.pointCount > 0,
              let b = marks.rightEye, b.pointCount > 0,
              let lips = marks.outerLips, lips.pointCount > 1 else { return nil }
        func centre(_ region: VNFaceLandmarkRegion2D) -> CGPoint {
            let points = region.pointsInImage(imageSize: size)
            let n = CGFloat(points.count)
            return CGPoint(x: points.map(\.x).reduce(0, +) / n, y: points.map(\.y).reduce(0, +) / n)
        }
        let one = centre(a), two = centre(b)
        let lipPoints = lips.pointsInImage(imageSize: size)
        guard let leftCorner = lipPoints.min(by: { $0.x < $1.x }),
              let rightCorner = lipPoints.max(by: { $0.x < $1.x }) else { return nil }
        leftEye = one.x <= two.x ? one : two
        rightEye = one.x <= two.x ? two : one
        mouth = CGPoint(x: (leftCorner.x + rightCorner.x) / 2, y: (leftCorner.y + rightCorner.y) / 2)
    }
}

/// Calms the face search from frame to frame. Small wobbles are smoothed hard so the pieces sit
/// still; real moves are followed quickly; and a frame whose points leap away on their own, which
/// is how a misread during a blink or a quick turn looks, is ignored unless the next frames agree.
struct FaceSteadier {
    private(set) var current: FacePoints?
    private var pending: FacePoints?
    private var pendingCount = 0

    /// How far, in eye spans, a point may jump in one frame before the frame is doubted.
    static let leap: CGFloat = 0.5
    /// How many frames in a row must agree on a leap before it is believed.
    static let agree = 3

    /// The points to draw with after this frame, or nil to keep the last picture.
    mutating func take(_ found: FacePoints) -> FacePoints? {
        guard found.isPlausible else { return nil }
        guard let now = current else {
            current = found
            return found
        }
        let span = now.eyeSpan
        let jump = found.farthest(from: now) / span
        let resized = abs(found.eyeSpan / span - 1)
        if jump > Self.leap || resized > 0.3 {
            // Measured against the frames that agree, not the old face: after a face is lost and
            // found again much nearer or farther, the old size would make every move look like a leap.
            if let pending, found.farthest(from: pending) / max(pending.eyeSpan, 1) <= Self.leap {
                pendingCount += 1
            } else {
                pendingCount = 1
            }
            pending = found
            guard pendingCount >= Self.agree else { return nil }
            reset()
            current = found
            return found
        }
        pending = nil
        pendingCount = 0
        // A wobble of a few hundredths of the eye span barely moves; a move of a third is followed.
        let share = min(max(jump / 0.35, 0.07), 0.85)
        var next = now.moved(toward: found, by: share)
        // The mouth keeps its place below the eyes, which on a real face barely changes, so it
        // travels, turns and grows with the eyes, and its own wobble is smoothed harder.
        let held = now.mouthPlace, seen = found.mouthPlace
        let calm = min(share, 0.2)
        next.mouth = next.mouth(at: CGVector(dx: held.dx + (seen.dx - held.dx) * calm, dy: held.dy + (seen.dy - held.dy) * calm))
        current = next
        return next
    }

    mutating func reset() {
        current = nil
        pending = nil
        pendingCount = 0
    }
}

/// Lays the speaker's eyes and mouth from a camera frame onto a portrait, the way face filters
/// do: the frame is turned, scaled and moved so the speaker's two eyes land on the portrait's two
/// eyes, the mouth is placed the same way on the portrait's mouth, and both show through soft
/// windows that never change size. The frame is tinted to the portrait's skin so the pieces
/// belong to the face rather than sit on it.
final class PortraitComposer {
    /// The side of the square picture made, in pixels.
    let side: CGFloat
    private let base: CIImage
    private let target: FacePoints
    private let eyeWindows: CIImage
    private let mouthWindow: CIImage
    private let skinBox: CGRect
    private let eyeBox: CGRect
    private let portraitSkin: SIMD3<Double>?
    private let portraitEyes: SIMD3<Double>?
    private let mono: Bool
    private let context: CIContext
    /// The tints for the mouth (from the skin) and for the eyes (from around them), eased from
    /// frame to frame so they do not flicker.
    private var tint: SIMD3<Double>?
    private var eyeTint: SIMD3<Double>?
    /// Frames since the skin was last measured: once every few frames is enough for an eased tint.
    private var sinceMeasured = 0

    /// How the windows are sized from the portrait's own features.
    enum Window {
        static let eyeWidth = 1.5
        static let eyeHeight = 0.75
        static let mouthWidth = 1.4
        static let mouthHeight = 0.95
        /// Where the soft edge starts, as a share of the window's half-size. The eye or mouth
        /// itself sits wholly inside the solid part, so it never fades into the portrait's own
        /// and shows double; only the skin around it blends.
        static let solid = 0.7
    }

    init?(portrait: Portrait, picture: CIImage, side: CGFloat = 720, context: CIContext) {
        let extent = picture.extent
        guard extent.width > 0, extent.height > 0 else { return nil }
        let scale = side / min(extent.width, extent.height)
        self.side = side
        self.context = context
        self.mono = portrait.mono
        base = picture
            .transformed(by: CGAffineTransform(translationX: -extent.minX, y: -extent.minY).concatenating(CGAffineTransform(scaleX: scale, y: scale)))
            .cropped(to: CGRect(x: 0, y: 0, width: side, height: side))
        func point(_ f: PortraitFeature) -> CGPoint { CGPoint(x: f.x * side, y: (1 - f.y) * side) }
        target = FacePoints(leftEye: point(portrait.leftEye), rightEye: point(portrait.rightEye), mouth: point(portrait.mouth))
        guard target.eyeSpan > 1 else { return nil }
        let tilt = atan2(target.rightEye.y - target.leftEye.y, target.rightEye.x - target.leftEye.x)
        let eyeW = (portrait.leftEye.w + portrait.rightEye.w) / 2 * side
        let eyeWidth = eyeW * Window.eyeWidth, eyeHeight = eyeW * Window.eyeHeight
        eyeWindows = Self.window(at: target.leftEye, width: eyeWidth, height: eyeHeight, tilt: tilt)
            .applyingFilter("CIMaximumCompositing", parameters: [kCIInputBackgroundImageKey: Self.window(at: target.rightEye, width: eyeWidth, height: eyeHeight, tilt: tilt)])
            .cropped(to: CGRect(x: 0, y: 0, width: side, height: side))
        let mouthW = portrait.mouth.w * side
        mouthWindow = Self.window(at: target.mouth, width: mouthW * Window.mouthWidth, height: mouthW * Window.mouthHeight, tilt: tilt)
            .cropped(to: CGRect(x: 0, y: 0, width: side, height: side))
        skinBox = Self.skinBox(target)
        eyeBox = Self.eyeBox(target)
        portraitSkin = Self.average(of: base, in: skinBox, context: context)
        portraitEyes = Self.average(of: base, in: eyeBox, context: context)
    }

    /// The portrait with the frame's eyes and mouth on it. Nil when the face is too small to use.
    func compose(frame: CIImage, face: FacePoints) -> CGImage? {
        guard face.eyeSpan > 4 else { return nil }
        let turn = atan2(target.rightEye.y - target.leftEye.y, target.rightEye.x - target.leftEye.x)
            - atan2(face.rightEye.y - face.leftEye.y, face.rightEye.x - face.leftEye.x)
        let scale = target.eyeSpan / face.eyeSpan
        func carry(_ from: CGPoint, to: CGPoint) -> CGAffineTransform {
            CGAffineTransform(translationX: -from.x, y: -from.y)
                .concatenating(CGAffineTransform(rotationAngle: turn))
                .concatenating(CGAffineTransform(scaleX: scale, y: scale))
                .concatenating(CGAffineTransform(translationX: to.x, y: to.y))
        }
        func middle(_ a: CGPoint, _ b: CGPoint) -> CGPoint { CGPoint(x: (a.x + b.x) / 2, y: (a.y + b.y) / 2) }
        // Sharpened a little: the front camera's picture is soft once enlarged.
        var user = frame.clampedToExtent()
            .applyingFilter("CISharpenLuminance", parameters: [kCIInputSharpnessKey: 0.6, kCIInputRadiusKey: 1.5])
        if mono { user = user.applyingFilter("CIColorControls", parameters: [kCIInputSaturationKey: 0]) }
        let eyesOn = carry(middle(face.leftEye, face.rightEye), to: middle(target.leftEye, target.rightEye))
        let mouthOn = carry(face.mouth, to: target.mouth)

        // Tints: the speaker's skin and eye area, measured where the portrait's are, brought to
        // the portrait's. Eased, and measured every few frames.
        sinceMeasured += 1
        if tint == nil || sinceMeasured >= 4 {
            let placed = user.transformed(by: eyesOn)
            tint = Self.eased(tint, toward: Self.gain(portraitSkin, Self.average(of: placed, in: skinBox, context: context)))
            eyeTint = Self.eased(eyeTint, toward: Self.gain(portraitEyes, Self.average(of: placed, in: eyeBox, context: context)))
            sinceMeasured = 0
        }
        // The camera's picture, white where it reaches and black past its edge, so a face near the
        // edge fades out there instead of smearing the edge pixels across the portrait.
        let black = CIImage(color: .black)
        let reach = CIImage(color: .white)
            .cropped(to: frame.extent.insetBy(dx: 6, dy: 6))
            .composited(over: black)
            .applyingGaussianBlur(sigma: 4)
            .cropped(to: frame.extent)
        func within(_ window: CIImage, _ on: CGAffineTransform) -> CIImage {
            window.applyingFilter("CIMultiplyCompositing", parameters: [kCIInputBackgroundImageKey: reach.transformed(by: on).composited(over: black)])
                .cropped(to: CGRect(x: 0, y: 0, width: side, height: side))
        }
        var made = Self.tinted(user, eyeTint ?? tint).transformed(by: eyesOn)
            .applyingFilter("CIBlendWithMask", parameters: [kCIInputBackgroundImageKey: base, kCIInputMaskImageKey: within(eyeWindows, eyesOn)])
        made = Self.tinted(user, tint).transformed(by: mouthOn)
            .applyingFilter("CIBlendWithMask", parameters: [kCIInputBackgroundImageKey: made, kCIInputMaskImageKey: within(mouthWindow, mouthOn)])
        return context.createCGImage(made, from: CGRect(x: 0, y: 0, width: side, height: side))
    }

    /// A soft oval, white inside and black outside, turned to the eye line.
    private static func window(at centre: CGPoint, width: CGFloat, height: CGFloat, tilt: CGFloat) -> CIImage {
        let ring = CIFilter(name: "CIRadialGradient", parameters: [
            "inputCenter": CIVector(x: 0, y: 0),
            "inputRadius0": Window.solid,
            "inputRadius1": 1.0,
            "inputColor0": CIColor(red: 1, green: 1, blue: 1),
            "inputColor1": CIColor(red: 0, green: 0, blue: 0),
        ])?.outputImage ?? CIImage(color: .black)
        return ring.transformed(by: CGAffineTransform(scaleX: width / 2, y: height / 2)
            .concatenating(CGAffineTransform(rotationAngle: tilt))
            .concatenating(CGAffineTransform(translationX: centre.x, y: centre.y)))
    }

    /// The gain that brings `user` to `portrait`, one number per colour, kept within bounds.
    /// When it must be held back, all three colours are scaled together, so the hue still comes
    /// out right: clamping each colour on its own turned a dark-skinned speaker blue on a pale
    /// portrait, because red and green hit the ceiling and blue did not.
    private static func gain(_ portrait: SIMD3<Double>?, _ user: SIMD3<Double>?) -> SIMD3<Double>? {
        guard let portrait, let user else { return nil }
        let low = 0.35, high = 3.2
        // A very dark patch can average a hair below zero; it must not flip or flatten the gain.
        var gain = pointwiseMax(portrait, SIMD3(repeating: 0.005)) / pointwiseMax(user, SIMD3(repeating: 0.02))
        if gain.max() > high { gain *= high / gain.max() }
        if gain.min() < low { gain *= low / gain.min() }
        return gain.clamped(lowerBound: SIMD3(repeating: low), upperBound: SIMD3(repeating: high))
    }

    private static func eased(_ old: SIMD3<Double>?, toward wanted: SIMD3<Double>?) -> SIMD3<Double>? {
        guard let wanted else { return old }
        return old.map { $0 + (wanted - $0) * 0.3 } ?? wanted
    }

    private static func tinted(_ image: CIImage, _ gain: SIMD3<Double>?) -> CIImage {
        guard let gain else { return image }
        return image.applyingFilter("CIColorMatrix", parameters: [
            "inputRVector": CIVector(x: gain.x, y: 0, z: 0, w: 0),
            "inputGVector": CIVector(x: 0, y: gain.y, z: 0, w: 0),
            "inputBVector": CIVector(x: 0, y: 0, z: gain.z, w: 0),
        ])
    }

    /// The band across both eyes, brows to cheeks, that the eyes' tint is worked out from.
    private static func eyeBox(_ face: FacePoints) -> CGRect {
        let span = face.eyeSpan
        let eyes = CGPoint(x: (face.leftEye.x + face.rightEye.x) / 2, y: (face.leftEye.y + face.rightEye.y) / 2)
        let w = span * 1.8, h = span * 0.55
        return CGRect(x: eyes.x - w / 2, y: eyes.y - h / 2, width: w, height: h)
    }

    /// The patch of skin between the eyes and the mouth that the tint is worked out from.
    private static func skinBox(_ face: FacePoints) -> CGRect {
        let span = face.eyeSpan
        let eyes = CGPoint(x: (face.leftEye.x + face.rightEye.x) / 2, y: (face.leftEye.y + face.rightEye.y) / 2)
        let centre = CGPoint(x: (eyes.x + face.mouth.x) / 2, y: (eyes.y + face.mouth.y) / 2)
        let w = span * 0.9, h = span * 0.45
        return CGRect(x: centre.x - w / 2, y: centre.y - h / 2, width: w, height: h)
    }

    /// The average colour of a patch, in the context's working space.
    private static func average(of image: CIImage, in box: CGRect, context: CIContext) -> SIMD3<Double>? {
        guard box.width >= 1, box.height >= 1,
              let mean = CIFilter(name: "CIAreaAverage", parameters: [kCIInputImageKey: image, kCIInputExtentKey: CIVector(cgRect: box)])?.outputImage else { return nil }
        var pixel = [Float](repeating: 0, count: 4)
        context.render(mean, toBitmap: &pixel, rowBytes: 16, bounds: CGRect(x: 0, y: 0, width: 1, height: 1), format: .RGBAf, colorSpace: nil)
        return SIMD3(Double(pixel[0]), Double(pixel[1]), Double(pixel[2]))
    }
}
