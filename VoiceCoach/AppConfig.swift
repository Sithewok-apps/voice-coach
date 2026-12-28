import Foundation

/// Everything specific to this app that the generic chassis needs: links and copy.
enum AppConfig {
    static let appName = "Stage Fright"
    static let tagline = "Turn nerves into confidence."
    static let links = LegalLinks(
        privacy: url("https://github.com/Sithewok-apps/voice-coach/blob/main/PRIVACY.md"),
        terms: url("https://www.apple.com/legal/internet-services/itunes/dev/stdeula/"),
        support: url("https://github.com/Sithewok-apps/voice-coach/issues")
    )

    static let onboarding = OnboardingConfig(
        welcomeTitle: "Turn nerves into confidence.",
        welcomeText: "Read aloud for 30 seconds. The app measures your pace, pitch, pauses and loudness and draws them as a print, with a voice type and a score. Then practise with short daily drills. Your voice is measured on this iPhone and never leaves it.",
        questions: [
            QuizQuestion(id: "focus", prompt: "What would you most like to work on?", options: [
                "Speaking at a steady pace",
                "Fewer “um”s and “like”s",
                "Sounding more lively",
                "Speaking more clearly"
            ], allowsMultiple: true),
            QuizQuestion(id: "where", prompt: "Where does your voice matter most?", options: [
                "Meetings at work",
                "Presentations and talks",
                "Video and phone calls",
                "Everyday conversations"
            ]),
            QuizQuestion(id: "feeling", prompt: "How do you feel when you speak up?", options: [
                "Mostly confident",
                "A bit nervous",
                "I avoid it when I can"
            ]),
            QuizQuestion(id: "time", prompt: "When will you practise?", options: [
                "In the morning",
                "During the day",
                "In the evening"
            ])
        ],
        summaryTitle: "How it works",
        // The quiz answers are saved but don't change the plan yet, so this page promises nothing personal.
        summary: { answers in
            var lines: [String] = []
            let goals = QuizQuestion.choices(in: answers["focus"]).map { $0.lowercased() }
            if goals.count == 1 {
                lines.append("Your goal: \(goals[0])")
            } else if goals.count > 1 {
                let last = goals[goals.count - 1]
                lines.append("Your goals: \(goals.dropLast().joined(separator: ", ")) and \(last)")
            }
            lines.append("Start with one 30-second take")
            lines.append("See your print, your voice type and a score from 0 to 100")
            lines.append("Practise with short drills, about 5 minutes a day")
            lines.append("Everything is measured on this iPhone, and your recordings stay on it")
            return lines
        },
        finishLabel: "Continue"
    )

    /// Builds a URL from a fixed string. Falls back to a harmless file URL rather than crashing.
    private static func url(_ string: String) -> URL {
        URL(string: string) ?? URL(fileURLWithPath: "/")
    }
}
