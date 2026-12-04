import Foundation
import StoreKit

/// Generic purchase state for an app with one price: a single non-consumable that unlocks
/// everything, bought once and kept for good (StoreKit 2). Nothing renews and nothing expires.
/// If the product can't be loaded (not set up yet, or no network), the app simply stays free.
@MainActor
final class Entitlements: ObservableObject {
    /// The one product, a non-consumable.
    let productID: String

    /// The product as the App Store describes it (name and price). Nil until it has loaded.
    @Published private(set) var product: Product?
    /// True when the purchase is owned: bought on this Apple Account, or shared with it through
    /// Family Sharing when that is turned on for the product.
    @Published private(set) var isPro = false
    /// True while the product fetch is still trying.
    @Published private(set) var loading = false
    /// True while a purchase or a restore is in progress, so a second tap can't start another one.
    @Published private(set) var buying = false
    @Published var message: String?

    private var updates: Task<Void, Never>?

    init(productID: String) {
        self.productID = productID
        // Purchases made elsewhere, approvals of "Ask to Buy", refunds and Family Sharing changes.
        updates = Task { [weak self] in
            for await result in Transaction.updates {
                if case .verified(let transaction) = result { await transaction.finish() }
                await self?.refresh()
            }
        }
        Task { [weak self] in
            await self?.refresh()
            await self?.loadProduct()
        }
    }

    deinit {
        updates?.cancel()
    }

    /// Fetches the product, trying a few times: one failed fetch (say, no signal at launch)
    /// shouldn't hide the price for the whole session.
    func loadProduct() async {
        guard !loading, product == nil else { return }
        loading = true
        defer { loading = false }
        let wanted = productID
        for wait: UInt64 in [0, 3, 15] {
            if wait > 0 { try? await Task.sleep(nanoseconds: wait * 1_000_000_000) }
            guard let found = try? await Product.products(for: [wanted]),
                  let match = found.first(where: { $0.id == wanted }) else { continue }
            product = match
            return
        }
    }

    /// Re-reads what the customer owns. `Transaction.currentEntitlements` lists a non-consumable
    /// for as long as it is owned, including one shared through Family Sharing; a refunded or
    /// revoked purchase is not counted.
    func refresh() async {
        var owned = false
        for await result in Transaction.currentEntitlements {
            guard case .verified(let transaction) = result,
                  transaction.productID == productID,
                  transaction.revocationDate == nil else { continue }
            owned = true
        }
        #if UNLOCK_ALL
        // Owner's sideloaded test builds only (the "Unsigned IPA" workflow sets this flag):
        // there is no App Store purchase to make there, so everything is unlocked.
        // TestFlight and App Store builds never set it.
        owned = true
        #endif
        if isPro != owned { isPro = owned }
    }

    func buy() async {
        guard !buying else { return }
        buying = true
        defer { buying = false }
        // It may have been bought since the page was drawn (say, on another device).
        await refresh()
        guard !isPro else {
            message = "You already own this. Everything is unlocked."
            return
        }
        guard let product else {
            message = "The App Store hasn't sent the price yet. Try again in a moment."
            return
        }
        do {
            switch try await product.purchase() {
            case .success(let result):
                if case .verified(let transaction) = result {
                    await transaction.finish()
                } else {
                    message = "We couldn't confirm the purchase. Tap Restore purchase."
                }
                await refresh()
            case .pending:
                message = "Your purchase is waiting for approval. Everything unlocks once it's approved."
            case .userCancelled:
                break
            @unknown default:
                break
            }
        } catch {
            message = error.localizedDescription
        }
    }

    /// Asks the App Store for this Apple Account's purchases again, then says what was found.
    func restore() async {
        guard !buying else { return }
        buying = true
        defer { buying = false }
        do {
            try await AppStore.sync()
        } catch StoreKitError.userCancelled {
            return
        } catch {
            message = error.localizedDescription
            return
        }
        await refresh()
        message = isPro
            ? "Restored. Everything is unlocked."
            : "No purchase was found for this Apple Account or its Family Sharing group."
    }
}
