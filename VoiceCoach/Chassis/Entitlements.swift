import Foundation
import StoreKit

/// Generic subscription state for an app with one "Pro" level (StoreKit 2, auto-renewable subscriptions).
/// The app passes in its product IDs; owning any of them means `isPro`.
/// If the products can't be loaded (not set up yet, or no network), the app simply stays free.
@MainActor
final class Entitlements: ObservableObject {
    let productIDs: [String]

    /// Products sorted from cheapest to dearest. Empty until loaded.
    @Published private(set) var products: [Product] = []
    /// Product IDs whose introductory offer (for example a free trial) this customer can still use.
    @Published private(set) var introEligible: Set<String> = []
    @Published private(set) var isPro = false
    /// True while the first product fetch is still trying.
    @Published private(set) var loading = false
    /// True while a purchase is in progress, so a second tap can't start another one.
    @Published private(set) var buying = false
    @Published var message: String?

    private var updates: Task<Void, Never>?

    init(productIDs: [String]) {
        self.productIDs = productIDs
        updates = Task { [weak self] in
            for await result in Transaction.updates {
                if case .verified(let transaction) = result { await transaction.finish() }
                await self?.refresh()
            }
        }
        Task { [weak self] in
            await self?.refresh()
            await self?.loadProducts()
        }
    }

    deinit { updates?.cancel() }

    /// Fetches the products, trying a few times: one failed fetch (say, no signal at launch)
    /// shouldn't hide the subscription for the whole session.
    func loadProducts() async {
        guard !loading, products.isEmpty else { return }
        loading = true
        defer { loading = false }
        for wait: UInt64 in [0, 3, 15] {
            if wait > 0 { try? await Task.sleep(nanoseconds: wait * 1_000_000_000) }
            guard let found = try? await Product.products(for: productIDs), !found.isEmpty else { continue }
            var eligible: Set<String> = []
            for product in found {
                if let subscription = product.subscription, await subscription.isEligibleForIntroOffer {
                    eligible.insert(product.id)
                }
            }
            products = found.sorted { $0.price < $1.price }
            introEligible = eligible
            return
        }
    }

    /// Re-reads what the customer owns. Expired and refunded subscriptions are not in `currentEntitlements`.
    func refresh() async {
        var owned = false
        for await result in Transaction.currentEntitlements {
            if case .verified(let transaction) = result,
               productIDs.contains(transaction.productID),
               transaction.revocationDate == nil {
                owned = true
            }
        }
        isPro = owned
    }

    func buy(_ product: Product) async {
        guard !buying else { return }
        buying = true
        defer { buying = false }
        do {
            switch try await product.purchase() {
            case .success(let result):
                if case .verified(let transaction) = result {
                    await transaction.finish()
                } else {
                    message = "We couldn't confirm the purchase. Tap Restore purchases."
                }
                await refresh()
            case .pending:
                message = "Your purchase is waiting for approval. Pro will unlock once it's approved."
            case .userCancelled:
                break
            @unknown default:
                break
            }
        } catch {
            message = error.localizedDescription
        }
    }

    func restore() async {
        guard !buying else { return }
        buying = true
        defer { buying = false }
        do {
            try await AppStore.sync()
        } catch {
            message = error.localizedDescription
            return
        }
        await refresh()
        message = isPro ? "Your subscription is restored." : "No active subscription was found for this Apple Account."
    }
}
