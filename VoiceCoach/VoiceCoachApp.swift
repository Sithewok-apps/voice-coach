import SwiftUI

@main
struct VoiceCoachApp: App {
    @StateObject private var entitlements = Entitlements(productID: AppConfig.unlockProductID)
    @StateObject private var history = HistoryStore()
    @StateObject private var streak = Streak(key: "streak")
    @StateObject private var progress = PlanProgress()
    @StateObject private var router = Router()
    @StateObject private var lessonMarks = LessonMarks()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(entitlements)
                .environmentObject(history)
                .environmentObject(streak)
                .environmentObject(progress)
                .environmentObject(router)
                .environmentObject(lessonMarks)
                // No forced appearance here: the studio is dark, print screens follow the phone (see RootView).
                .tint(Theme.accent)
        }
    }
}
