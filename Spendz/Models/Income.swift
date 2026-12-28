import Foundation
import SwiftData

/// Money the user gets: regular, with a pay schedule, or one-off, with a date.
@Model
final class Income {
    var id: UUID = UUID()
    var updatedAt: Date = Date.now
    /// Only empty for an income saved before there could be several. `SpendzStore` names it.
    var name: String = ""
    /// One pay, not a month's. Before pay schedules every income was monthly, so the old values still hold.
    @Attribute(originalName: "monthlyAmount") var amount: Decimal = Decimal.zero
    /// Whether the amount is only what the user usually gets.
    var isUsualAmount: Bool = false
    /// The day a one-off income arrives. Nil for a regular one.
    var receivedOn: Date? = nil
    /// Whether the user has said if some of this one-off money goes towards a goal.
    var hasAnsweredSavingsOffer: Bool = false
    /// The regular income that left until payday follows. Read it through `mainPay`.
    var isMainPay: Bool = false
    /// The day of the month a monthly income arrives, from 1 to 31. Nil until the user sets it.
    var paydayOfMonth: Int? = nil
    /// Any one payday of an income paid in weeks. The others are counted from it. Nil until the user sets it.
    var knownPayday: Date? = nil
    /// The account it arrives in. Nil until the user picks one.
    var paidInto: Account? = nil
    /// Everyday spending from when there was one income. `SpendzStore` moves it to the profile.
    @Attribute(originalName: "everydaySpending") var oldEverydaySpending: Decimal? = nil

    private(set) var tagRaw: String = IncomeTag.work.rawValue
    private(set) var scheduleRaw: String = PaySchedule.monthly.rawValue

    var tag: IncomeTag {
        get { IncomeTag(rawValue: tagRaw) ?? .other }
        set { tagRaw = newValue.rawValue }
    }

    var schedule: PaySchedule {
        get { PaySchedule(rawValue: scheduleRaw) ?? .monthly }
        set { scheduleRaw = newValue.rawValue }
    }

    var isRegular: Bool { receivedOn == nil }

    /// Zero for one-off money, which never counts as monthly income.
    var monthlyAmount: Decimal { isRegular ? schedule.monthlyEquivalent(of: amount) : 0 }

    init(
        name: String = "",
        amount: Decimal,
        tag: IncomeTag = .work,
        schedule: PaySchedule = .monthly,
        paydayOfMonth: Int? = nil,
        knownPayday: Date? = nil,
        receivedOn: Date? = nil,
        isMainPay: Bool = false
    ) {
        self.name = name
        self.amount = amount
        self.paydayOfMonth = paydayOfMonth
        self.knownPayday = knownPayday
        self.receivedOn = receivedOn
        self.isMainPay = isMainPay
        self.tagRaw = tag.rawValue
        self.scheduleRaw = schedule.rawValue
    }
}
