import Foundation

/// The monthly cost split into essentials, subscriptions and the rest. Parts without active payments are left out.
struct SpendingSplit {
    enum Part: CaseIterable {
        case essentials, subscriptions, other

        var title: LocalizedStringResource {
            switch self {
            case .essentials: "Essentials"
            case .subscriptions: "Subscriptions"
            case .other: "Everything else"
            }
        }
    }

    struct Item: Identifiable {
        let part: Part
        let monthlyCost: Decimal
        /// How much of the whole monthly cost it is, from 0 to 1.
        let share: Double

        var id: Part { part }
    }

    let items: [Item]

    init(payments: [Payment], on now: Date, calendar: Calendar = .current) {
        let active = payments.active(on: now, calendar: calendar)
        let total = PaymentTotals(payments: active, on: now, calendar: calendar).yearlyCost
        let groups = Dictionary(grouping: active, by: \.spendingPart)
        items = Part.allCases.compactMap { part in
            guard let group = groups[part] else { return nil }
            let totals = PaymentTotals(payments: group, on: now, calendar: calendar)
            let share = total > 0 ? totals.yearlyCost / total : 0
            return Item(
                part: part, monthlyCost: totals.monthlyCost, share: NSDecimalNumber(decimal: share).doubleValue
            )
        }
    }
}

private extension Payment {
    /// The category decides before the type, as a phone plan can be a subscription and a gym a direct debit.
    var spendingPart: SpendingSplit.Part {
        // Money put towards a goal is a choice, though it shares a category with loans.
        if category.isEssential && fundedGoals.isEmpty { return .essentials }
        return type == .subscription ? .subscriptions : .other
    }
}

private extension PaymentCategory {
    var isEssential: Bool {
        switch self {
        case .housing, .utilities, .phoneAndInternet, .insurance, .transport, .finance: true
        case .entertainment, .health, .giving, .other: false
        }
    }
}
