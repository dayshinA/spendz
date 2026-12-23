import Foundation

enum OnboardingPage: CaseIterable, Identifiable {
    case payments, whatsLeft, savings

    static let last = Self.savings

    var id: Self { self }

    var next: Self? {
        switch self {
        case .payments: .whatsLeft
        case .whatsLeft: .savings
        case .savings: nil
        }
    }

    var title: LocalizedStringResource {
        switch self {
        case .payments: "Every payment in one place"
        case .whatsLeft: "Know what's left"
        case .savings: "Save for what matters"
        }
    }

    var message: LocalizedStringResource {
        switch self {
        case .payments: "Add your subscriptions, direct debits, standing orders and bills, and see what they really cost."
        case .whatsLeft: "Add your income to see what you have left each month, and until payday."
        case .savings: "Set goals and see when you'll reach them. Turn on reminders so no payment catches you out."
        }
    }
}
