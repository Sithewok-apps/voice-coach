import SwiftUI

/// Generic settings screen: the plan, restore, manage, an optional section from the app, and the
/// legal and support links.
@MainActor
struct SettingsView: View {
    let paywall: PaywallConfig
    /// A section the app adds between the plan and the links (for example, its stored data).
    var extra: AnyView? = nil

    @EnvironmentObject private var entitlements: Entitlements
    @Environment(\.openURL) private var openURL
    @State private var showPaywall = false
    /// The result of "Restore purchases", shown here so it can't collide with an alert on the paywall.
    @State private var note: String?

    private var version: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
    }

    private var catalog: ProductCatalog { entitlements.catalog }

    var body: some View {
        Form {
            Section("Plan") {
                LabeledContent("Plan", value: PlanText.name(entitlements.plan, catalog: catalog))
                planDetail
                if entitlements.plan != .lifetime {
                    Button(entitlements.isPro ? "See the other plans" : "See Pro options") { showPaywall = true }
                }
                Button("Restore purchases") {
                    Task {
                        await entitlements.restore()
                        note = entitlements.message
                        entitlements.message = nil
                    }
                }
                .disabled(entitlements.buying)
                if entitlements.subscriptionActive {
                    Button("Manage or cancel the \(catalog.subscriptionName) plan") {
                        if let url = URL(string: "https://apps.apple.com/account/subscriptions") { openURL(url) }
                    }
                }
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

    /// For a pass: when it ends. For lifetime with the subscription still running: a reminder to cancel it.
    @ViewBuilder
    private var planDetail: some View {
        switch entitlements.plan {
        case .pass(let until):
            LabeledContent("Ends", value: PlanText.date(until))
            Text("The pass ends by itself. It is not renewed and there is nothing to cancel.")
                .font(Theme.body(14, relativeTo: .footnote))
                .foregroundStyle(Theme.soft)
        case .lifetime:
            if entitlements.subscriptionActive {
                Text("You own Pro for good, and your \(catalog.subscriptionName) plan is still renewing. Cancel it below so you are not charged again.")
                    .font(Theme.body(14, relativeTo: .footnote))
                    .foregroundStyle(Theme.warning)
            }
        case .subscription:
            Text("Renews until you cancel.")
                .font(Theme.body(14, relativeTo: .footnote))
                .foregroundStyle(Theme.soft)
        case .free:
            EmptyView()
        }
    }
}
