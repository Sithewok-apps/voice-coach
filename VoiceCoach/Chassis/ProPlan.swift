import Foundation
import StoreKit

/// The three ways an app can sell its one "Pro" level.
enum PlanKind: Equatable {
    /// A non-renewing subscription: Pro for a fixed number of days from purchase, then it ends by itself.
    case pass
    /// An auto-renewable subscription.
    case subscription
    /// A non-consumable, bought once.
    case lifetime
}

/// The product IDs an app sells, one of each kind. Listed in the order the paywall shows them.
struct ProductCatalog {
    let pass: String
    /// How long a pass lasts, counted from its purchase date.
    let passDays: Int
    let subscription: String
    /// How the subscription is named in plain words, for example "monthly".
    let subscriptionName: String
    let lifetime: String

    var ids: [String] { [pass, subscription, lifetime] }

    func kind(of productID: String) -> PlanKind? {
        if productID == pass { return .pass }
        if productID == subscription { return .subscription }
        if productID == lifetime { return .lifetime }
        return nil
    }

    /// Place in the paywall: pass, subscription, lifetime. Unknown IDs go last.
    func order(of productID: String) -> Int {
        ids.firstIndex(of: productID) ?? ids.count
    }

    /// When a pass bought at `purchased` stops giving Pro. The App Store does not track this for
    /// non-renewing subscriptions, so the app works it out.
    func passEnd(purchased: Date) -> Date {
        purchased.addingTimeInterval(Double(passDays) * 86_400)
    }
}

/// What the customer has right now. When more than one applies, the longest-lasting one is reported.
enum ProPlan: Equatable {
    case free
    case pass(until: Date)
    case subscription
    case lifetime

    var isPro: Bool { self != .free }
}

/// Plain wording for each plan. Prices and lengths come from the `Product` and the catalog.
enum PlanText {
    /// The one-line terms under a plan's price.
    static func terms(_ kind: PlanKind, product: Product, catalog: ProductCatalog) -> String {
        switch kind {
        case .pass: return "\(catalog.passDays) days. Ends automatically. No renewal."
        case .subscription: return SubscriptionText.renewalLine(product)
        case .lifetime: return "One payment. Yours forever."
        }
    }

    /// The lettering on the buy button.
    static func action(_ kind: PlanKind, product: Product, catalog: ProductCatalog) -> String {
        switch kind {
        case .pass: return "Get \(catalog.passDays) days for \(product.displayPrice)"
        case .subscription: return "Subscribe for \(SubscriptionText.priceLine(product))"
        case .lifetime: return "Buy once for \(product.displayPrice)"
        }
    }

    /// "Free", "Pro: 7-day pass", "Pro: monthly", "Pro: lifetime".
    static func name(_ plan: ProPlan, catalog: ProductCatalog) -> String {
        switch plan {
        case .free: return "Free"
        case .pass: return "Pro: \(catalog.passDays)-day pass"
        case .subscription: return "Pro: \(catalog.subscriptionName)"
        case .lifetime: return "Pro: lifetime"
        }
    }

    /// One sentence on what the customer has, for the paywall and Settings. Nil on the free plan.
    static func status(_ plan: ProPlan, catalog: ProductCatalog) -> String? {
        switch plan {
        case .free: return nil
        case .pass(let until): return "Your \(catalog.passDays)-day pass ends on \(date(until)). It ends by itself and is not renewed."
        case .subscription: return "Your \(catalog.subscriptionName) plan is active. It renews until you cancel."
        case .lifetime: return "You own Pro. One payment, yours forever."
        }
    }

    /// "9 Dec 2026 at 14:05", in the phone's own format.
    static func date(_ date: Date) -> String {
        date.formatted(date: .abbreviated, time: .shortened)
    }
}
