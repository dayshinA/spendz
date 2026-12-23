import Foundation

/// The number of active payments and what they cost together, whatever their frequencies.
struct PaymentTotals {
    let count: Int
    let yearlyCost: Decimal

    var monthlyCost: Decimal { yearlyCost / 12 }

    init(payments: [Payment], on now: Date, calendar: Calendar = .current) {
        let payments = payments.active(on: now, calendar: calendar)
        count = payments.count
        yearlyCost = payments.reduce(0) { $0 + $1.ownCost * $1.frequency.paymentsPerYear }
    }

    /// The cost of a single payment that may not be saved yet.
    init(amount: Decimal, frequency: PaymentFrequency) {
        count = 1
        yearlyCost = amount * frequency.paymentsPerYear
    }
}

private extension PaymentFrequency {
    /// Counts a year as 52 weeks.
    var paymentsPerYear: Decimal {
        switch self {
        case .weekly: 52
        case .fortnightly: 26
        case .monthly: 12
        case .quarterly: 4
        case .yearly: 1
        }
    }
}
