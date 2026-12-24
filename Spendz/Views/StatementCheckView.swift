import SwiftData
import SwiftUI

/// What a statement says about the saved payments. The user turns on what to change, and nothing changes until they save.
struct StatementCheckView: View {
    let statement: Statement
    let onFinish: () -> Void

    /// One thing the user can agree to.
    private enum Change: Hashable {
        case price(UUID), restore(UUID), name(UUID)
    }

    @Environment(\.currency) private var currency
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Payment.name) private var payments: [Payment]
    @Query(sort: \Account.name) private var accounts: [Account]
    @State private var account: Account?
    /// Names picked on this screen, by the payment's id.
    @State private var chosenNames: [UUID: String] = [:]
    /// The ticks the user has changed. The others keep their suggested state.
    @State private var ticks: [Change: Bool] = [:]
    @State private var matchedPayment: Payment?
    @State private var saveFailed = false
    private let today = Date.now

    var body: some View {
        let check = StatementCheck(
            statement: statement, payments: payments, account: account, chosenNames: chosenNames, on: today
        )
        let count = check.newPrices.count(where: isTicked) + check.stillCharging.count(where: isTicked)
            + check.newNames.count(where: isTicked)

        List {
            accountSection
            if check.newPrices.isEmpty && check.stillCharging.isEmpty && check.missing.isEmpty {
                Section {
                    Label("Nothing to point out", systemImage: "checkmark.circle.fill")
                        .foregroundStyle(.secondary)
                }
            }
            newPrices(check.newPrices)
            stillCharging(check.stillCharging)
            missing(check.missing)
            newNames(check.newNames)
            found(check.found)
            stopped(check.stopped)
            withoutAccount(check.withoutAccount)
        }
        .monospacedDigit()
        .headerProminence(.increased)
        .screenBackground()
        .navigationTitle("Check-up")
        .navigationBarTitleDisplayMode(.inline)
        .screenGuide(.statementCheck)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                if count == 0 {
                    Button("Done", action: onFinish)
                } else {
                    Button("Save \(count)") { save(check) }
                }
            }
        }
        .onAppear {
            if accounts.count == 1, account == nil { account = accounts.first }
        }
        .navigationDestination(item: $matchedPayment) { payment in
            StatementNamesView(payment: payment, charges: check.unmatched) { chosenNames[payment.id] = $0 }
        }
        .alert("Couldn't save the changes", isPresented: $saveFailed) {
        } message: {
            Text("Nothing was changed. Please try again.")
        }
    }

    // MARK: - Sections

    @ViewBuilder private var accountSection: some View {
        Section {
            if !accounts.isEmpty {
                Picker("Statement from", selection: $account) {
                    Text("Not set").tag(nil as Account?)
                    ForEach(accounts) { Text($0.name).tag($0 as Account?) }
                }
            }
        } footer: {
            if let first = statement.periods.first?.lowerBound, let last = statement.periods.last?.upperBound {
                let dates = Text("Covers \(first, format: Self.day) to \(last, format: Self.day).")
                if accounts.isEmpty {
                    Text("\(dates) To find payments that didn't leave, add your account in Settings and choose it on each payment.")
                } else if account == nil {
                    Text("\(dates) Choose the account to find payments that didn't leave.")
                } else {
                    dates
                }
            }
        }
    }

    @ViewBuilder private func newPrices(_ prices: [StatementCheck.NewPrice]) -> some View {
        if !prices.isEmpty {
            Section {
                ForEach(prices) { price in
                    row(price.payment, tick: tick(price)) {
                        Text("\(price.payment.amount, format: .money(in: currency)) to \(price.amount, format: .money(in: currency)) since \(price.since, format: Self.day)")
                        if let share = price.ownShare {
                            Text("Your share becomes \(share, format: .money(in: currency))")
                        }
                    }
                }
            } header: {
                Text("Price changed")
            } footer: {
                if prices.allSatisfy(\.isLikely) {
                    Text("Spendz updates the prices left on, and keeps the old ones in the price history.")
                } else {
                    Text("Spendz updates the prices left on, and keeps the old ones in the price history. A price starts off when it is very different from the old one, or the statement is old.")
                }
            }
        }
    }

    @ViewBuilder private func stillCharging(_ items: [StatementCheck.StillCharging]) -> some View {
        if !items.isEmpty {
            Section {
                ForEach(items) { item in
                    row(item.payment, tick: tick(item)) {
                        Text("\(item.charge.amount, format: .money(in: currency)) left on \(item.charge.date, format: Self.day) to \(item.charge.name)")
                    }
                    if let cancelURL = item.payment.cancelURL {
                        CancelPageLink(url: cancelURL)
                    }
                }
            } header: {
                Text("Still charging")
            } footer: {
                Text("You marked these as cancelled, or they were due to end. Check with the company or your bank. Turn one on to count it as active again.")
            }
        }
    }

    @ViewBuilder private func missing(_ items: [StatementCheck.Missing]) -> some View {
        if !items.isEmpty {
            Section {
                ForEach(items) { item in
                    nameButton(item.payment) {
                        Text("Expected \(item.dates.map { $0.formatted(Self.day) }.formatted(.list(type: .and)))")
                    }
                }
            } header: {
                Text("Didn't leave")
            } footer: {
                Text("If one did leave under another name, tap it and choose the name. Spendz remembers it for next time.")
            }
        }
    }

    @ViewBuilder private func newNames(_ names: [StatementCheck.NewName]) -> some View {
        if !names.isEmpty {
            Section {
                ForEach(names) { name in
                    row(name.payment, tick: tick(name)) { Text(name.name) }
                }
            } header: {
                Text("Names to remember")
            } footer: {
                Text("How your bank writes these companies. Spendz matched them by amount and day, or you chose them. Turn off any that are wrong.")
            }
        }
    }

    @ViewBuilder private func found(_ items: [StatementCheck.Found]) -> some View {
        if !items.isEmpty {
            Section {
                ForEach(items) { item in
                    nameButton(item.payment) {
                        Text("\(item.charge.amount, format: .money(in: currency)) on \(item.charge.date, format: Self.day) to \(item.charge.name)")
                    }
                }
            } header: {
                Text("Left as expected")
            }
        }
    }

    @ViewBuilder private func stopped(_ payments: [Payment]) -> some View {
        if !payments.isEmpty {
            Section {
                ForEach(payments) { payment in
                    nameButton(payment) { Text("No charge found") }
                }
            } header: {
                Text("Cancelled or ended")
            }
        }
    }

    @ViewBuilder private func withoutAccount(_ payments: [Payment]) -> some View {
        if !payments.isEmpty {
            Section {
                ForEach(payments) { payment in
                    nameButton(payment) { Text("Not on this statement") }
                }
            } header: {
                Text("No account set")
            } footer: {
                Text("Spendz can't tell whether these should have left this account. Tap one if it's here under another name.")
            }
        }
    }

    // MARK: - Rows

    private func row(_ payment: Payment, tick: Binding<Bool>, @ViewBuilder detail: () -> some View) -> some View {
        Toggle(isOn: tick) { label(payment, detail: detail) }
    }

    /// Opens the statement's names, to choose the payment's own.
    private func nameButton(_ payment: Payment, @ViewBuilder detail: () -> some View) -> some View {
        Button { matchedPayment = payment } label: {
            HStack {
                label(payment, detail: detail)
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.tertiary)
                    .accessibilityHidden(true)
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityHint("Chooses its name on the statement")
    }

    private func label(_ payment: Payment, @ViewBuilder detail: () -> some View) -> some View {
        HStack(spacing: 12) {
            IconTile(category: payment.category)
            VStack(alignment: .leading, spacing: 2) {
                Text(payment.name)
                    .font(.headline)
                Group(content: detail)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private static let day = Date.FormatStyle.dateTime.day().month(.wide)

    // MARK: - Ticks

    private func isTicked(_ price: StatementCheck.NewPrice) -> Bool { ticks[.price(price.id)] ?? price.isLikely }
    private func isTicked(_ item: StatementCheck.StillCharging) -> Bool { ticks[.restore(item.id)] ?? false }
    private func isTicked(_ name: StatementCheck.NewName) -> Bool { ticks[.name(name.id)] ?? name.isLikely }

    private func tick(_ price: StatementCheck.NewPrice) -> Binding<Bool> {
        Binding { isTicked(price) } set: { ticks[.price(price.id)] = $0 }
    }

    private func tick(_ item: StatementCheck.StillCharging) -> Binding<Bool> {
        Binding { isTicked(item) } set: { ticks[.restore(item.id)] = $0 }
    }

    private func tick(_ name: StatementCheck.NewName) -> Binding<Bool> {
        Binding { isTicked(name) } set: { ticks[.name(name.id)] = $0 }
    }

    /// Saves every ticked change together, or none of them.
    private func save(_ check: StatementCheck) {
        check.newPrices.filter(isTicked).forEach { $0.apply() }
        check.stillCharging.filter(isTicked).forEach { $0.apply(on: today) }
        check.newNames.filter(isTicked).forEach { $0.apply() }
        do {
            try modelContext.save()
            onFinish()
        } catch {
            modelContext.rollback()
            saveFailed = true
        }
    }
}
