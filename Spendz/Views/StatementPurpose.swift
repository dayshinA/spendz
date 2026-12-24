import SwiftUI

/// Why the user is opening a statement.
enum StatementPurpose {
    case findPayments, checkUp

    var title: LocalizedStringResource {
        switch self {
        case .findPayments: "Import a statement"
        case .checkUp: "Statement check-up"
        }
    }

    var heading: LocalizedStringResource {
        switch self {
        case .findPayments: "Find your payments in your statements"
        case .checkUp: "Check your payments against a statement"
        }
    }

    var explanation: LocalizedStringResource {
        switch self {
        case .findPayments: "Download your last three months or more from your bank's website or app, as CSV or PDF. **If each statement covers one month, choose them all at once.**"
        case .checkUp: "Spendz looks for prices that changed, cancelled payments still charging, and payments that didn't leave. Download your latest statement from your bank's website or app, as CSV or PDF."
        }
    }

    var note: LocalizedStringResource {
        switch self {
        case .findPayments: "Spendz compares the months to see what repeats, so one month isn't enough. Choose files from one account, all CSV or all PDF. CSV is the most accurate."
        case .checkUp: "One month is enough. Choose files from one account, all CSV or all PDF. CSV is the most accurate."
        }
    }
}

/// What a statement shows, once its layout is known.
struct StatementResultsView: View {
    let statement: Statement
    let purpose: StatementPurpose
    let existing: [Payment]
    let onFinish: () -> Void

    var body: some View {
        switch purpose {
        case .findPayments: FoundPaymentsView(statement: statement, existing: existing, onFinish: onFinish)
        case .checkUp: StatementCheckView(statement: statement, onFinish: onFinish)
        }
    }
}
