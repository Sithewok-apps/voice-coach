import StoreKit
import SwiftUI

/// The links every subscription screen and settings screen needs.
struct LegalLinks {
    let privacy: URL
    let terms: URL
    let support: URL
}

/// What an app supplies to show the paywall: a headline, a few honest benefit lines and its legal links.
struct PaywallConfig {
    let title: String
    let benefits: [String]
    let links: LegalLinks
}

/// Generic subscription paywall. Names, prices, lengths and trial text all come from the App Store products.
@MainActor
struct PaywallView: View {
    let config: PaywallConfig

    @EnvironmentObject private var entitlements: Entitlements
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme
    @State private var selectedID: String?

    private var palette: Palette { Theme.palette(for: colorScheme) }

    private var selected: Product? {
        entitlements.products.first { $0.id == selectedID } ?? entitlements.products.first
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Text("Subscription").capsLabel(tracking: 4)
                    Text(config.title)
                        .displayFont(.largeTitle)
                        .foregroundStyle(palette.text)
                        .accessibilityAddTraits(.isHeader)
                    VStack(alignment: .leading, spacing: 0) {
                        ForEach(config.benefits, id: \.self) { line in
                            Rule(color: palette.hairline, thickness: 1)
                            HStack(alignment: .firstTextBaseline, spacing: 12) {
                                Rectangle()
                                    .fill(palette.accent)
                                    .frame(width: 8, height: 8)
                                    .accessibilityHidden(true)
                                Text(line)
                                    .font(Theme.body(17))
                                    .foregroundStyle(palette.text)
                            }
                            .padding(.vertical, 11)
                        }
                        Rule(color: palette.hairline, thickness: 1)
                    }
                    if entitlements.products.isEmpty {
                        unavailable
                    } else {
                        ForEach(entitlements.products, id: \.id) { product in
                            productCard(product)
                        }
                        if let product = selected { buyButton(product) }
                    }
                    Button("Restore purchases") { Task { await entitlements.restore() } }
                        .buttonStyle(.voiceQuiet)
                        .disabled(entitlements.buying)
                    legal
                }
                .padding(20)
            }
            .pageBackground()
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Not now") { dismiss() } }
            }
            .task { await entitlements.loadProducts() }
            // `initial: true` so someone who already subscribes never sees a Subscribe button, and
            // clearing the message means no stale alert shows up over the next screen.
            .onChange(of: entitlements.isPro, initial: true) {
                if entitlements.isPro {
                    entitlements.message = nil
                    dismiss()
                }
            }
            .alert(entitlements.message ?? "", isPresented: .init(get: { entitlements.message != nil }, set: { if !$0 { entitlements.message = nil } })) {
                Button("OK", role: .cancel) {}
            }
        }
    }

    private func offerLine(_ product: Product) -> String? {
        entitlements.introEligible.contains(product.id) ? SubscriptionText.introLine(product) : nil
    }

    private func productCard(_ product: Product) -> some View {
        let isSelected = product.id == selected?.id
        return Button {
            selectedID = product.id
        } label: {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(product.displayName)
                        .font(Theme.display(15, relativeTo: .headline))
                        .foregroundStyle(palette.text)
                    Text(SubscriptionText.priceLine(product))
                        .font(Theme.body(17))
                        .foregroundStyle(palette.text)
                    if let offer = offerLine(product) {
                        Text(offer)
                            .font(Theme.body(15, relativeTo: .subheadline))
                            .foregroundStyle(palette.soft)
                    }
                }
                Spacer()
                Rectangle()
                    .fill(isSelected ? palette.accent : Color.clear)
                    .frame(width: 18, height: 18)
                    .overlay(Rectangle().strokeBorder(isSelected ? palette.accent : palette.muted, lineWidth: 2))
                    .accessibilityHidden(true)
            }
            .themeCard(selected: isSelected)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func buyButton(_ product: Product) -> some View {
        let trial = entitlements.introEligible.contains(product.id) && SubscriptionText.hasFreeTrial(product)
        return VStack(spacing: 10) {
            Button {
                Task { await entitlements.buy(product) }
            } label: {
                if entitlements.buying {
                    ProgressView().tint(palette.onAccent)
                } else {
                    Text(trial ? "Start free trial" : "Subscribe")
                }
            }
            .buttonStyle(.voicePrimary)
            .disabled(entitlements.buying)
            Text("\(offerLine(product) ?? SubscriptionText.priceLine(product)). Renews automatically. Cancel anytime.")
                .font(Theme.body(14, relativeTo: .footnote))
                .foregroundStyle(palette.text)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
        }
    }

    private var unavailable: some View {
        VStack(alignment: .leading, spacing: 10) {
            if entitlements.loading {
                HStack(spacing: 10) {
                    ProgressView().tint(palette.accent)
                    Text("Loading subscription options…")
                }
            } else {
                Text("Subscription options aren't available right now. Check your connection and try again.")
                Button("Try again") { Task { await entitlements.loadProducts() } }
                    .buttonStyle(.voiceQuiet)
            }
        }
        .font(Theme.body(17))
        .foregroundStyle(palette.soft)
    }

    /// The subscription small print and the two legal links. Kept at full contrast so it is easy to read.
    private var legal: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Payment is charged to your Apple Account when you confirm. If you start with a free trial, you are charged when the trial ends unless you cancel at least 24 hours before. The subscription then renews automatically at the price shown, for the same length each time, until you cancel. Cancel anytime in the Settings app: tap your name, then Subscriptions.")
                .font(Theme.body(14, relativeTo: .footnote))
                .lineSpacing(2)
                .foregroundStyle(palette.text)
            HStack(spacing: 24) {
                Link("Terms of Use", destination: config.links.terms)
                Link("Privacy Policy", destination: config.links.privacy)
            }
            .font(Theme.body(14, relativeTo: .footnote, semibold: true))
            .underline()
            .tint(palette.text)
        }
    }
}
