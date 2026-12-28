import Foundation

/// The stops of the guided tour, in order.
enum TourStep: CaseIterable {
    case whatsLeft, addPayment, savings, tools, payments, upcoming, insights, settings

    var number: Int { (Self.allCases.firstIndex(of: self) ?? 0) + 1 }

    var next: Self? { Self.allCases.dropFirst(number).first }

    /// The tab that is open during the step.
    var tab: AppTab {
        switch self {
        case .whatsLeft, .addPayment, .savings, .tools, .settings: .home
        case .payments: .payments
        case .upcoming: .upcoming
        case .insights: .insights
        }
    }

    /// Whether the step points at a card on Home, rather than at a button in the toolbar or the tab bar.
    var pointsAtCard: Bool { [.whatsLeft, .savings, .tools].contains(self) }

    var title: LocalizedStringResource {
        switch self {
        case .whatsLeft: "See what's left"
        case .addPayment: "Add your payments"
        case .savings: "Save for something"
        case .tools: "Check before you spend"
        case .payments: "All your payments"
        case .upcoming: "What's coming up"
        case .insights: "Where your money goes"
        case .settings: "Change your details"
        }
    }

    var message: LocalizedStringResource {
        switch self {
        case .whatsLeft: "Add your income here. Spendz takes away your payments and shows how much you have left."
        case .addPayment: "Tap + to add a subscription or bill. Type it in, pick a common one, or import a bank statement or screenshot."
        case .savings: "Set a goal, like a holiday, and see how much to save each month. Spendz keeps track but never moves your money."
        case .tools: "Keep track of what's in each account, see if your money lasts until payday, or try out a price. Once you have payments, you can check them against a bank statement too."
        case .payments: "Every payment you add is listed here. Tap one to change it, set a reminder or mark it as cancelled."
        case .upcoming: "See what will leave your account this week and this month."
        case .insights: "Switch between your spending, income and savings, and see which months will cost more."
        case .settings: "Change your details or take this tour again. On other screens, tap ? to see what everything does, and ⓘ to see how a number is worked out."
        }
    }
}
