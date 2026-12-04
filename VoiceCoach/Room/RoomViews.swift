import SwiftUI

/// The wall: twelve square tiles, three across and four down, as large as fits the frame given.
/// Nobody is marked out: the user finds out who is hostile from how they react.
@MainActor
struct RoomWall: View {
    let tiles: [RoomTilePlayer]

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
    }

    @ViewBuilder
    private func tile(_ index: Int, side: CGFloat) -> some View {
        let shape = RoundedRectangle(cornerRadius: RoomWall.corner, style: .continuous)
        if index < tiles.count {
            RoomSway(seed: index) {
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

/// A slow, slightly irregular drift for one tile, so a listening face never sits perfectly still:
/// the picture is shown a little enlarged and slides, tilts and breathes by a few points. Every
/// tile has its own rhythm. Off when Reduce Motion is on.
struct RoomSway<Content: View>: View {
    let seed: Int
    @ViewBuilder var content: () -> Content
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        if reduceMotion {
            content()
        } else {
            TimelineView(.animation(minimumInterval: 1.0 / 15.0)) { timeline in
                let t = timeline.date.timeIntervalSinceReferenceDate
                let k = Double(seed)
                // Two slow waves of different lengths per axis, so the path does not visibly repeat.
                let x = 3.2 * sin(t * (0.21 + 0.013 * k) + k * 1.7) + 1.6 * sin(t * (0.53 + 0.02 * k) + k * 0.9)
                let y = 2.4 * sin(t * (0.17 + 0.011 * k) + k * 2.3) + 1.2 * sin(t * (0.47 + 0.017 * k) + k * 1.1)
                let tilt = 0.7 * sin(t * (0.13 + 0.009 * k) + k * 0.6)
                let zoom = 1.07 + 0.012 * sin(t * (0.11 + 0.007 * k) + k * 1.3)
                content()
                    .scaleEffect(zoom)
                    .rotationEffect(.degrees(tilt))
                    .offset(x: x, y: y)
            }
        }
    }
}

/// The simulated chat under the wall: the latest one or two messages. The space is kept when
/// nobody is talking, so the text below does not jump.
struct RoomChatStrip: View {
    let messages: [RoomChatMessage]

    private var palette: Palette { Theme.nerve }

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            ForEach(messages) { message in
                (Text(message.handle + "  ").font(Theme.label(11, bold: true)).foregroundColor(palette.pink)
                    + Text(message.text).font(Theme.body(13, relativeTo: .footnote)).foregroundColor(palette.soft))
                    .lineLimit(1)
                    .truncationMode(.tail)
                    .transition(.opacity)
            }
        }
        .frame(maxWidth: .infinity, minHeight: 38, alignment: .bottomLeading)
        .animation(.easeOut(duration: 0.25), value: messages)
        // Reading this out would talk over the take, and the microphone would hear it.
        .accessibilityHidden(true)
    }
}

/// The Room among the stakes on the Stage: what it is, and off, friendly or hostile.
struct RoomStakeRow: View {
    @Binding var mode: RoomMode

    private var palette: Palette { Theme.nerve }

    private var line: String {
        let base = "Twelve fictional, AI-generated faces react to how you're speaking."
        switch mode {
        case .off: return base + " In a hostile room, some of them want you to fail."
        case .friendly: return base
        case .hostile: return base + " Some of them want you to fail."
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            VStack(alignment: .leading, spacing: 3) {
                Text("The Room")
                    .font(Theme.body(17, semibold: true))
                    .foregroundStyle(palette.text)
                Text(line)
                    .font(Theme.body(14, relativeTo: .footnote))
                    .foregroundStyle(palette.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
            PillSwitch(options: RoomMode.allCases, title: { $0.title }, selection: $mode)
                .accessibilityElement(children: .contain)
                .accessibilityLabel("The Room")
        }
        .padding(.vertical, 10)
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
