import Foundation
import StoreKit

/// Generic purchase state for an app with one "Pro" level sold three ways (StoreKit 2): a pass that
/// ends by itself (non-renewing subscription), an auto-renewable subscription and a lifetime purchase.
/// If the products can't be loaded (not set up yet, or no network), the app simply stays free.
@MainActor
final class Entitlements: ObservableObject {
    let catalog: ProductCatalog

    /// Products in the catalog's order. Empty until loaded.
    @Published private(set) var products: [Product] = []
    @Published private(set) var plan: ProPlan = .free
    /// True while the auto-renewable subscription is running, even when a lifetime purchase is also
    /// owned, so the app can remind the customer to cancel what they no longer need.
    @Published private(set) var subscriptionActive = false
    /// When the most recent pass ends or ended. Nil when no pass was ever bought.
    @Published private(set) var latestPassEnd: Date?
    /// True while the first product fetch is still trying.
    @Published private(set) var loading = false
    /// True while a purchase is in progress, so a second tap can't start another one.
    @Published private(set) var buying = false
    @Published var message: String?

    private var updates: Task<Void, Never>?
    /// Wakes up when the running pass ends, so Pro stops while the app is open.
    private var expiry: Task<Void, Never>?

    var isPro: Bool { plan.isPro }

    init(catalog: ProductCatalog) {
        self.catalog = catalog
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

    deinit {
        updates?.cancel()
        expiry?.cancel()
    }

    /// Fetches the products, trying a few times: one failed fetch (say, no signal at launch)
    /// shouldn't hide the plans for the whole session.
    func loadProducts() async {
        guard !loading, products.isEmpty else { return }
        loading = true
        defer { loading = false }
        let ids = catalog.ids
        for wait: UInt64 in [0, 3, 15] {
            if wait > 0 { try? await Task.sleep(nanoseconds: wait * 1_000_000_000) }
            guard let found = try? await Product.products(for: ids), !found.isEmpty else { continue }
            products = found.sorted { catalog.order(of: $0.id) < catalog.order(of: $1.id) }
            return
        }
    }

    /// Re-reads what the customer owns and works out the plan.
    /// - Lifetime and the running subscription come from `Transaction.currentEntitlements`
    ///   (expired and refunded subscriptions are not in it).
    /// - A pass is a non-renewing subscription. The App Store keeps its transactions but does not end
    ///   it, so each pass counts from its purchase date for `catalog.passDays` days. Refunded passes
    ///   are ignored, and with several passes the latest end wins.
    func refresh() async {
        var lifetime = false
        var subscribed = false
        var passEnd: Date?
        for await result in Transaction.currentEntitlements {
            guard case .verified(let transaction) = result, transaction.revocationDate == nil else { continue }
            if transaction.productID == catalog.lifetime { lifetime = true }
            if transaction.productID == catalog.subscription { subscribed = true }
            if transaction.productID == catalog.pass {
                passEnd = later(passEnd, catalog.passEnd(purchased: transaction.purchaseDate))
            }
        }
        for await result in Transaction.all {
            guard case .verified(let transaction) = result,
                  transaction.productID == catalog.pass,
                  transaction.revocationDate == nil else { continue }
            passEnd = later(passEnd, catalog.passEnd(purchased: transaction.purchaseDate))
        }

        let now = Date()
        var runningPass: Date?
        if let passEnd, passEnd > now { runningPass = passEnd }
        let newPlan: ProPlan
        if lifetime {
            newPlan = .lifetime
        } else if subscribed {
            newPlan = .subscription
        } else if let runningPass {
            newPlan = .pass(until: runningPass)
        } else {
            newPlan = .free
        }
        if plan != newPlan { plan = newPlan }
        if subscriptionActive != subscribed { subscriptionActive = subscribed }
        if latestPassEnd != passEnd { latestPassEnd = passEnd }
        scheduleExpiry(runningPass)
    }

    private func later(_ first: Date?, _ second: Date) -> Date {
        guard let first else { return second }
        return max(first, second)
    }

    /// Checks again just after the running pass ends. (The app also checks whenever it becomes active.)
    private func scheduleExpiry(_ end: Date?) {
        expiry?.cancel()
        expiry = nil
        guard let end else { return }
        let seconds = min(max(end.timeIntervalSinceNow, 0) + 1, 40 * 86_400)
        expiry = Task { [weak self] in
            try? await Task.sleep(nanoseconds: UInt64(seconds * 1_000_000_000))
            guard !Task.isCancelled else { return }
            await self?.refresh()
        }
    }

    /// Whether a plan is on offer right now. The pass is not sold while a pass is running or another
    /// plan is owned; the subscription is not sold twice; lifetime is sold until it is owned.
    func canBuy(_ kind: PlanKind) -> Bool {
        switch kind {
        case .pass: return plan == .free && !subscriptionActive
        case .subscription: return plan != .lifetime && !subscriptionActive
        case .lifetime: return plan != .lifetime
        }
    }

    /// The loaded products the customer can buy right now, in the catalog's order.
    var offers: [Product] {
        products.filter { product in
            guard let kind = catalog.kind(of: product.id) else { return false }
            return canBuy(kind)
        }
    }

    func buy(_ product: Product) async {
        guard !buying else { return }
        buying = true
        defer { buying = false }
        // The plan may have changed since the paywall was drawn (say, a purchase on another device).
        await refresh()
        guard let kind = catalog.kind(of: product.id), canBuy(kind) else {
            message = "You already have this plan, or one that covers it."
            return
        }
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

    /// Asks the App Store for this Apple Account's purchases again. Works for all three kinds: the
    /// lifetime purchase, the subscription, and a pass that has not ended yet.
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
        if let status = PlanText.status(plan, catalog: catalog) {
            message = "Restored. \(status)"
        } else if let ended = latestPassEnd {
            message = "Your last \(catalog.passDays)-day pass ended on \(PlanText.date(ended)). No other purchase was found for this Apple Account."
        } else {
            message = "No purchase was found for this Apple Account."
        }
    }
}
