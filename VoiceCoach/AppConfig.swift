import Foundation

/// Everything specific to this app that the generic chassis needs: product IDs, links and copy.
enum AppConfig {
    static let appName = "Stage Fright"
    static let tagline = "Turn nerves into confidence."
    /// The one purchase, set up in App Store Connect as a NON-CONSUMABLE (Family Sharing turned on).
    /// It is bought once and unlocks everything for good.
    static let unlockProductID = "com.sithewok.voicecoach.unlock"

    static let links = LegalLinks(
        privacy: url("https://github.com/Sithewok-apps/voice-coach/blob/main/PRIVACY.md"),
        terms: url("https://www.apple.com/legal/internet-services/itunes/dev/stdeula/"),
        support: url("https://github.com/Sithewok-apps/voice-coach/issues")
    )

    static let paywall = PaywallConfig(
        title: "Unlock everything",
        benefits: [
            "All five sub-scores on every take, with a plain tip for each weak spot",
            "Your words, marked up: fillers, rushed stretches and pauses",
            libraryLine,
            practiceLine,
            "Before and after: your first take against your latest, to see and to hear",
            "Your wall of prints: every take you have recorded",
            "Composure: what happened around every curveball card, not only the first"
        ],
        links: links
    )

    /// Counts the pieces that are really in this build, so the line can't overstate them.
    private static var libraryLine: String {
        let pieces = Library.pieceCount
        let shelves = Library.collections.count
        guard pieces > 0, shelves > 1 else { return "The whole Library of pieces to read aloud and to answer" }
        return "The whole Library: all \(pieces) pieces in \(shelves) collections"
    }

    /// Lessons are only promised when this build carries more of them than the free ones.
    private static var practiceLine: String {
        let rest = "ractice that follows your last take, and the 21-day Foundations plan"
        return Lessons.all.count > Lessons.freeCount ? "Every lesson, p" + rest : "P" + rest
    }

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
