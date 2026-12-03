import StoreKit
import SwiftUI

/// The links every paywall and settings screen needs.
struct LegalLinks {
    let privacy: URL
    let terms: URL
    let support: URL
}

/// What an app supplies to show the paywall: a headline, a few honest lines on what the purchase
/// opens, and its legal links.
struct PaywallConfig {
    let title: String
    let benefits: [String]
    let links: LegalLinks
}

/// Generic paywall for one purchase: what you get, the price as the App Store states it, the buy
/// button, Restore and the legal links. It closes by itself once the purchase is owned.
@MainActor
struct PaywallView: View {
    let config: PaywallConfig

    @EnvironmentObject private var entitlements: Entitlements
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme

    private var palette: Palette { Theme.palette(for: colorScheme) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    Text("One price · no subscription").capsLabel(tracking: 3)
                    Text(config.title)
                        .displayFont(.largeTitle)
                        .foregroundStyle(palette.text)
                        .accessibilityAddTraits(.isHeader)
                    benefits
                    offer
                    Button("Restore purchase") { Task { await entitlements.restore() } }
                        .buttonStyle(.voiceQuiet)
                        .disabled(entitlements.buying)
                    legal
                }
                .padding(20)
            }
            .pageBackground()
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(entitlements.isPro ? "Close" : "Not now") { dismiss() }
                }
            }
            .task { await entitlements.loadProduct() }
            // Closes once a purchase or a restore unlocks the app. Clearing the message means no
            // stale alert shows up over the next screen.
            .onChange(of: entitlements.isPro) {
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

    /// The price and the buy button; or a calm wait while the price loads; or, once owned, a thank-you.
    @ViewBuilder
    private var offer: some View {
        if entitlements.isPro {
            Text("You own this. Everything is unlocked.")
                .font(Theme.body(17, semibold: true))
                .foregroundStyle(palette.text)
                .themeCard(selected: true)
        } else if let product = entitlements.product {
            priceCard(product)
            buyButton(product)
        } else {
            waiting
        }
    }

    /// The price in wide lettering with the terms under it, and a red "pay once" stamp.
    private func priceCard(_ product: Product) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top) {
                Text(product.displayName).capsLabel(bold: true, color: palette.text)
                Spacer(minLength: 8)
                Text("Pay once")
                    .capsLabel(size: 11, tracking: 2, bold: true, color: palette.redText)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .overlay(Rectangle().strokeBorder(palette.redText, lineWidth: 2))
                    .rotationEffect(.degrees(-5))
                    .accessibilityHidden(true)
            }
            Text(product.displayPrice)
                .font(Theme.display(44, relativeTo: .largeTitle))
                .foregroundStyle(palette.text)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .accessibilityHidden(true)
            Text("\(product.displayPrice) once. Yours forever. No subscription.")
                .font(Theme.body(17, semibold: true))
                .foregroundStyle(palette.text)
                .fixedSize(horizontal: false, vertical: true)
            if product.isFamilyShareable {
                Text("Works with Family Sharing: one purchase covers your family group.")
                    .font(Theme.body(15, relativeTo: .subheadline))
                    .foregroundStyle(palette.soft)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .themeCard(selected: true)
    }

    private func buyButton(_ product: Product) -> some View {
        Button {
            Task { await entitlements.buy() }
        } label: {
            if entitlements.buying {
                ProgressView().tint(palette.onAccent)
            } else {
                Text("Unlock for \(product.displayPrice)")
            }
        }
        .buttonStyle(.voicePrimary)
        .disabled(entitlements.buying)
    }

    /// Shown until the App Store has sent the price. Nothing can be bought without it.
    private var waiting: some View {
        VStack(alignment: .leading, spacing: 12) {
            if entitlements.loading {
                HStack(spacing: 10) {
                    ProgressView().tint(palette.accent)
                    Text("Fetching the price from the App Store…")
                }
            } else {
                Text("The price hasn't arrived from the App Store yet. Check your connection and try again. Everything that is free keeps working in the meantime.")
                    .fixedSize(horizontal: false, vertical: true)
                Button("Try again") { Task { await entitlements.loadProduct() } }
                    .buttonStyle(.voiceQuiet)
            }
        }
        .font(Theme.body(17))
        .foregroundStyle(palette.soft)
        .themeCard()
    }

    /// The small print and the two legal links. Kept at full contrast so it is easy to read.
    private var legal: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Payment is charged to your Apple Account when you confirm. It is a single payment: nothing renews and there is nothing to cancel. Restore brings the purchase back on any iPhone signed in to the same Apple Account.")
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
