import SwiftUI

@main
struct VoiceCoachApp: App {
    @StateObject private var entitlements = Entitlements(productIDs: AppConfig.productIDs)
    @StateObject private var history = HistoryStore()
    @StateObject private var streak = Streak(key: "streak")
    @StateObject private var progress = PlanProgress()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(entitlements)
                .environmentObject(history)
                .environmentObject(streak)
                .environmentObject(progress)
                // The Voiceprint look is dark only.
                .preferredColorScheme(.dark)
                .tint(Theme.pink)
        }
    }
}
