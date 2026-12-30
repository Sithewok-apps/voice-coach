import SwiftUI

/// The question after a take (7f): the audience member's question, then a short spoken answer
/// with its numbers and one line of feedback. The answer is not saved and makes no print.
@MainActor
struct QuestionView: View {
    /// What the question is about: the script, or what was heard.
    let speech: String
    let asker: String?

    @Environment(\.dismiss) private var dismiss
    @State private var question: String?
    @State private var failed = false
    @State private var answering = false
    @State private var answer: Answer?
    @State private var feedback: String?
    @State private var thinking = false
    @State private var feedbackTask: Task<Void, Never>?
    /// Why there are no words for the answer (speech recognition off), when that is the case.
    @State private var transcriptNote: String?
    @State private var cutShort = false

    private var palette: Palette { Theme.nerve }

    struct Answer {
        let seconds: Double
        let words: Int
        let ums: Int
        let longestPause: Double
        let text: String
    }

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 18) {
                Text(asker.map { "\($0) has a question" } ?? "A question from the audience")
                    .capsLabel(size: 12, tracking: 1.5, bold: true, color: palette.pink)
                if let question {
                    Text("\u{201C}\(question)\u{201D}")
                        .displayFont(.title2)
                        .foregroundStyle(palette.text)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityAddTraits(.isHeader)
                } else if failed {
                    Text("The question couldn't be written this time.")
                        .font(Theme.body(17)).foregroundStyle(palette.soft)
                    Button("Try again") { failed = false; Task { await ask() } }
                        .buttonStyle(.voiceQuiet)
                } else {
                    HStack(spacing: 10) {
                        ProgressView().tint(palette.accent)
                        Text("Thinking of a question…").font(Theme.body(17)).foregroundStyle(palette.soft)
                    }
                }
                if let answer {
                    result(answer)
                    Spacer(minLength: 0)
                    Button("Answer again") {
                        feedbackTask?.cancel()
                        self.answer = nil; feedback = nil; thinking = false; answering = true
                    }
                        .buttonStyle(.voiceQuiet)
                } else if answering {
                    RecordPanel(maxSeconds: 45, label: "Answer", stopHint: "Tap when you've answered") { recording in
                        finish(recording)
                    }
                } else if question != nil {
                    Text("Answer out loud, as if you were still on stage. Up to 45 seconds. Your answer isn't saved.")
                        .font(Theme.body(15)).foregroundStyle(palette.soft)
                    Spacer(minLength: 0)
                    Button("Answer it") { answering = true }
                        .buttonStyle(.voicePrimary)
                } else {
                    Spacer(minLength: 0)
                }
            }
            .padding(20)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .stageBackground()
            .navigationTitle("Questions")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }
        .task { await ask() }
        .onDisappear { feedbackTask?.cancel() }
    }

    private func ask() async {
        guard question == nil else { return }
        do {
            question = try await AudienceQuestion.ask(about: speech, asker: asker)
        } catch {
            failed = true
        }
    }

    private func finish(_ recording: Recording) {
        let spoken = recording.words ?? []
        let tokens = Analyzer.words(in: spoken)
        var longest = 0.0
        for (a, b) in zip(spoken, spoken.dropFirst()) { longest = max(longest, b.start - (a.start + a.duration)) }
        let text = spoken.map(\.text).joined(separator: " ")
        feedbackTask?.cancel()
        feedback = nil
        cutShort = recording.endedEarly
        transcriptNote = recording.words == nil ? recording.transcriptNote : nil
        answer = Answer(seconds: recording.duration, words: tokens.count, ums: Analyzer.countFillers(tokens), longestPause: longest, text: text)
        answering = false
        guard let question, !tokens.isEmpty else { thinking = false; return }
        thinking = true
        feedbackTask = Task {
            let line = await AudienceQuestion.feedback(question: question, answer: text)
            guard !Task.isCancelled else { return }
            feedback = line
            thinking = false
        }
    }

    private func result(_ answer: Answer) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Your answer").capsLabel(bold: true, color: palette.soft)
            HStack(spacing: 10) {
                stat("Time", LabelText.clock(answer.seconds))
                stat("Ums", String(answer.ums))
                stat("Longest pause", String(format: "%.1f s", answer.longestPause))
            }
            if cutShort {
                Text("Something interrupted your answer, so this covers what was recorded up to then.")
                    .font(Theme.body(14)).foregroundStyle(palette.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if answer.words == 0 {
                Text(transcriptNote ?? "No words were heard, so there's no feedback this time.")
                    .font(Theme.body(15)).foregroundStyle(palette.muted)
            } else if let feedback {
                Text(feedback).font(Theme.body(17)).foregroundStyle(palette.text)
                    .fixedSize(horizontal: false, vertical: true)
            } else if thinking {
                HStack(spacing: 10) {
                    ProgressView().tint(palette.accent)
                    Text("Listening back…").font(Theme.body(15)).foregroundStyle(palette.muted)
                }
            }
        }
        .themeCard()
    }

    private func stat(_ title: String, _ value: String) -> some View {
        VStack(spacing: 4) {
            Text(value).font(Theme.body(20, semibold: true)).foregroundStyle(palette.text).monospacedDigit()
            Text(title).capsLabel(size: 10, tracking: 1.2, color: palette.muted)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }
}
