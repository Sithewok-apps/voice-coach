import Foundation
import StoreKit

/// Plain-English wording for subscription lengths and prices.
/// Everything is read from the `Product`, so the text always matches what Apple will charge.
enum SubscriptionText {
    /// Splits a period into a count and a singular unit name. Apple often reports a week as 7 days.
    static func parts(_ period: Product.SubscriptionPeriod) -> (count: Int, unit: String) {
        let unit = period.unit
        if unit == .day {
            if period.value > 0, period.value % 7 == 0 { return (period.value / 7, "week") }
            return (period.value, "day")
        }
        if unit == .week { return (period.value, "week") }
        if unit == .month { return (period.value, "month") }
        if unit == .year { return (period.value, "year") }
        return (period.value, "period")
    }

    /// "per month", "every 3 months".
    static func cadence(_ period: Product.SubscriptionPeriod) -> String {
        let p = parts(period)
        return p.count == 1 ? "per \(p.unit)" : "every \(p.count) \(p.unit)s"
    }

    /// "every month", "every 3 months".
    static func every(_ period: Product.SubscriptionPeriod) -> String {
        let p = parts(period)
        return p.count == 1 ? "every \(p.unit)" : "every \(p.count) \(p.unit)s"
    }

    /// "$9.99 per month". For a product that is not an auto-renewable subscription, just the price.
    static func priceLine(_ product: Product) -> String {
        guard let subscription = product.subscription else { return product.displayPrice }
        return "\(product.displayPrice) \(cadence(subscription.subscriptionPeriod))"
    }

    /// "Renews every month until you cancel. Cancel anytime in Settings."
    static func renewalLine(_ product: Product) -> String {
        guard let subscription = product.subscription else { return "Renews until you cancel. Cancel anytime in Settings." }
        return "Renews \(every(subscription.subscriptionPeriod)) until you cancel. Cancel anytime in Settings."
    }
}
