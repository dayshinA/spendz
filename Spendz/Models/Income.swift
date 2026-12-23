import Foundation
import SwiftData

/// What the user takes home each time they are paid. The app keeps at most one.
@Model
final class Income {
    var id: UUID = UUID()
    var updatedAt: Date = Date.now
    /// One pay, not a month's. Before pay schedules every income was monthly, so the old values still hold.
    @Attribute(originalName: "monthlyAmount") var amount: Decimal = Decimal.zero
    /// The day of the month a monthly income arrives, from 1 to 31. Nil until the user sets it.
    var paydayOfMonth: Int? = nil
    /// Any one payday of an income paid in weeks. The others are counted from it. Nil until the user sets it.
    var knownPayday: Date? = nil
    /// A month's food, travel and going out. Nil until the user sets it.
    var everydaySpending: Decimal? = nil

    private(set) var scheduleRaw: String = PaySchedule.monthly.rawValue

    var schedule: PaySchedule {
        get { PaySchedule(rawValue: scheduleRaw) ?? .monthly }
        set { scheduleRaw = newValue.rawValue }
    }

    var monthlyAmount: Decimal { schedule.monthlyEquivalent(of: amount) }

    init(
        amount: Decimal,
        schedule: PaySchedule = .monthly,
        paydayOfMonth: Int? = nil,
        knownPayday: Date? = nil,
        everydaySpending: Decimal? = nil
    ) {
        self.amount = amount
        self.paydayOfMonth = paydayOfMonth
        self.knownPayday = knownPayday
        self.everydaySpending = everydaySpending
        self.scheduleRaw = schedule.rawValue
    }
}
