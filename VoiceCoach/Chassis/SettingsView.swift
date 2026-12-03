import SwiftUI

/// Generic settings screen: subscription status, restore, manage, and the legal and support links.
@MainActor
struct SettingsView: View {
    let paywall: PaywallConfig

    @EnvironmentObject private var entitlements: Entitlements
    @Environment(\.openURL) private var openURL
    @State private var showPaywall = false
    /// The result of "Restore purchases", shown here so it can't collide with an alert on the paywall.
    @State private var note: String?

    private var version: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
    }

    var body: some View {
        Form {
            Section("Subscription") {
                LabeledContent("Plan", value: entitlements.isPro ? "Pro" : "Free")
                if !entitlements.isPro {
                    Button("See Pro options") { showPaywall = true }
                }
                Button("Restore purchases") {
                    Task {
                        await entitlements.restore()
                        note = entitlements.message
                        entitlements.message = nil
                    }
                }
                .disabled(entitlements.buying)
                Button("Manage or cancel subscription") {
                    if let url = URL(string: "https://apps.apple.com/account/subscriptions") { openURL(url) }
                }
            }
            .listRowBackground(Theme.card)
            Section("About") {
                Link("Privacy Policy", destination: paywall.links.privacy)
                Link("Terms of Use", destination: paywall.links.terms)
                Link("Support", destination: paywall.links.support)
                LabeledContent("Version", value: version)
            }
            .listRowBackground(Theme.card)
        }
        .font(Theme.body(17))
        .foregroundStyle(Theme.ink)
        .tint(Theme.accent)
        .scrollContentBackground(.hidden)
        .background(Theme.background)
        .sheet(isPresented: $showPaywall) { PaywallView(config: paywall) }
        .alert(note ?? "", isPresented: .init(get: { note != nil }, set: { if !$0 { note = nil } })) {
            Button("OK", role: .cancel) {}
        }
    }
}
