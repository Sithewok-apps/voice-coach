import SwiftUI

@main
struct VoiceCoachApp: App {
    @StateObject private var history = HistoryStore()
    @StateObject private var speeches = OwnSpeechStore.shared
    @StateObject private var streak = Streak(key: "streak")
    @StateObject private var progress = PlanProgress()
    @StateObject private var router = Router()
    @StateObject private var lessonMarks = LessonMarks()
    #if DEBUG
    @StateObject private var trophies = ProcessInfo.processInfo.arguments.contains("-demoTrophies") ? TrophyStore.demo() : TrophyStore()
    #else
    @StateObject private var trophies = TrophyStore()
    #endif

    #if DEBUG
    init() {
        // Launch switches for tests (Chassis/TestHooks.swift): runs before any store reads its file.
        TestHooks.prepareAtLaunch()
    }
    #endif

    var body: some Scene {
        WindowGroup {
            #if DEBUG
            if CardExport.isOn { CardExport() } else if MarkupDemo.isOn { MarkupDemo.view } else if ProgressDemo.isOn { ProgressDemo.view } else if ProcessInfo.processInfo.arguments.contains("-demoWarmUp") { WarmUpView() } else if ProcessInfo.processInfo.arguments.contains("-demoQuestion") { QuestionView(speech: MarkupDemo.script + " It was my sister's wedding, and the page with my notes had fallen behind the cake table. I had to speak from memory, and that is when I learned that the best speeches come from the heart.", asker: "The Critic") } else { root }
            #else
            root
            #endif
        }
    }

    private var root: some View {
            RootView()
                .environmentObject(history)
                .environmentObject(speeches)
                .environmentObject(trophies)
                .environmentObject(streak)
                .environmentObject(progress)
                .environmentObject(router)
                .environmentObject(lessonMarks)
                .tint(Theme.accent)
                .testHooks()
    }
}
