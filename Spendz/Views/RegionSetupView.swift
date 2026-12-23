import SwiftUI

/// The second screen of the setup, which asks for the country and currency.
struct RegionSetupView: View {
    let name: String

    @State private var country = Country.suggested()
    @State private var currency = Currency.suggested()
    @State private var isChoosingAccounts = false

    var body: some View {
        Form {
            Section {
                Text("Nice to meet you, \(name). Choose where you live and the currency you pay in.")
                    .foregroundStyle(.secondary)
            }
            .listRowBackground(Color.clear)
            RegionPickers(country: $country, currency: $currency)
        }
        .screenBackground()
        .navigationTitle("Country and currency")
        .safeAreaInset(edge: .bottom) {
            SetupButton(title: "Next") { isChoosingAccounts = true }
        }
        .navigationDestination(isPresented: $isChoosingAccounts) {
            AccountSetupView(name: name, country: country, currency: currency)
        }
    }
}
