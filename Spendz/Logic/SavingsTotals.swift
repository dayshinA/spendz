import Foundation

/// What is saved towards every goal together.
struct SavingsTotals {
    let saved: Decimal
    let target: Decimal
    /// From 0 to 1. Extra money in one goal doesn't fill the gap in another.
    let share: Double

    init(goals: [SavingsGoal]) {
        saved = goals.reduce(0) { $0 + $1.saved }
        target = goals.reduce(0) { $0 + $1.target }
        let counted = goals.reduce(0) { $0 + min($1.saved, $1.target) }
        share = target > 0 ? min(max(NSDecimalNumber(decimal: counted / target).doubleValue, 0), 1) : 0
    }
}
