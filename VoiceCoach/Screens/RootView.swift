import SwiftUI

/// The four tabs.
enum AppTab: Hashable {
    case stage, library, prints, practice
}

/// Which tab is showing. Shared, so a result screen can send the user on to Practice.
@MainActor
final class Router: ObservableObject {
    @Published var tab: AppTab = .stage
}

/// First run: onboarding, then the paywall once (it can be closed). After that: the four tabs.
@MainActor
struct RootView: View {
    @AppStorage("onboardingDone") private var onboardingDone = false
    @AppStorage("onboardingFocus") private var onboardingFocus = ""
    @EnvironmentObject private var router: Router
    @EnvironmentObject private var entitlements: Entitlements
    @Environment(\.scenePhase) private var scenePhase
    @State private var showPaywall = false

    init() {
        Chrome.apply()
    }

    var body: some View {
        Group {
            if onboardingDone {
                TabView(selection: $router.tab) {
                    StageView()
                        .tabItem { Text("STAGE") }
                        .tag(AppTab.stage)
                    LibraryView()
                        .tabItem { Text("LIBRARY") }
                        .tag(AppTab.library)
                    PrintsView()
                        .tabItem { Text("PRINTS") }
                        .tag(AppTab.prints)
                    PracticeView()
                        .tabItem { Text("PRACTICE") }
                        .tag(AppTab.practice)
                }
                .tint(Theme.pink)
            } else {
                OnboardingView(
                    config: AppConfig.onboarding,
                    hero: AnyView(VoiceprintView(data: VoiceprintData.sample, ink: VoiceType.storyteller.ink).accessibilityHidden(true))
                ) { answers in
                    onboardingFocus = answers["focus"] ?? ""
                    onboardingDone = true
                    // Someone who already owns the unlock (a reinstall, say) is not asked again.
                    showPaywall = !entitlements.isPro
                }
            }
        }
        // The app is dark only (Info.plist also sets UIUserInterfaceStyle to Dark).
        .preferredColorScheme(.dark)
        // On the group, not on a branch, so the sheet survives the switch from onboarding to the tabs.
        .sheet(isPresented: $showPaywall) { PaywallView(config: AppConfig.paywall) }
        // A purchase, a refund or a Family Sharing change can happen while the app is away.
        .onChange(of: scenePhase) {
            if scenePhase == .active { Task { await entitlements.refresh() } }
        }
    }
}
