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

    private var palette: Palette { Theme.studio }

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
        .studioBackground()
        // First run happens in the studio, so these pages are dark whatever the phone is set to.
        .environment(\.colorScheme, .dark)
        .animation(.default, value: step)
    }

    /// One thin square segment per page; the ones reached so far are lit.
    private var stepBar: some View {
        HStack(spacing: 6) {
            ForEach(0...lastStep, id: \.self) { index in
                Rectangle()
                    .fill(index <= step ? palette.accent : palette.hairline)
                    .frame(height: 3)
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
                .displayFont(.largeTitle)
                .foregroundStyle(palette.text)
            Text(config.welcomeText)
                .font(Theme.body(19, relativeTo: .title3))
                .lineSpacing(4)
                .foregroundStyle(palette.soft)
        }
    }

    private func questionPage(_ question: QuizQuestion) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Question \(step) of \(config.questions.count)").capsLabel(color: palette.muted)
            Text(question.prompt)
                .displayFont(.title2)
                .foregroundStyle(palette.text)
                .padding(.bottom, 4)
            ForEach(question.options, id: \.self) { option in
                let chosen = answers[question.id] == option
                Button {
                    answers[question.id] = option
                    step += 1
                } label: {
                    HStack {
                        Text(option).font(Theme.body(17, semibold: true))
                        Spacer()
                        Rectangle()
                            .fill(chosen ? palette.accent : Color.clear)
                            .frame(width: 14, height: 14)
                            .overlay(Rectangle().strokeBorder(chosen ? palette.accent : palette.muted, lineWidth: 2))
                    }
                    .foregroundStyle(palette.text)
                    .themeCard(selected: chosen)
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(chosen ? .isSelected : [])
            }
        }
    }

    /// The summary as a numbered list in label lettering.
    private var summaryPage: some View {
        let lines = config.summary(answers)
        return VStack(alignment: .leading, spacing: 0) {
            Text(config.summaryTitle)
                .displayFont(.largeTitle)
                .foregroundStyle(palette.text)
                .padding(.bottom, 18)
            ForEach(Array(lines.enumerated()), id: \.offset) { index, line in
                Rule(color: palette.hairline, thickness: 1)
                HStack(alignment: .firstTextBaseline, spacing: 14) {
                    Text(index < 9 ? "0\(index + 1)" : "\(index + 1)")
                        .capsLabel(bold: true, color: palette.accent)
                        .accessibilityHidden(true)
                    Text(line)
                        .font(Theme.body(17))
                        .foregroundStyle(palette.text)
                }
                .padding(.vertical, 12)
            }
            Rule(color: palette.hairline, thickness: 1)
        }
    }
}
