import SwiftUI

/// One piece from the Library: the text to read with its author, source and year, or the prompt
/// to answer with its guidance, and the way in to recording a take of it.
@MainActor
struct PieceView: View {
    let piece: Piece

    @EnvironmentObject private var history: HistoryStore
    @State private var launch: TakeLaunch?

    private var palette: Palette { Theme.nerve }

    /// "Great Speeches · Level 1"
    private var label: String {
        let level = "Level \(piece.level)"
        guard let collection = Library.collection(of: piece) else { return level }
        return collection.title + " · " + level
    }

    /// "Taken 2 times · latest score 74". Nil before the first take of this piece.
    private var takenLine: String? {
        let takes = history.entries.filter { $0.piece == piece.id }
        guard let latest = takes.last else { return nil }
        let times = takes.count == 1 ? "once" : "\(takes.count) times"
        return "Taken \(times) · latest score \(latest.total)"
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text(label).capsLabel(color: palette.muted)
                Text(piece.title)
                    .displayFont(.title)
                    .foregroundStyle(palette.text)
                    .accessibilityAddTraits(.isHeader)
                switch piece.kind {
                case .read: reading
                case .respond: responding
                }
                if let focus = piece.focus {
                    Text("Good practice for · \(focus)").capsLabel(size: 11, tracking: 1.5, color: palette.muted)
                }
                if let takenLine {
                    Text(takenLine).capsLabel(size: 11, tracking: 1.5, bold: true, color: palette.pink)
                }
                Button {
                    // The stakes set on the Stage apply here too, except Surprise Topic: this piece was chosen.
                    var stakes = Stakes.saved()
                    stakes.surprise = false
                    launch = TakeLaunch(piece: piece, stakes: stakes)
                } label: {
                    HStack(spacing: 12) {
                        Circle().fill(palette.onAccent).frame(width: 12, height: 12)
                        Text("Record a take")
                    }
                }
                .buttonStyle(.voicePrimary)
                Text(piece.kind == .read
                     ? "A take lasts up to \(Int(Recorder.hardLimit)) seconds. With a longer text, read as far as the take goes."
                     : "A take lasts up to \(Int(Recorder.hardLimit)) seconds. Answer in your own words; there is no script to follow.")
                    .font(Theme.body(14, relativeTo: .footnote))
                    .foregroundStyle(palette.muted)
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .padding(.bottom, 24)
        }
        .stageBackground()
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.visible, for: .navigationBar)
        .fullScreenCover(item: $launch) { launch in
            CheckFlowView(piece: launch.piece, stakes: launch.stakes)
        }
    }

    /// The text on a card (line breaks kept, for poems), then who wrote it, where and when.
    private var reading: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(piece.text)
                .font(Theme.body(19))
                .lineSpacing(6)
                .foregroundStyle(palette.text)
                .frame(maxWidth: .infinity, alignment: .leading)
                .themeCard()
            if piece.byline != nil || piece.source != nil {
                VStack(alignment: .leading, spacing: 4) {
                    if let byline = piece.byline {
                        Text(byline).capsLabel(bold: true, color: palette.text)
                    }
                    if let source = piece.source {
                        Text(source)
                            .font(Theme.body(15, relativeTo: .subheadline))
                            .foregroundStyle(palette.soft)
                    }
                }
                .accessibilityElement(children: .combine)
            }
        }
    }

    /// The prompt in large lettering, then how to go about answering it.
    private var responding: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("The prompt").capsLabel(color: palette.muted)
            Text(piece.prompt)
                .font(Theme.body(24, relativeTo: .title2, semibold: true))
                .lineSpacing(4)
                .foregroundStyle(palette.text)
                .fixedSize(horizontal: false, vertical: true)
            if let guidance = piece.guidance {
                VStack(alignment: .leading, spacing: 8) {
                    Text("How to answer").capsLabel(size: 11, tracking: 1.5, color: palette.muted)
                    Text(guidance)
                        .font(Theme.body(17))
                        .lineSpacing(4)
                        .foregroundStyle(palette.text)
                }
                .themeCard()
            }
        }
    }
}

/// The recording page for a piece: the desk (ribbons, mirror or The Room's wall) stays at the
/// top and the stop control at the bottom, while the text (or the prompt and its guidance)
/// scrolls between them.
@MainActor
struct PieceRecordPage: View {
    let piece: Piece
    /// Label lettering for the desk, for example "Take Nº 0013".
    let label: String
    /// The stakes in play for the desk. All off by default.
    var desk = DeskSetup()
    var onLockChange: (Bool) -> Void = { _ in }
    /// Told how The Room stood when the take ended.
    var onRoomReport: (RoomReport?) -> Void = { _ in }
    let onRecording: (Recording) -> Void

    private var palette: Palette { Theme.nerve }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(piece.kind == .read ? "Read this aloud in your normal voice" : "Answer in your own words for 20 to 30 seconds")
                .capsLabel(size: 11, tracking: 1.5, color: palette.muted)
            RecordPanel(
                maxSeconds: Recorder.hardLimit,
                label: label,
                ribbonHeight: 84,
                countdown: desk.countdown,
                autoStart: desk.autoStart,
                locked: desk.locked,
                curveballs: desk.curveballs,
                mirror: desk.mirror,
                room: desk.room,
                pinned: true,
                middle: AnyView(text),
                readText: piece.kind == .read ? piece.text : nil,
                onLockChange: onLockChange,
                onRoomReport: onRoomReport,
                onRecording: onRecording
            )
        }
        .padding(.horizontal, 20)
        .padding(.top, 12)
        .padding(.bottom, 12)
    }

    /// What scrolls between the desk and the control.
    private var text: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(piece.title).capsLabel(bold: true, color: palette.soft)
            Text(piece.kind == .read ? piece.text : piece.prompt)
                .font(Theme.body(21, relativeTo: .title3))
                .lineSpacing(6)
                .foregroundStyle(palette.text)
                .frame(maxWidth: .infinity, alignment: .leading)
            if piece.kind == .respond, let guidance = piece.guidance {
                Text(guidance)
                    .font(Theme.body(17))
                    .lineSpacing(4)
                    .foregroundStyle(palette.soft)
            }
            Text("Your take is measured on this iPhone. The recording is kept on this iPhone only and never leaves it. You can delete recordings in Settings.")
                .font(Theme.body(13, relativeTo: .footnote))
                .foregroundStyle(palette.muted)
        }
    }
}
