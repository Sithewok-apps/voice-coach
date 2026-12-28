import SwiftUI

/// A 60-second calm-down before a take: 30 seconds of slow breathing, then two short voice
/// warm-ups. Nothing is recorded or scored. It can be skipped or closed at any time.
struct WarmUpView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var elapsed = 0
    @State private var running = false
    private var palette: Palette { Theme.nerve }

    struct Step {
        let title: String
        let detail: String
        let seconds: Int
    }

    static let steps = [
        Step(title: "Breathe slowly", detail: "In through your nose for 4, out through your mouth for 6. Let your shoulders drop.", seconds: 30),
        Step(title: "Hum", detail: "Lips closed, hum a gentle \u{201C}mmm\u{201D}, sliding from low to high and back. Feel it buzz in your lips.", seconds: 15),
        Step(title: "Loosen up", detail: "Say \u{201C}red leather, yellow leather\u{201D} slowly, then a little faster. Big mouth, easy jaw.", seconds: 15),
    ]
    static let total = steps.reduce(0) { $0 + $1.seconds }

    /// The step at this second, and the seconds left in it.
    private var current: (index: Int, left: Int) {
        var start = 0
        for (i, step) in Self.steps.enumerated() {
            if elapsed < start + step.seconds { return (i, start + step.seconds - elapsed) }
            start += step.seconds
        }
        return (Self.steps.count - 1, 0)
    }
    private var finished: Bool { elapsed >= Self.total }
    private var inhaling: Bool { running && current.index == 0 && elapsed % 10 < 4 }

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack {
                Button(finished ? "Done" : "Skip") { dismiss() }
                    .buttonStyle(.bordered)
                    .controlSize(.large)
                Spacer()
                Text(finished ? "Warmed up" : "\(Self.total - elapsed) s")
                    .capsLabel(size: 12, tracking: 1.5, color: palette.muted)
                    .accessibilityHidden(true)
            }
            Text("Warm up").displayFont(.title).foregroundStyle(palette.text).accessibilityAddTraits(.isHeader)
            Text("A minute to calm your body and wake up your voice. Nothing is recorded.")
                .font(Theme.body(15))
                .foregroundStyle(palette.soft)
            ProgressView(value: Double(min(elapsed, Self.total)), total: Double(Self.total))
                .tint(Theme.accent)
                .accessibilityHidden(true)
            Spacer(minLength: 0)
            stepView
            Spacer(minLength: 0)
            if finished {
                Button("Back to your take") { dismiss() }
                    .buttonStyle(.voicePrimary)
                    .frame(maxWidth: .infinity)
            } else if !running {
                Button(elapsed == 0 ? "Start the minute" : "Keep going") { running = true }
                    .buttonStyle(.voicePrimary)
                    .frame(maxWidth: .infinity)
            } else {
                Button("Pause") { running = false }
                    .buttonStyle(.bordered)
                    .controlSize(.large)
                    .frame(maxWidth: .infinity)
            }
        }
        .padding(20)
        .stageBackground()
        // Ticks once a second while running; the loop ends when paused, finished or closed.
        .task(id: running) {
            while running && !finished {
                try? await Task.sleep(for: .seconds(1))
                if Task.isCancelled { return }
                tick()
            }
        }
        .onDisappear { running = false }
    }

    private func tick() {
            guard running, !finished else { return }
            let before = current.index
            elapsed += 1
            if finished {
                running = false
                UINotificationFeedbackGenerator().notificationOccurred(.success)
                UIAccessibility.post(notification: .announcement, argument: "Warm-up done.")
            } else if current.index != before {
                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                UIAccessibility.post(notification: .announcement, argument: Self.steps[current.index].title)
            }
    }

    private var stepView: some View {
        let step = Self.steps[current.index]
        return VStack(spacing: 18) {
            ZStack {
                Circle()
                    .fill(Theme.accent.opacity(0.3))
                    .frame(width: 180, height: 180)
                    .scaleEffect(current.index == 0 && !reduceMotion ? (inhaling ? 1.0 : 0.6) : 0.85)
                    .animation(reduceMotion ? nil : .easeInOut(duration: inhaling ? 4 : 6), value: inhaling)
                Text(finished ? "✓" : "\(current.left)")
                    .font(Theme.body(40, semibold: true))
                    .foregroundStyle(palette.text)
                    .monospacedDigit()
            }
            .accessibilityHidden(true)
            Text("Step \(current.index + 1) of \(Self.steps.count)").capsLabel(size: 11, tracking: 1.5, color: palette.muted)
            Text(finished ? "You\u{2019}re ready." : (current.index == 0 && running ? (inhaling ? "Breathe in" : "Breathe out") : step.title))
                .font(Theme.body(22, relativeTo: .title2, semibold: true))
                .foregroundStyle(palette.text)
            Text(finished ? "Take one more slow breath, then start your take." : step.detail)
                .font(Theme.body(17))
                .foregroundStyle(palette.soft)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }
}
