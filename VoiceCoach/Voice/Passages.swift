import Foundation

/// The words users read or talk about. All written for this app.
enum Passages {
    /// About 75 words each: roughly 30 seconds at a comfortable pace.
    static let reading: [String] = [
        "Good speaking starts with good listening. Before a meeting, I take one slow breath and decide on the single point I most want people to remember. Then I say it in plain words, and I stop. A short pause gives everyone time to think. If someone asks a question, I listen to all of it before I answer. Clear ideas, a steady pace and a calm voice do most of the work.",
        "Every morning the harbour wakes before the town does. Small boats rock on the grey water while the first ferry sounds its horn. A baker carries warm trays across the square, and the smell of bread follows him. By eight o'clock the cafes are open, the market is busy, and the gulls are arguing over scraps. It is an ordinary day, and that is exactly what makes it lovely.",
        "When you explain something new, start with why it matters. Give one example that people can picture. Use short sentences, and leave a little space between them. If you lose your place, do not apologise. Simply breathe, find your next point and carry on. Most listeners never notice a pause. What they notice is whether you sound interested in what you are saying, so let your voice rise and fall.",
        "A walk is the simplest way I know to clear my head. I leave my phone in my pocket and pay attention to small things: the sound of my steps, the colour of the sky, a dog pulling at its lead. After ten minutes my shoulders drop. After twenty, the problem I was stuck on usually looks smaller. I come home with fewer worries and at least one better idea.",
        "Thank you all for coming. I would like to share three things today. First, where we are now. Second, what we learned over the past few months. Third, what happens next and how you can help. I will keep it short, and there will be time for questions at the end. If anything is unclear along the way, please stop me. Let us begin with where we are.",
        "Learning any skill follows the same quiet pattern. At first it feels awkward, and progress is hard to see. Then, one day, something that used to take effort happens without thinking. The secret is not talent. It is showing up for a few minutes, most days, and paying attention to one small thing at a time. Speaking is no different. A little practice, repeated often, adds up to real change."
    ]

    /// The same kind of text with a slash wherever the reader should pause for one silent beat.
    static let pauses: [String] = [
        "Before I begin, / let me say thank you. / This project took a year. / It took patience, / long evenings / and a lot of coffee. / There were days when nothing worked. / There were days when everything did. / Today, / I want to show you what we built, / why it matters, / and what comes next.",
        "Here is the plan. / First, / we listen. / Second, / we ask one clear question. / Third, / we wait for the answer. / Silence is not empty. / It is where people think. / So slow down, / breathe, / and let your last sentence land / before you start the next one.",
        "Some news is good. / Some news is hard. / Either way, / people remember how you said it. / Say the main point first. / Pause. / Give the reason. / Pause again. / Then say what happens now. / Three short steps, / three calm breaths, / and one clear message.",
        "I have one request. / Tomorrow, / in your first conversation, / try this. / Finish your sentence. / Close your mouth. / Count one beat in your head. / Then speak again. / It will feel long to you. / To everyone else, / it will sound calm, / sure / and easy to follow."
    ]

    /// Sentences with one word in capitals to lift the voice on.
    static let emphasis: [String] = [
        "I didn't say she took the KEYS. / I didn't say SHE took the keys. / I didn't SAY she took the keys. / This is the BEST part of the day. / We need this by FRIDAY, not Monday. / That is a REALLY good question.",
        "TODAY is the day we start. / Today is the day WE start. / What a WONDERFUL surprise. / Are you SURE about that? / I have ONE thing to ask. / It was the biggest fish I have EVER seen.",
        "Do you want tea or COFFEE? / The answer is YES. / Please, come IN. / I could not BELIEVE my eyes. / First we plan, THEN we build. / It is not about speed. It is about CARE."
    ]

    static let articulation: [String] = [
        "Red leather, yellow leather.",
        "The lips, the teeth, the tip of the tongue.",
        "She sells seashells by the seashore.",
        "A proper copper coffee pot.",
        "Unique New York, unique New York.",
        "Peter Piper picked a peck of pickled peppers.",
        "Eleven benevolent elephants."
    ]

    static let talkPrompts: [String] = [
        "Describe your morning so far, step by step.",
        "Explain how to make your favourite meal.",
        "Talk about a place you would like to visit, and why.",
        "Describe your job or studies to someone who has never heard of them.",
        "Tell the story of a film or book you enjoyed.",
        "Give your opinion: are mornings or evenings better?",
        "Teach a simple skill you know well, as if to a friend."
    ]

    /// Picks by position, wrapping around. Never random, so the choice is repeatable.
    static func pick(_ list: [String], _ index: Int) -> String {
        guard !list.isEmpty else { return "" }
        return list[((index % list.count) + list.count) % list.count]
    }
}
