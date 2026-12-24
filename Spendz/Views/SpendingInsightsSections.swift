import SwiftUI

/// The Insights screen's spending: cost by category, essentials against the rest, the biggest payments and price rises.
struct SpendingInsightsSections: View {
    @Environment(\.currency) private var currency
    let payments: [Payment]
    let today: Date

    var body: some View {
        let totals = PaymentTotals(payments: payments, on: today)
        let categories = CategoryBreakdown(payments: payments, on: today).items

        if categories.isEmpty {
            ContentUnavailableView(
                "No payments yet",
                systemImage: "chart.bar",
                description: Text("Add a payment to see where your money goes.")
            )
            .listRowBackground(Color.clear)
        } else {
            BreakdownRing(
                title: "Monthly cost",
                total: totals.monthlyCost,
                detail: Text("\(totals.yearlyCost, format: .money(in: currency)) a year"),
                parts: categories.map {
                    .init(id: $0.category.rawValue, amount: $0.monthlyCost, color: $0.category.color)
                }
            )
            .listRowBackground(Color.clear)

            Section {
                ForEach(categories) { item in
                    NavigationLink(value: item.category) {
                        CategoryRow(item: item, highestCost: categories.first?.monthlyCost ?? 0)
                    }
                }
            } header: {
                Text("By category")
                    .explained(by: .cost(of: payments, on: today, currency: currency))
            }
            split
            biggest
            rises
        }
    }

    private var split: some View {
        let items = SpendingSplit(payments: payments, on: today).items
        return Section {
            ForEach(items) { SpendingSplitRow(item: $0) }
        } header: {
            Text("Essentials and subscriptions")
                .explained(by: .split(items))
        } footer: {
            Text("Essentials are housing, utilities, phone, insurance, transport and loans.")
        }
    }

    private var biggest: some View {
        let items = BiggestPayments(payments: payments, on: today).items
        return Section {
            ForEach(items) { item in
                NavigationLink(value: item.payment.id) {
                    YearlyAmountRow(
                        payment: item.payment,
                        detail: Text("\(item.payment.ownCost, format: .money(in: currency)), \(Text(item.payment.frequency.title))"),
                        amount: Text(item.yearlyCost, format: .money(in: currency))
                    )
                }
            }
        } header: {
            Text("Biggest over a year")
                .explained(by: .biggest(items, currency: currency))
        }
    }

    @ViewBuilder
    private var rises: some View {
        let rises = PriceRises(payments: payments, on: today)
        if !rises.items.isEmpty {
            Section {
                ForEach(rises.items) { item in
                    NavigationLink(value: item.payment.id) {
                        YearlyAmountRow(
                            payment: item.payment,
                            detail: priceChange(item),
                            amount: Text("+\(item.yearlyRise, format: .money(in: currency))")
                        )
                    }
                }
            } header: {
                Text("Price rises")
                    .explained(by: .rises(rises, currency: currency))
            } footer: {
                VStack(alignment: .leading, spacing: 8) {
                    Text("You pay \(rises.yearlyTotal, format: .money(in: currency)) more a year than at the first prices you saved.")
                    if rises.items.contains(where: { $0.payment.ownShare != nil }) {
                        Text("For a shared payment, only your share of the rise counts.")
                    }
                }
            }
        }
    }

    /// Names the frequencies only when they differ.
    private func priceChange(_ item: PriceRises.Item) -> Text {
        let old = Text(item.firstPrice.oldAmount, format: .money(in: currency))
        let new = Text(item.payment.amount, format: .money(in: currency))
        guard item.firstPrice.oldFrequency != item.payment.frequency else { return Text("\(old) to \(new)") }
        return Text("\(old) (\(Text(item.firstPrice.oldFrequency.title))) to \(new) (\(Text(item.payment.frequency.title)))")
    }
}
