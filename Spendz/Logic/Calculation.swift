import Foundation

/// How a figure is worked out, in the user's own numbers: what goes into it, what comes out, and what is left out.
struct Calculation {
    enum Value: Equatable {
        case money(Decimal)
        /// From 0 to 1.
        case share(Double)
        case months(Int)
    }

    struct Line {
        let label: LocalizedStringResource
        /// The sum behind the value, such as "£10.00 × 52". Nil when there is nothing to add.
        let detail: LocalizedStringResource?
        let value: Value

        init(_ label: LocalizedStringResource, detail: LocalizedStringResource? = nil, _ value: Value) {
            self.label = label
            self.detail = detail
            self.value = value
        }
    }

    let title: LocalizedStringResource
    let summary: LocalizedStringResource
    /// Added together they give the first result, unless `summary` says otherwise. Amounts taken off are negative.
    var lines: [Line] = []
    var results: [Line] = []
    var notes: [LocalizedStringResource] = []
}

extension Calculation {
    static let weeksNote: LocalizedStringResource =
        "Spendz counts a year as 52 weeks, so a month is a little more than 4 weeks. That's why a weekly amount isn't just multiplied by 4."

    /// Says that only the user's part counts, if any of the payments is shared.
    static func shareNotes(for payments: [Payment]) -> [LocalizedStringResource] {
        payments.contains { $0.ownShare != nil } ? ["For a payment you share, only your share is counted."] : []
    }
}
