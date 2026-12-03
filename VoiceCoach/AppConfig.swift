import Foundation

/// Everything specific to this app that the generic chassis needs: product IDs, links and copy.
enum AppConfig {
    static let appName = "Voice Score"
    static let productIDs = ["com.sithewok.voicecoach.weekly", "com.sithewok.voicecoach.yearly"]

    static let links = LegalLinks(
        privacy: url("https://github.com/Sithewok-apps/voice-coach/blob/main/PRIVACY.md"),
        terms: url("https://www.apple.com/legal/internet-services/itunes/dev/stdeula/"),
        support: url("https://github.com/Sithewok-apps/voice-coach/issues")
    )

    static let paywall = PaywallConfig(
        title: "Voice Score Pro",
        benefits: [
            "All five sub-scores, every time you record",
            "A plain tip for each weak spot",
            "The full 21-day plan, about 5 minutes a day",
            "Your score history and progress chart"
        ],
        links: links
    )

    static let onboarding = OnboardingConfig(
        welcomeTitle: "A clear, confident voice in 5 minutes a day",
        welcomeText: "Record 30 seconds, get your Voice Score, and practise with short daily drills. Your voice is measured on this iPhone and never leaves it.",
        questions: [
            QuizQuestion(id: "focus", prompt: "What would you most like to work on?", options: [
                "Speaking at a steady pace",
                "Fewer \"um\"s and \"like\"s",
                "Sounding more lively",
                "Speaking more clearly"
            ]),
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
        summaryTitle: "Your plan",
        summary: { answers in
            var lines: [String] = []
            if let focus = answers["focus"] { lines.append("Your focus: \(focus.lowercased())") }
            if let place = answers["where"] { lines.append("Practice you can use in \(place.lowercased())") }
            lines.append("21 days of short drills, about 5 minutes a day")
            lines.append("A Voice Score from 0 to 100 to see how you're doing")
            lines.append("Start with one 30-second recording")
            return lines
        },
        finishLabel: "Continue"
    )

    /// Builds a URL from a fixed string. Falls back to a harmless file URL rather than crashing.
    private static func url(_ string: String) -> URL {
        URL(string: string) ?? URL(fileURLWithPath: "/")
    }
}
