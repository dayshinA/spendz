import Foundation

extension PaySchedule {
    /// Nil for monthly pay, as months differ in length.
    var daysBetweenPaydays: Int? {
        switch self {
        case .weekly: 7
        case .fortnightly: 14
        case .fourWeekly: 28
        case .monthly: nil
        }
    }

    func monthlyEquivalent(of amount: Decimal) -> Decimal {
        amount * paydaysPerYear / 12
    }

    /// Counts a year as 52 weeks, as payments do.
    private var paydaysPerYear: Decimal {
        switch self {
        case .weekly: 52
        case .fortnightly: 26
        case .fourWeekly: 13
        case .monthly: 12
        }
    }
}
