import SwiftUI

/// The toolbar's + button, which opens an empty payment form.
struct AddPaymentButton: View {
    @State private var isAddingPayment = false

    var body: some View {
        Button("Add payment", systemImage: "plus") {
            isAddingPayment = true
        }
        .buttonStyle(.borderedProminent)
        .buttonBorderShape(.circle)
        // The accent colour is too light behind a white symbol in dark mode.
        .tint(.balanceTop)
        .sheet(isPresented: $isAddingPayment) {
            PaymentFormView()
                .fontDesign(.rounded)
        }
    }
}
