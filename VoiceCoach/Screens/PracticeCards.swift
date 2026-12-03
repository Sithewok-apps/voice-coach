import SwiftUI

/// The square card the Practice tab is built from.
struct PracticeCard<Content: View>: View {
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 12, content: content)
            .font(Theme.body(17))
            .foregroundStyle(Theme.ink)
            .themeCard()
    }
}

/// One session: its label, title, the line that says why it was chosen, and its drills.
struct SessionCard: View {
    let label: String
    let day: PlanDay
    /// Why this session, in one line. Nil for a plain Foundations day.
    var reason: String? = nil
    /// Shown under the drills, for example once the day is done.
    var footnote: String? = nil
    let isDone: (Drill) -> Bool
    let onOpen: (Drill) -> Void

    var body: some View {
        PracticeCard {
            Text(label).capsLabel()
            Text(day.title).displayFont(.title3)
            if let reason {
                Text(reason)
                    .font(Theme.body(16, relativeTo: .callout, semibold: true))
                    .fixedSize(horizontal: false, vertical: true)
            }
            Text("\(day.drills.count) drills, about 5 minutes").foregroundStyle(Theme.soft)
            ForEach(day.drills) { drill in row(drill) }
            if let footnote {
                Text(footnote).font(Theme.body(13, relativeTo: .footnote))
            }
        }
    }

    private func row(_ drill: Drill) -> some View {
        let length = "\(drill.seconds) seconds"
        let detail = drill.metric.map { length + " · " + $0.title } ?? length
        let done = isDone(drill)
        return Button {
            onOpen(drill)
        } label: {
            HStack(spacing: 12) {
                Image(systemName: done ? "checkmark.square.fill" : "square")
                    .foregroundStyle(done ? Theme.good : Theme.muted)
                VStack(alignment: .leading, spacing: 3) {
                    Text(drill.title).font(Theme.body(17, semibold: true))
                    Text(detail).capsLabel(size: 11, tracking: 1.5)
                }
                Spacer()
                Image(systemName: "arrow.right").font(.footnote).foregroundStyle(Theme.muted)
            }
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityValue(done ? "Done" : "")
    }
}

/// A card for something the purchase unlocks: what it is, and the way to the unlock page.
struct LockedCard: View {
    let label: String
    let title: String
    let text: String
    let onUnlock: () -> Void

    var body: some View {
        PracticeCard {
            Text(label).capsLabel()
            Text(title).displayFont(.title3)
            Text(text).fixedSize(horizontal: false, vertical: true)
            Button("Unlock everything", action: onUnlock)
                .buttonStyle(.voiceQuiet)
        }
    }
}
