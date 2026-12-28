import Foundation
import SwiftData

/// A bank account or card that payments leave from.
@Model
final class Account {
    var id: UUID = UUID()
    var updatedAt: Date = Date.now
    var name: String = ""
    /// What the user last typed or confirmed. Nil until they do. Today's figure comes from `BalanceEstimate`.
    private(set) var balance: Decimal? = nil
    private(set) var balanceUpdatedOn: Date? = nil
    /// Whether the balance already had that day's payments taken off.
    private(set) var balanceIsAfterPayments: Bool = false
    /// Deleting an account keeps its payments, with no account chosen.
    @Relationship(deleteRule: .nullify, inverse: \Payment.paidFrom)
    private(set) var payments: [Payment] = []
    @Relationship(deleteRule: .nullify, inverse: \Income.paidInto)
    private(set) var incomes: [Income] = []
    /// The profile whose everyday spending leaves from here.
    @Relationship(deleteRule: .nullify, inverse: \Profile.everydaySpendingFrom)
    private(set) var spenders: [Profile] = []

    private(set) var kindRaw: String = AccountKind.current.rawValue

    var kind: AccountKind {
        get { AccountKind(rawValue: kindRaw) ?? .current }
        set {
            kindRaw = newValue.rawValue
            if newValue == .card { removeBalance() }
        }
    }

    init(name: String, kind: AccountKind = .current) {
        self.name = name
        self.kindRaw = kind.rawValue
    }

    /// Replaces the old balance, so the estimate starts again from this one.
    func setBalance(_ newBalance: Decimal, on date: Date = .now, isAfterPayments: Bool) {
        balance = newBalance
        balanceUpdatedOn = date
        balanceIsAfterPayments = isAfterPayments
    }

    func removeBalance() {
        balance = nil
        balanceUpdatedOn = nil
        balanceIsAfterPayments = false
    }
}
