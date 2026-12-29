import SwiftUI

/// The wall: twelve square tiles, three across and four down, as large as fits the frame given.
/// Nobody is marked out: the user finds out who is hostile from how they react.
@MainActor
struct RoomWall: View {
    let tiles: [RoomTilePlayer]
    /// Whether the user has started speaking; the wall sways only after that.
    var stirred = true

    // Four across and three down fills the width of the screen, so each face is as large as
    // twelve people allow.
    static let columns = 4
    static let rows = 3
    static let gap: CGFloat = 4
    static let corner: CGFloat = 10

    /// The height a wall needs to fill `width`.
    static func height(forWidth width: CGFloat) -> CGFloat {
        let side = (width - gap * CGFloat(columns - 1)) / CGFloat(columns)
        return max(0, side * CGFloat(rows) + gap * CGFloat(rows - 1))
    }

    var body: some View {
        GeometryReader { geometry in
            let acrossSide = (geometry.size.width - RoomWall.gap * CGFloat(RoomWall.columns - 1)) / CGFloat(RoomWall.columns)
            let downSide = (geometry.size.height - RoomWall.gap * CGFloat(RoomWall.rows - 1)) / CGFloat(RoomWall.rows)
            let side = max(0, min(acrossSide, downSide))
            VStack(spacing: RoomWall.gap) {
                ForEach(0..<RoomWall.rows, id: \.self) { row in
                    HStack(spacing: RoomWall.gap) {
                        ForEach(0..<RoomWall.columns, id: \.self) { column in
                            tile(row * RoomWall.columns + column, side: side)
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("The Room: twelve fictional, AI-generated faces reacting to how you are speaking.")
        .testID("room.wall")
    }

    @ViewBuilder
    private func tile(_ index: Int, side: CGFloat) -> some View {
        let shape = RoundedRectangle(cornerRadius: RoomWall.corner, style: .continuous)
        if index < tiles.count {
            RoomSway(motion: tiles[index].motion, side: side, active: stirred) {
                RoomTileView(player: tiles[index].player)
            }
            .frame(width: side, height: side)
            .clipShape(shape)
                .overlay(shape.strokeBorder(Theme.nerve.hairline, lineWidth: 1))
        } else {
            shape.fill(Theme.nerve.surface).frame(width: side, height: side)
        }
    }
}

/// Moves one tile's picture the way its seat's `RoomMotion` says (some people sit still, some
/// fidget, a few shift about), kept inside the tile so no edge shows: the further the picture is
/// tilted, the less room it has to slide, and slides ease off softly at the limit. Off when
/// Reduce Motion is on. While not `active` (the room is waiting) it only drifts gently and
/// breathes; the full sway eases in and out over a couple of seconds.
struct RoomSway<Content: View>: View {
    let motion: RoomMotion
    /// The tile's side in points.
    let side: CGFloat
    /// False while the room is waiting: only the gentle waiting drift.
    var active = true
    @ViewBuilder var content: () -> Content
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// The latest switch on or off, eased rather than jumping between the waiting drift and the
    /// full sway. Nil until the first switch on.
    @State private var fade: (start: Date, from: Double, to: Double)?

    /// Seconds the sway takes to come in or settle.
    private static var ease: Double { 2.0 }

    private func amount(at date: Date) -> Double {
        guard let fade else { return 0 }
        let linear = min(1, max(0, date.timeIntervalSince(fade.start) / Self.ease))
        let progress = linear * linear * (3 - 2 * linear)
        return fade.from + (fade.to - fade.from) * progress
    }

    var body: some View {
        if reduceMotion {
            content()
        } else {
            TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { timeline in
                let seconds = timeline.date.timeIntervalSinceReferenceDate
                let pose = motion.waitingPose(at: seconds).mixed(with: motion.pose(at: seconds), by: amount(at: timeline.date))
                let zoom = RoomMotion.baseZoom + pose.lean
                // A square turned by an angle needs (cos + sin of the angle) times its size to cover
                // its frame; what is left over on each side, less half a point, is the room to slide.
                let turn = abs(pose.tilt) * .pi / 180
                let room = max(0.001, Double(side) * (zoom - cos(turn) - sin(turn)) / 2 - 0.5)
                content()
                    .scaleEffect(zoom)
                    .rotationEffect(.degrees(pose.tilt))
                    .offset(x: room * tanh(pose.x / room), y: room * tanh(pose.y / room))
            }
            .onAppear { if active, fade == nil { fade = (Date(), 1, 1) } }
            .onChange(of: active) { _, now in
                let date = Date()
                fade = (date, amount(at: date), now ? 1 : 0)
            }
        }
    }
}

/// The simulated chat under the wall: the newest message, on one line. The line is kept when
/// nobody is talking, so the text below does not jump.
struct RoomChatStrip: View {
    let messages: [RoomChatMessage]

    private var palette: Palette { Theme.nerve }

    var body: some View {
        // Stacked in place, so a new message fades in over the old one instead of pushing it up.
        ZStack(alignment: .bottomLeading) {
            ForEach(messages.suffix(1)) { message in
                (Text(message.handle + "  ").font(Theme.label(11, bold: true)).foregroundColor(palette.pink)
                    + Text(message.text).font(Theme.body(13, relativeTo: .footnote)).foregroundColor(palette.soft))
                    .lineLimit(1)
                    .truncationMode(.tail)
                    .transition(.opacity)
            }
        }
        .frame(maxWidth: .infinity, minHeight: 18, alignment: .bottomLeading)
        .animation(.easeOut(duration: 0.25), value: messages)
        // Reading this out would talk over the take, and the microphone would hear it.
        .accessibilityHidden(true)
    }
}

/// "The Room" on a result: how the wall ended and, in a hostile room, what each villain made of it.
struct RoomCard: View {
    let report: RoomReport

    private var palette: Palette { Theme.nerve }

    private var tally: String {
        let neutral = max(0, report.ordinary - report.pleased - report.bored)
        var parts: [String] = []
        parts.append("\(report.pleased) pleased")
        parts.append("\(report.bored) bored")
        if neutral > 0 { parts.append("\(neutral) gave nothing away") }
        return parts.joined(separator: " · ")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("The Room")
                .displayFont(.title3)
                .foregroundStyle(palette.text)
                .accessibilityAddTraits(.isHeader)
            Text(report.mode == .hostile ? "A hostile room. Every face was fictional and AI-generated." : "A friendly room. Every face was fictional and AI-generated.")
                .font(Theme.body(14, relativeTo: .footnote))
                .foregroundStyle(palette.muted)
            VStack(alignment: .leading, spacing: 10) {
                Text("How the \(report.ordinary) ordinary faces ended").capsLabel(size: 11, tracking: 1.5, color: palette.muted)
                Text(tally)
                    .font(Theme.body(17, semibold: true))
                    .foregroundStyle(palette.text)
                ForEach(report.villains) { villain in
                    Rule()
                    VStack(alignment: .leading, spacing: 3) {
                        HStack(alignment: .firstTextBaseline) {
                            Text(villain.name)
                                .font(Theme.body(16, relativeTo: .callout, semibold: true))
                                .foregroundStyle(palette.text)
                            Spacer()
                            Text(RoomCard.verdict(villain))
                                .capsLabel(size: 10, tracking: 1.5, bold: true, color: villain.wonOver ? Theme.good : palette.pink)
                        }
                        Text(villain.reason)
                            .font(Theme.body(14, relativeTo: .footnote))
                            .foregroundStyle(palette.soft)
                    }
                    .accessibilityElement(children: .combine)
                }
            }
            .themeCard()
            if !report.heardWords {
                Text("No words could be heard live in this take, so the room went by your loudness and your pauses only.")
                    .font(Theme.body(13, relativeTo: .footnote))
                    .foregroundStyle(palette.muted)
            }
        }
    }

    private static func verdict(_ villain: RoomVillainResult) -> String {
        if villain.wonOver { return "Won over" }
        return villain.reacted ? "Not won over" : "Stayed quiet"
    }
}
