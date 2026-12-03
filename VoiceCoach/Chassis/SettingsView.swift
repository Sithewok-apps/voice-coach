import SwiftUI

/// Generic settings screen: the purchase and Restore, an optional section from the app, and the
/// legal and support links.
@MainActor
struct SettingsView: View {
    let paywall: PaywallConfig
    /// A section the app adds between the purchase and the links (for example, its stored data).
    var extra: AnyView? = nil

    @EnvironmentObject private var entitlements: Entitlements
    @State private var showPaywall = false
    /// The result of "Restore purchase", shown here so it can't collide with an alert on the paywall.
    @State private var note: String?

    private var version: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
    }

    var body: some View {
        Form {
            Section("Purchase") {
                LabeledContent("Status", value: entitlements.isPro ? "Everything unlocked" : "Free")
                if entitlements.isPro {
                    Text("One payment, yours forever. Nothing renews and there is nothing to cancel.")
                        .font(Theme.body(14, relativeTo: .footnote))
                        .foregroundStyle(Theme.soft)
                } else {
                    Button("Unlock everything") { showPaywall = true }
                }
                Button("Restore purchase") {
                    Task {
                        await entitlements.restore()
                        note = entitlements.message
                        entitlements.message = nil
                    }
                }
                .disabled(entitlements.buying)
            }
            .listRowBackground(Theme.card)
            if let extra { extra }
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
