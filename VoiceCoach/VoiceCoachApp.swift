import SwiftUI

@main
struct VoiceCoachApp: App {
    @StateObject private var entitlements = Entitlements(productIDs: AppConfig.productIDs)
    @StateObject private var history = HistoryStore()
    @StateObject private var streak = Streak(key: "streak")
    @StateObject private var progress = PlanProgress()
    @StateObject private var router = Router()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(entitlements)
                .environmentObject(history)
                .environmentObject(streak)
                .environmentObject(progress)
                .environmentObject(router)
                // No forced appearance here: the studio is dark, print screens follow the phone (see RootView).
                .tint(Theme.accent)
        }
    }
}
