import SwiftUI

extension View {
    /// Tells the user that something couldn't be saved or deleted.
    func failureAlert(
        _ title: LocalizedStringKey, isPresented: Binding<Bool>, message: LocalizedStringKey = "Please try again."
    ) -> some View {
        alert(title, isPresented: isPresented) {
        } message: {
            Text(message)
        }
    }
}
