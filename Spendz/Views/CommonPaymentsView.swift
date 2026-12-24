import SwiftUI

/// The built-in list of common payments by category. Picking one passes it on and goes back.
struct CommonPaymentsView: View {
    let onPick: (CommonPayment) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var searchText = ""

    var body: some View {
        let matches = CommonPayment.matching(searchText)

        List {
            ForEach(PaymentCategory.allCases) { category in
                let group = matches.filter { $0.category == category }
                if !group.isEmpty {
                    Section {
                        ForEach(group, content: row)
                    } header: {
                        Text(category.title)
                    }
                }
            }
        }
        .overlay {
            if matches.isEmpty {
                ContentUnavailableView.search(text: searchText)
            }
        }
        .searchable(text: $searchText)
        .screenBackground()
        .navigationTitle("Common payments")
        .navigationBarTitleDisplayMode(.inline)
        .screenGuide(.commonPayments)
    }

    private func row(_ payment: CommonPayment) -> some View {
        Button {
            onPick(payment)
            dismiss()
        } label: {
            HStack(spacing: 12) {
                IconTile(category: payment.category)
                VStack(alignment: .leading, spacing: 2) {
                    Text(payment.name)
                        .font(.headline)
                    Text(payment.type.title)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer()
            }
            .contentShape(.rect)
            .accessibilityElement(children: .combine)
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    NavigationStack {
        CommonPaymentsView { _ in }
    }
}
