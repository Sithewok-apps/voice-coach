import Foundation

/// Everything specific to this app that the generic chassis needs: product IDs, links and copy.
enum AppConfig {
    static let appName = "Voice Score"
    /// The three products, set up in App Store Connect with exactly these types:
    /// the week pass as a NON-RENEWING subscription, monthly as an auto-renewable subscription
    /// (no introductory offer), lifetime as a non-consumable.
    static let products = ProductCatalog(
        pass: "com.sithewok.voicecoach.weekpass",
        passDays: 7,
        subscription: "com.sithewok.voicecoach.monthly",
        subscriptionName: "monthly",
        lifetime: "com.sithewok.voicecoach.lifetime"
    )

    static let links = LegalLinks(
        privacy: url("https://github.com/Sithewok-apps/voice-coach/blob/main/PRIVACY.md"),
        terms: url("https://www.apple.com/legal/internet-services/itunes/dev/stdeula/"),
        support: url("https://github.com/Sithewok-apps/voice-coach/issues")
    )

    static let paywall = PaywallConfig(
        title: "Voice Score Pro",
        benefits: [
            "All five sub-scores on every take, with a plain tip for each weak spot",
            "Your words, marked up: fillers, rushed stretches and pauses",
            "Practice that follows your last take, plus the 21-day Foundations plan",
            "Before and after: your first take against your latest, to see and to hear",
            "Your wall of prints: every take you have pressed"
        ],
        links: links
    )

    static let onboarding = OnboardingConfig(
        welcomeTitle: "What does your voice look like?",
        welcomeText: "Read aloud for 30 seconds. The app measures your pace, pitch, pauses and loudness and presses them into a print, a voice type and a score. Then practise with short daily drills. Your voice is measured on this iPhone and never leaves it.",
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
        summaryTitle: "How it works",
        // The quiz answers are saved but don't change the plan yet, so this page promises nothing personal.
        summary: { answers in
            var lines: [String] = []
            if let focus = answers["focus"] { lines.append("Your goal: \(focus.lowercased())") }
            lines.append("Start with one 30-second take")
            lines.append("See your print, your voice type and a Voice Score from 0 to 100")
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
