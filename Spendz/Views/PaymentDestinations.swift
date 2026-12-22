import SwiftUI

extension View {
    /// The screens that rows open, for every tab's navigation stack: a payment by its id, or a category.
    func paymentDestinations(today: Date) -> some View {
        self
            .navigationDestination(for: UUID.self) { PaymentDetailView(paymentID: $0, today: today) }
            .navigationDestination(for: PaymentCategory.self) { CategoryPaymentsView(category: $0, today: today) }
    }
}
