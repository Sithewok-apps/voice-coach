import Foundation
#if canImport(FoundationModels)
import FoundationModels
#endif

/// 7f, answer questions: someone in the audience asks one follow-up question about the speech,
/// written by Apple's on-device model (Apple Intelligence). Nothing leaves the phone. On phones
/// without it, `isAvailable` is false and the feature is simply not offered.
enum AudienceQuestion {
    /// The on-device model is on this phone, switched on and ready.
    static var isAvailable: Bool {
        #if canImport(FoundationModels)
        if #available(iOS 26.0, *) {
            return SystemLanguageModel.default.isAvailable
        }
        #endif
        return false
    }

    /// Enough of the speech to ask about: at least 20 words.
    static func hasEnough(_ text: String) -> Bool {
        text.split(whereSeparator: \.isWhitespace).count >= 20
    }

    enum Failure: Error { case unavailable, empty }

    /// One short question about `speech`, asked by `asker` (a villain's name, or nil for an
    /// ordinary member of the audience).
    static func ask(about speech: String, asker: String?) async throws -> String {
        #if canImport(FoundationModels)
        if #available(iOS 26.0, *) {
            let who = asker.map { "You are \($0), a hard-to-please member of the audience." }
                ?? "You are a curious member of the audience."
            let session = LanguageModelSession(instructions: """
                \(who) The user has just given a short speech. Ask ONE follow-up question about \
                what they said, the kind a real audience member would ask at the end. Keep it under \
                25 words. Be pointed but polite; no insults. Reply with the question only.
                """)
            let text = String(speech.prefix(4000))
            let reply = try await session.respond(to: "The speech:\n\n\(text)")
            let question = reply.content.trimmingCharacters(in: .whitespacesAndNewlines.union(CharacterSet(charactersIn: "\"“”")))
            guard !question.isEmpty else { throw Failure.empty }
            return question
        }
        #endif
        throw Failure.unavailable
    }

    /// One kind sentence on whether the spoken `answer` dealt with the question. Nil when the
    /// model can't say.
    static func feedback(question: String, answer: String) async -> String? {
        #if canImport(FoundationModels)
        if #available(iOS 26.0, *) {
            let session = LanguageModelSession(instructions: """
                You coach people who are practising answering audience questions. Given a question \
                and the transcript of a spoken answer, reply with ONE short, kind sentence (under 30 \
                words) saying whether the answer dealt with the question and one thing to do better. \
                Do not comment on grammar or on transcription mistakes.
                """)
            guard let reply = try? await session.respond(to: "Question: \(question)\n\nAnswer: \(String(answer.prefix(3000)))") else { return nil }
            let line = reply.content.trimmingCharacters(in: .whitespacesAndNewlines)
            return line.isEmpty ? nil : line
        }
        #endif
        return nil
    }
}
