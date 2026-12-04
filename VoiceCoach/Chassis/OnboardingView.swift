import SwiftUI

/// One multiple-choice question in the first-run quiz.
struct QuizQuestion: Identifiable {
    let id: String
    let prompt: String
    let options: [String]
    /// True lets the user choose several options. The choices are then saved as one string,
    /// joined with `QuizQuestion.separator`, in the order the options are listed.
    var allowsMultiple = false

    /// Sits between the choices of a question that allows several. Never part of an option's text.
    static let separator = "\n"

    /// The options chosen in a saved answer: one for an ordinary question, any number for a
    /// question that allows several. Empty for no answer.
    static func choices(in answer: String?) -> [String] {
        guard let answer, !answer.isEmpty else { return [] }
        return answer.components(separatedBy: separator).filter { !$0.isEmpty }
    }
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

    private var palette: Palette { Theme.nerve }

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
                } else if config.questions[step - 1].allowsMultiple {
                    // A question with several answers can't move on at the first tap.
                    let answered = !QuizQuestion.choices(in: answers[config.questions[step - 1].id]).isEmpty
                    Button("Next") { step += 1 }
                        .buttonStyle(.voicePrimary)
                        .disabled(!answered)
                        .opacity(answered ? 1 : 0.4)
                }
                Button("Back") { step -= 1 }
                    .buttonStyle(.voiceQuiet)
            }
        }
        .padding(24)
        .stageBackground()
        .animation(.default, value: step)
    }

    /// One thin segment per page; the ones reached so far are lit.
    private var stepBar: some View {
        HStack(spacing: 6) {
            ForEach(0...lastStep, id: \.self) { index in
                Capsule()
                    .fill(index <= step ? palette.pink : palette.hairline)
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
            if question.allowsMultiple {
                Text("Choose as many as you like").capsLabel(size: 11, tracking: 1.5, color: palette.pink)
            }
            ForEach(question.options, id: \.self) { option in
                let chosen = QuizQuestion.choices(in: answers[question.id]).contains(option)
                Button {
                    choose(option, for: question)
                } label: {
                    HStack {
                        Text(option).font(Theme.body(17, semibold: true))
                        Spacer()
                        // A round mark for "pick one", a square one for "pick any".
                        RoundedRectangle(cornerRadius: question.allowsMultiple ? 4 : 8, style: .continuous)
                            .fill(chosen ? palette.accent : Color.clear)
                            .frame(width: 16, height: 16)
                            .overlay(
                                RoundedRectangle(cornerRadius: question.allowsMultiple ? 4 : 8, style: .continuous)
                                    .strokeBorder(chosen ? palette.accent : palette.muted, lineWidth: 2)
                            )
                    }
                    .foregroundStyle(palette.text)
                    .themeCard(selected: chosen)
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(chosen ? .isSelected : [])
            }
        }
    }

    /// One tap on an option. An ordinary question takes the answer and moves on. A question that
    /// allows several switches the option on or off and waits for "Next".
    private func choose(_ option: String, for question: QuizQuestion) {
        guard question.allowsMultiple else {
            answers[question.id] = option
            step += 1
            return
        }
        var chosen = QuizQuestion.choices(in: answers[question.id])
        if let index = chosen.firstIndex(of: option) {
            chosen.remove(at: index)
        } else {
            chosen.append(option)
        }
        // Kept in the order the options are listed, whatever order they were tapped in.
        let ordered = question.options.filter { chosen.contains($0) }
        answers[question.id] = ordered.isEmpty ? nil : ordered.joined(separator: QuizQuestion.separator)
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
