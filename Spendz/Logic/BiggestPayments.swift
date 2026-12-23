import Foundation

/// The active payments that cost the user the most over a year, highest first.
struct BiggestPayments {
    struct Item: Identifiable {
        let payment: Payment
        let yearlyCost: Decimal

        var id: UUID { payment.id }
    }

    let items: [Item]

    init(payments: [Payment], limit: Int = 5, on now: Date, calendar: Calendar = .current) {
        let all = payments.active(on: now, calendar: calendar)
            .map { payment in
                Item(
                    payment: payment,
                    yearlyCost: PaymentTotals(amount: payment.ownCost, frequency: payment.frequency).yearlyCost
                )
            }
            .sorted { ($1.yearlyCost, $0.payment.name) < ($0.yearlyCost, $1.payment.name) }
        items = Array(all.prefix(limit))
    }
}
