import SwiftUI

/// The Lessons section of the Practice tab: every lesson with its skill, reading time and a mark
/// once read. The first few are free; the rest show a lock and open the purchase page.
/// It must sit inside a `NavigationStack`: an open lesson is pushed onto it.
@MainActor
struct LessonsSection: View {
    /// The weakest sub-score of the latest take, when practice may point at a lesson about it.
    var focus: Metric? = nil
    let onLocked: () -> Void

    @EnvironmentObject private var entitlements: Entitlements
    @EnvironmentObject private var marks: LessonMarks

    private var suggestion: Lesson? {
        guard let focus else { return nil }
        return Lessons.suggested(for: focus, read: marks.read)
    }

    private var countLine: String {
        let total = Lessons.all.count
        let read = Lessons.all.filter { marks.isRead($0) }.count
        return (total == 1 ? "1 short read" : "\(total) short reads") + " · \(read) read"
    }

    var body: some View {
        PracticeCard {
            Text("Lessons").capsLabel()
            Text("Read, then try it").displayFont(.title3)
            if Lessons.all.isEmpty {
                Text("This version of the app came without its lessons. The drills above work as usual.")
                    .foregroundStyle(Theme.soft)
            } else {
                Text(countLine).foregroundStyle(Theme.soft)
                if let lesson = suggestion, let focus {
                    Text("After your last take · \(focus.title)")
                        .capsLabel(size: 11, tracking: 1.5, bold: true, color: Theme.warning)
                    row(lesson)
                    Rule(color: Theme.line, thickness: 1)
                }
                ForEach(Lessons.all) { lesson in
                    row(lesson)
                }
            }
        }
    }

    @ViewBuilder
    private func row(_ lesson: Lesson) -> some View {
        let locked = !entitlements.isPro && !Lessons.isFree(lesson)
        if locked {
            Button(action: onLocked) {
                LessonRow(lesson: lesson, read: marks.isRead(lesson), locked: true)
            }
            .buttonStyle(.plain)
            .accessibilityHint("Locked. Opens the unlock page")
        } else {
            NavigationLink {
                LessonView(lesson: lesson)
            } label: {
                LessonRow(lesson: lesson, read: marks.isRead(lesson), locked: false)
            }
            .buttonStyle(.plain)
        }
    }
}

/// One lesson in the list: a box that is ticked once read, the title, the skill and the minutes.
struct LessonRow: View {
    let lesson: Lesson
    let read: Bool
    let locked: Bool

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: read ? "checkmark.square.fill" : "square")
                .foregroundStyle(read ? Theme.good : Theme.muted)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 3) {
                Text(lesson.title)
                    .font(Theme.body(17, semibold: true))
                    .foregroundStyle(locked ? Theme.soft : Theme.ink)
                    .multilineTextAlignment(.leading)
                Text(lesson.detailLine).capsLabel(size: 11, tracking: 1.5)
            }
            Spacer(minLength: 8)
            Image(systemName: locked ? "lock.fill" : "arrow.right")
                .font(.footnote)
                .foregroundStyle(Theme.muted)
                .accessibilityLabel(locked ? "Locked" : "")
        }
        .frame(minHeight: 44)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityValue(read ? "Read" : "")
    }
}

/// A lesson to read: title, summary, the paragraphs, a "Try it" panel and, when the lesson names
/// one, the way to its piece in the Library. Reaching the end marks the lesson as read.
@MainActor
struct LessonView: View {
    let lesson: Lesson

    @EnvironmentObject private var entitlements: Entitlements
    @EnvironmentObject private var marks: LessonMarks
    @State private var showPaywall = false

    var body: some View {
        ScrollView {
            // Lazy, so the marker at the end only appears once the reader has scrolled to it.
            LazyVStack(alignment: .leading, spacing: 18) {
                Text("Lesson · " + lesson.detailLine).capsLabel()
                Text(lesson.title)
                    .displayFont(.title)
                    .foregroundStyle(Theme.ink)
                    .accessibilityAddTraits(.isHeader)
                if !lesson.summary.isEmpty {
                    Text(lesson.summary)
                        .font(Theme.body(19, relativeTo: .title3, semibold: true))
                        .lineSpacing(4)
                        .foregroundStyle(Theme.soft)
                }
                Rule(color: Theme.ink, thickness: 2)
                ForEach(Array(lesson.body.enumerated()), id: \.offset) { _, paragraph in
                    Text(paragraph)
                        .font(Theme.body(18))
                        .lineSpacing(6)
                        .foregroundStyle(Theme.ink)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                if !lesson.tryIt.isEmpty { tryPanel }
                if let piece = Library.piece(lesson.piece) { pieceLink(piece) }
                Text(marks.isRead(lesson) ? "Read" : "Read to the end to mark this lesson as read")
                    .capsLabel(size: 11, tracking: 1.5)
                    .onAppear { marks.markRead(lesson) }
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .padding(.bottom, 28)
        }
        .stageBackground()
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.visible, for: .navigationBar)
        .sheet(isPresented: $showPaywall) { PaywallView(config: AppConfig.paywall) }
    }

    private var tryPanel: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Try it").capsLabel(bold: true, color: Theme.warning)
            Text(lesson.tryIt)
                .font(Theme.body(18, semibold: true))
                .lineSpacing(4)
                .foregroundStyle(Theme.ink)
                .fixedSize(horizontal: false, vertical: true)
        }
        .themeCard(selected: true)
    }

    /// Opens the lesson's piece, which follows the Library's own rule on what is free.
    @ViewBuilder
    private func pieceLink(_ piece: Piece) -> some View {
        let locked = !entitlements.isPro && !Library.isFree(piece)
        if locked {
            Button {
                showPaywall = true
            } label: {
                pieceLabel(piece, symbol: "lock.fill")
            }
            .buttonStyle(.voiceQuiet)
            .accessibilityHint("Locked. Opens the unlock page")
        } else {
            NavigationLink {
                PieceView(piece: piece)
            } label: {
                pieceLabel(piece, symbol: "arrow.right")
            }
            .buttonStyle(.voiceQuiet)
        }
    }

    private func pieceLabel(_ piece: Piece, symbol: String) -> some View {
        HStack(spacing: 8) {
            Text("Open “\(piece.title)” in the Library")
            Image(systemName: symbol)
        }
    }
}
