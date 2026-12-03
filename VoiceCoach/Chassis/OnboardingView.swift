import SwiftUI

/// One multiple-choice question in the first-run quiz.
struct QuizQuestion: Identifiable {
    let id: String
    let prompt: String
    let options: [String]
}

/// Everything the generic onboarding needs from an app.
struct OnboardingConfig {
    let welcomeTitle: String
    let welcomeText: String
    let questions: [QuizQuestion]
    let summaryTitle: String
    /// Builds the summary lines from the answers (question id → chosen option).
    let summary: ([String: String]) -> [String]
    let finishLabel: String
}

/// Welcome → one page per question → summary → `onFinish` with the answers.
struct OnboardingView: View {
    let config: OnboardingConfig
    let onFinish: ([String: String]) -> Void

    /// 0 is the welcome page, 1...n are the questions, n + 1 is the summary.
    @State private var step = 0
    @State private var answers: [String: String] = [:]

    private var lastStep: Int { config.questions.count + 1 }

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            ProgressView(value: Double(step), total: Double(lastStep))
            if step == 0 {
                welcome
            } else if step <= config.questions.count {
                questionPage(config.questions[step - 1])
            } else {
                summaryPage
            }
            Spacer(minLength: 0)
            if step > 0 {
                Button("Back") { step -= 1 }
                    .frame(maxWidth: .infinity)
            }
        }
        .padding(24)
        .animation(.default, value: step)
    }

    private var welcome: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(config.welcomeTitle).font(.largeTitle.bold())
            Text(config.welcomeText).font(.title3).foregroundStyle(.secondary)
            Spacer(minLength: 0)
            bigButton("Get started") { step = 1 }
        }
    }

    private func questionPage(_ question: QuizQuestion) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Question \(step) of \(config.questions.count)").font(.subheadline).foregroundStyle(.secondary)
            Text(question.prompt).font(.title2.bold())
            ForEach(question.options, id: \.self) { option in
                let chosen = answers[question.id] == option
                Button {
                    answers[question.id] = option
                    step += 1
                } label: {
                    HStack {
                        Text(option)
                        Spacer()
                        if chosen { Image(systemName: "checkmark") }
                    }
                    .padding()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(uiColor: .secondarySystemBackground), in: RoundedRectangle(cornerRadius: 14))
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var summaryPage: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(config.summaryTitle).font(.title.bold())
            ForEach(config.summary(answers), id: \.self) { line in
                Label(line, systemImage: "checkmark.circle.fill")
            }
            Spacer(minLength: 0)
            bigButton(config.finishLabel) { onFinish(answers) }
        }
    }

    private func bigButton(_ label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(label).font(.headline).frame(maxWidth: .infinity).padding(.vertical, 6)
        }
        .buttonStyle(.borderedProminent)
    }
}
