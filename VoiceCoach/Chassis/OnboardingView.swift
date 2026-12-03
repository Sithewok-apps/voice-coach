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
    /// Optional artwork for the welcome page, supplied by the app so this file stays generic.
    var hero: AnyView? = nil
    let onFinish: ([String: String]) -> Void

    /// 0 is the welcome page, 1...n are the questions, n + 1 is the summary.
    @State private var step = 0
    @State private var answers: [String: String] = [:]

    private var lastStep: Int { config.questions.count + 1 }

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            stepBar
            ScrollView {
                Group {
                    if step == 0 {
                        welcome
                    } else if step <= config.questions.count {
                        questionPage(config.questions[step - 1])
                    } else {
                        summaryPage
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            if step == 0 {
                Button("Get started") { step = 1 }
                    .buttonStyle(.voicePrimary)
            } else {
                if step > config.questions.count {
                    Button(config.finishLabel) { onFinish(answers) }
                        .buttonStyle(.voicePrimary)
                }
                Button("Back") { step -= 1 }
                    .buttonStyle(.voiceQuiet)
            }
        }
        .padding(24)
        .glowBackground()
        .animation(.default, value: step)
    }

    /// One thin segment per page; the ones reached so far are lit.
    private var stepBar: some View {
        HStack(spacing: 6) {
            ForEach(0...lastStep, id: \.self) { index in
                Capsule()
                    .fill(index <= step ? Theme.pink : Theme.line)
                    .frame(height: 4)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Step \(step + 1) of \(lastStep + 1)")
    }

    private var welcome: some View {
        VStack(alignment: .leading, spacing: 16) {
            if let hero {
                hero
                    .frame(maxWidth: 300)
                    .frame(maxWidth: .infinity)
            }
            Text(config.welcomeTitle)
                .displayFont(.title)
                .foregroundStyle(Theme.ink)
            Text(config.welcomeText)
                .font(.title3)
                .lineSpacing(3)
                .foregroundStyle(Theme.soft)
        }
    }

    private func questionPage(_ question: QuizQuestion) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Question \(step) of \(config.questions.count)").capsLabel()
            Text(question.prompt)
                .displayFont(.title2)
                .foregroundStyle(Theme.ink)
                .padding(.bottom, 4)
            ForEach(question.options, id: \.self) { option in
                let chosen = answers[question.id] == option
                Button {
                    answers[question.id] = option
                    step += 1
                } label: {
                    HStack {
                        Text(option).font(.body.weight(.medium))
                        Spacer()
                        if chosen { Image(systemName: "checkmark").foregroundStyle(Theme.pink) }
                    }
                    .foregroundStyle(Theme.ink)
                    .themeCard(selected: chosen)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var summaryPage: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(config.summaryTitle)
                .displayFont(.title)
                .foregroundStyle(Theme.ink)
                .padding(.bottom, 4)
            ForEach(config.summary(answers), id: \.self) { line in
                Label {
                    Text(line).foregroundStyle(Theme.ink)
                } icon: {
                    Image(systemName: "checkmark.circle.fill").foregroundStyle(Theme.cyan)
                }
            }
        }
    }
}
