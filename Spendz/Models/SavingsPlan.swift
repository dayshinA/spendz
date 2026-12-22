import Foundation

/// How the user plans a goal. They choose one side and the app works out the other.
enum SavingsPlan: Equatable {
    /// Reach the target by this day.
    case by(Date)
    /// Save this much each month.
    case monthly(Decimal)
}
