import Foundation

/// The number of payments and what they cost together, whatever their frequencies.
struct PaymentTotals {
    let count: Int
    let yearlyCost: Decimal

    var monthlyCost: Decimal { yearlyCost / 12 }

    init(payments: [Payment]) {
        count = payments.count
        yearlyCost = payments.reduce(0) { $0 + $1.amount * $1.frequency.paymentsPerYear }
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
