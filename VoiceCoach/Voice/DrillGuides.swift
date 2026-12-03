import Combine
import SwiftUI

/// A dot that grows once per beat. Visual only: the microphone is in use, so no sound is played.
struct MetronomeDot: View {
    let beatsPerMinute: Int

    var body: some View {
        let half = 30.0 / Double(max(beatsPerMinute, 1))
        TimelineView(.periodic(from: Date(timeIntervalSinceReferenceDate: 0), by: half)) { context in
            let tick = Int(context.date.timeIntervalSinceReferenceDate / half)
            Circle()
                .fill(Color.accentColor)
                .frame(width: 32, height: 32)
                .scaleEffect(tick % 2 == 0 ? 1.0 : 0.55)
                .animation(.easeOut(duration: half * 0.8), value: tick)
        }
        .frame(maxWidth: .infinity)
        .accessibilityHidden(true)
    }
}

/// A timed breathing guide: in for 4 seconds, out for 6, until the time is up. Nothing is recorded.
struct BreathingGuide: View {
    let seconds: Int
    let onFinish: () -> Void

    @State private var elapsed = 0
    @State private var running = false
    private let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    private var inhaling: Bool { running && elapsed % 10 < 4 }
    private var finished: Bool { elapsed >= seconds }

    var body: some View {
        VStack(spacing: 16) {
            Circle()
                .fill(Color.accentColor.opacity(0.35))
                .frame(width: 170, height: 170)
                .scaleEffect(inhaling ? 1.0 : 0.6)
                .animation(.easeInOut(duration: inhaling ? 4 : 6), value: inhaling)
            if finished {
                Text("Nicely done.").font(.headline)
            } else if running {
                Text(inhaling ? "Breathe in" : "Breathe out").font(.title3.weight(.semibold))
                Text("\(seconds - elapsed) seconds left").foregroundStyle(.secondary).monospacedDigit()
            } else {
                Button("Start") { running = true }
                    .buttonStyle(.borderedProminent)
            }
        }
        .frame(maxWidth: .infinity)
        .onReceive(timer) { _ in
            guard running else { return }
            elapsed += 1
            if elapsed >= seconds {
                running = false
                onFinish()
            }
        }
    }
}
