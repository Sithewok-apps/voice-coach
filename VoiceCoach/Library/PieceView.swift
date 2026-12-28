import SwiftUI

/// The recording page for a piece: the desk (ribbons, mirror or The Room's wall) stays at the
/// top and the stop control at the bottom, while the text (or the prompt and its guidance)
/// scrolls between them.
@MainActor
struct PieceRecordPage: View {
    let piece: Piece
    /// How much of the text shows (learning a speech by heart). The take is measured against all of it.
    var fade: ScriptFade = .full
    /// Label lettering for the desk, for example "Take Nº 0013".
    let label: String
    /// The stakes in play for the desk. All off by default.
    var desk = DeskSetup()
    /// Shown at the top: Close with the audience and options, before a take.
    var accessory: AnyView? = nil
    var onLockChange: (Bool) -> Void = { _ in }
    /// Told how The Room stood when the take ended.
    var onRoomReport: (RoomReport?) -> Void = { _ in }
    var onLiveChange: (Bool) -> Void = { _ in }
    let onRecording: (Recording) -> Void

    /// True while a take runs: the "Open Settings" link hides so nothing covers a live take.
    @State private var live = false

    private var palette: Palette { Theme.nerve }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let accessory { accessory }
            RecordPanel(
                maxSeconds: piece.takeSeconds,
                label: label,
                ribbonHeight: 84,
                countdown: desk.countdown,
                autoStart: desk.autoStart,
                locked: desk.locked,
                curveballs: desk.curveballs,
                mirror: desk.mirror,
                room: desk.room,
                portrait: desk.portrait,
                pinned: true,
                middle: AnyView(text),
                readText: piece.kind == .read ? piece.text : nil,
                pace: piece.target.map { ($0, piece.text.split(whereSeparator: \.isWhitespace).count) },
                onLockChange: onLockChange,
                onRoomReport: onRoomReport,
                onLiveChange: { live = $0; onLiveChange($0) },
                onRecording: onRecording
            )
        }
        .padding(.horizontal, 20)
        .padding(.top, 12)
        .padding(.bottom, 12)
    }

    /// Who wrote it, when and where, and whose portrait is on screen: "Abraham Lincoln · 1863 ·
    /// Gettysburg". Nil when the piece has none of these.
    private var credit: String? {
        var parts: [String] = []
        if let byline = piece.byline { parts.append(byline) }
        if let source = piece.source, !source.isEmpty { parts.append(source) }
        if let portrait = desk.portrait { parts.append("Portrait: \(portrait.credit)") }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }

    /// What scrolls between the desk and the control.
    private var text: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                Text(piece.title).capsLabel(bold: true, color: palette.soft)
                if let credit {
                    Text(credit)
                        .font(Theme.body(13, relativeTo: .footnote))
                        .foregroundStyle(palette.muted)
                }
            }
            if let target = piece.target {
                Text("Target \(TargetTime.clock(target)) · up to \(TargetTime.clock(piece.takeSeconds))")
                    .capsLabel(size: 11, tracking: 1.5, color: palette.muted)
            }
            if piece.kind == .read && fade != .full {
                Text(fade.title).capsLabel(size: 11, tracking: 1.5, bold: true, color: palette.pink)
            }
            if piece.kind == .read && fade == .none {
                Text("No script on screen this time. Say it from memory; the take is still measured against your whole text.")
                    .font(Theme.body(17))
                    .lineSpacing(4)
                    .foregroundStyle(palette.soft)
            } else {
                Text(piece.kind == .read ? fade.apply(piece.text) : piece.prompt)
                    .font(Theme.body(21, relativeTo: .title3))
                    .lineSpacing(6)
                    .foregroundStyle(palette.text)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            if piece.kind == .respond, let guidance = piece.guidance {
                VStack(alignment: .leading, spacing: 6) {
                    Text("How to answer").capsLabel(size: 11, tracking: 1.5, color: palette.muted)
                    Text(guidance)
                        .font(Theme.body(17))
                        .lineSpacing(4)
                        .foregroundStyle(palette.soft)
                }
            }
            VStack(alignment: .leading, spacing: 4) {
                Text("Your take is measured on this iPhone. The recording is kept on this iPhone only and never leaves it. You can delete recordings in Settings.")
                    .font(Theme.body(13, relativeTo: .footnote))
                    .foregroundStyle(palette.muted)
                if !live { OpenSettingsLink() }
            }
        }
    }
}
