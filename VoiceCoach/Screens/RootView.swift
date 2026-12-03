import SwiftUI

/// The three tabs.
enum AppTab: Hashable {
    case studio, prints, practice
}

/// Which tab is showing. Shared, so a result screen can send the user on to Practice.
@MainActor
final class Router: ObservableObject {
    @Published var tab: AppTab = .studio
}

/// First run: onboarding, then the paywall once (it can be closed). After that: the three tabs.
@MainActor
struct RootView: View {
    @AppStorage("onboardingDone") private var onboardingDone = false
    @AppStorage("onboardingFocus") private var onboardingFocus = ""
    @EnvironmentObject private var router: Router
    @EnvironmentObject private var entitlements: Entitlements
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.scenePhase) private var scenePhase
    @State private var showPaywall = false

    init() {
        Chrome.apply()
    }

    /// The studio and the first-run pages are always dark. Everything else follows the phone.
    private var forcedScheme: ColorScheme? {
        (!onboardingDone || router.tab == .studio) ? .dark : nil
    }

    var body: some View {
        let palette = Theme.palette(for: colorScheme)
        return Group {
            if onboardingDone {
                TabView(selection: $router.tab) {
                    StudioView()
                        .tabItem { Text("STUDIO") }
                        .tag(AppTab.studio)
                    PrintsView()
                        .tabItem { Text("PRINTS") }
                        .tag(AppTab.prints)
                    PracticeView()
                        .tabItem { Text("PRACTICE") }
                        .tag(AppTab.practice)
                }
                .tint(palette.isNight ? palette.accent : palette.redText)
            } else {
                OnboardingView(
                    config: AppConfig.onboarding,
                    hero: AnyView(VoiceprintView(data: VoiceprintData.sample, ink: VoiceType.diplomat.ink, finish: .night).accessibilityHidden(true))
                ) { answers in
                    onboardingFocus = answers["focus"] ?? ""
                    onboardingDone = true
                    // Someone who already has Pro (a reinstall, say) is not shown the plans again.
                    showPaywall = !entitlements.isPro
                }
            }
        }
        .preferredColorScheme(forcedScheme)
        // On the group, not on a branch, so the sheet survives the switch from onboarding to the tabs.
        .sheet(isPresented: $showPaywall) { PaywallView(config: AppConfig.paywall) }
        // A pass can end, or a purchase can be made on another device, while the app is away.
        .onChange(of: scenePhase) {
            if scenePhase == .active { Task { await entitlements.refresh() } }
        }
    }
}
