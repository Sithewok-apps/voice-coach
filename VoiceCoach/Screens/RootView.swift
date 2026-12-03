import SwiftUI

/// First run: onboarding, then the paywall once (it can be closed). After that: the three tabs.
@MainActor
struct RootView: View {
    @AppStorage("onboardingDone") private var onboardingDone = false
    @AppStorage("onboardingFocus") private var onboardingFocus = ""
    @State private var showPaywall = false

    var body: some View {
        Group {
            if onboardingDone {
                TabView {
                    TodayView()
                        .tabItem { Label("Today", systemImage: "sun.max") }
                    ProgressTab()
                        .tabItem { Label("Progress", systemImage: "chart.line.uptrend.xyaxis") }
                    NavigationStack {
                        SettingsView(paywall: AppConfig.paywall)
                            .navigationTitle("Settings")
                    }
                    .tabItem { Label("Settings", systemImage: "gearshape") }
                }
                .tint(Theme.pink)
            } else {
                OnboardingView(
                    config: AppConfig.onboarding,
                    hero: AnyView(VoiceprintView(data: VoiceprintData.sample).accessibilityHidden(true))
                ) { answers in
                    onboardingFocus = answers["focus"] ?? ""
                    onboardingDone = true
                    showPaywall = true
                }
            }
        }
        // On the group, not on a branch, so the sheet survives the switch from onboarding to the tabs.
        .sheet(isPresented: $showPaywall) { PaywallView(config: AppConfig.paywall) }
    }
}
