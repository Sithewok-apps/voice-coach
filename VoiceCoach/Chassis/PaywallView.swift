import StoreKit
import SwiftUI

/// The links every paywall and settings screen needs.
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

/// Generic paywall for three plans: a pass that ends by itself, a subscription and a lifetime purchase.
/// Names and prices come from the App Store products; the terms under each are spelled out in full.
@MainActor
struct PaywallView: View {
    let config: PaywallConfig

    @EnvironmentObject private var entitlements: Entitlements
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme
    @State private var selectedID: String?

    private var palette: Palette { Theme.palette(for: colorScheme) }
    private var catalog: ProductCatalog { entitlements.catalog }

    /// The chosen plan. Until the customer picks one, the lifetime purchase when it is on offer.
    private var selected: Product? {
        let offers = entitlements.offers
        if let picked = offers.first(where: { $0.id == selectedID }) { return picked }
        return offers.first(where: { $0.id == catalog.lifetime }) ?? offers.first
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Text("Three ways to get Pro").capsLabel(tracking: 3)
                    Text(config.title)
                        .displayFont(.largeTitle)
                        .foregroundStyle(palette.text)
                        .accessibilityAddTraits(.isHeader)
                    benefits
                    if let status = PlanText.status(entitlements.plan, catalog: catalog) {
                        Text(status)
                            .font(Theme.body(16, relativeTo: .callout, semibold: true))
                            .foregroundStyle(palette.text)
                            .themeCard()
                    }
                    plans
                    Button("Restore purchases") { Task { await entitlements.restore() } }
                        .buttonStyle(.voiceQuiet)
                        .disabled(entitlements.buying)
                    legal
                }
                .padding(20)
            }
            .pageBackground()
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(entitlements.isPro ? "Close" : "Not now") { dismiss() } }
            }
            .task { await entitlements.loadProducts() }
            // Closes once a purchase or a restore changes the plan. Clearing the message means no
            // stale alert shows up over the next screen.
            .onChange(of: entitlements.plan) {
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

    private var benefits: some View {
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
    }

    /// The plans on offer and the buy button, or why there are none.
    @ViewBuilder
    private var plans: some View {
        if entitlements.plan == .lifetime {
            EmptyView()
        } else if entitlements.products.isEmpty {
            unavailable
        } else {
            ForEach(entitlements.offers, id: \.id) { product in
                productCard(product)
            }
            if let product = selected { buyButton(product) }
        }
    }

    private func terms(_ product: Product) -> String {
        guard let kind = catalog.kind(of: product.id) else { return "" }
        return PlanText.terms(kind, product: product, catalog: catalog)
    }

    private func productCard(_ product: Product) -> some View {
        let isSelected = product.id == selected?.id
        let highlighted = product.id == catalog.lifetime
        return Button {
            selectedID = product.id
        } label: {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 5) {
                    if highlighted {
                        Text("Yours forever")
                            .capsLabel(size: 10, tracking: 2, bold: true, color: palette.onAccent)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 3)
                            .background(palette.accent)
                    }
                    Text(product.displayName)
                        .font(Theme.display(15, relativeTo: .headline))
                        .foregroundStyle(palette.text)
                    Text(SubscriptionText.priceLine(product))
                        .font(Theme.body(17, semibold: true))
                        .foregroundStyle(palette.text)
                    Text(terms(product))
                        .font(Theme.body(15, relativeTo: .subheadline))
                        .foregroundStyle(palette.soft)
                        .fixedSize(horizontal: false, vertical: true)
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
        let label: String = catalog.kind(of: product.id).map { PlanText.action($0, product: product, catalog: catalog) } ?? product.displayPrice
        return VStack(spacing: 10) {
            Button {
                Task { await entitlements.buy(product) }
            } label: {
                if entitlements.buying {
                    ProgressView().tint(palette.onAccent)
                } else {
                    Text(label)
                }
            }
            .buttonStyle(.voicePrimary)
            .disabled(entitlements.buying)
            Text(terms(product))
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
                    Text("Loading the plans…")
                }
            } else {
                Text("The plans aren't available right now. Check your connection and try again.")
                Button("Try again") { Task { await entitlements.loadProducts() } }
                    .buttonStyle(.voiceQuiet)
            }
        }
        .font(Theme.body(17))
        .foregroundStyle(palette.soft)
    }

    /// The small print and the two legal links. Kept at full contrast so it is easy to read.
    private var legal: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Payment is charged to your Apple Account when you confirm. The \(catalog.passDays)-day pass ends by itself and is never renewed. The \(catalog.subscriptionName) plan renews automatically at the price shown, for the same length each time, until you cancel at least 24 hours before the end of the current period. Cancel anytime in the Settings app: tap your name, then Subscriptions. Lifetime is a single payment with nothing to cancel. If you buy lifetime while the \(catalog.subscriptionName) plan is running, cancel that plan yourself; it does not stop by itself.")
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
