import Foundation
import StoreKit

/// Plain-English wording for subscription lengths, prices and introductory offers.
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

    /// "3 days", "1 week", "2 months".
    static func length(_ period: Product.SubscriptionPeriod, times: Int = 1) -> String {
        let p = parts(period)
        let count = p.count * max(times, 1)
        return count == 1 ? "1 \(p.unit)" : "\(count) \(p.unit)s"
    }

    /// "per week", "every 3 months".
    static func cadence(_ period: Product.SubscriptionPeriod) -> String {
        let p = parts(period)
        return p.count == 1 ? "per \(p.unit)" : "every \(p.count) \(p.unit)s"
    }

    /// "$6.99 per week". For a product that is not a subscription, just the price.
    static func priceLine(_ product: Product) -> String {
        guard let subscription = product.subscription else { return product.displayPrice }
        return "\(product.displayPrice) \(cadence(subscription.subscriptionPeriod))"
    }

    /// True when the product's introductory offer is a free trial.
    static func hasFreeTrial(_ product: Product) -> Bool {
        guard let offer = product.subscription?.introductoryOffer else { return false }
        return offer.paymentMode == .freeTrial
    }

    /// Describes the introductory offer, or nil when the product has none.
    /// Only show this to customers who are eligible for the offer.
    static func introLine(_ product: Product) -> String? {
        guard let subscription = product.subscription, let offer = subscription.introductoryOffer else { return nil }
        let regular = priceLine(product)
        if offer.paymentMode == .freeTrial {
            let p = parts(offer.period)
            let count = p.count * max(offer.periodCount, 1)
            return "\(count)-\(p.unit) free trial, then \(regular)"
        }
        if offer.paymentMode == .payAsYouGo {
            return "\(offer.displayPrice) \(cadence(offer.period)) for \(length(offer.period, times: offer.periodCount)), then \(regular)"
        }
        if offer.paymentMode == .payUpFront {
            return "\(offer.displayPrice) for the first \(length(offer.period, times: offer.periodCount)), then \(regular)"
        }
        return nil
    }
}
