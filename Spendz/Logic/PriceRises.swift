import Foundation

/// The active payments that cost more than when they were added, biggest rise first.
struct PriceRises {
    struct Item: Identifiable {
        let payment: Payment
        /// The oldest price kept.
        let firstPrice: PriceChange
        /// How much more the user pays a year than at the first price.
        let yearlyRise: Decimal

        var id: UUID { payment.id }
    }

    let items: [Item]

    var yearlyTotal: Decimal { items.reduce(0) { $0 + $1.yearlyRise } }

    init(payments: [Payment], on now: Date, calendar: Calendar = .current) {
        items = payments.active(on: now, calendar: calendar)
            .compactMap { payment in
                guard let first = payment.priceHistory.last else { return nil }
                // Yearly, so that a price that also changed frequency compares fairly.
                let before = PaymentTotals(amount: first.oldAmount, frequency: first.oldFrequency).yearlyCost
                let rise = PaymentTotals(amount: payment.amount, frequency: payment.frequency).yearlyCost - before
                guard rise > 0 else { return nil }
                // The old share isn't kept, so the rise is split the way the price is now.
                return Item(payment: payment, firstPrice: first, yearlyRise: rise * payment.ownCost / payment.amount)
            }
            .filter { $0.yearlyRise > 0 }
            .sorted { ($1.yearlyRise, $0.payment.name) < ($0.yearlyRise, $1.payment.name) }
    }
}
