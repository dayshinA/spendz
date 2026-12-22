import SwiftUI

/// The country and currency, chosen separately so that someone in Ghana can use pounds.
struct RegionPickers: View {
    @Binding var country: Country
    @Binding var currency: Currency

    var body: some View {
        Section {
            Picker("Country", selection: $country) {
                ForEach(Country.allCases) { Text("\($0.flag) \(Text($0.title))") }
            }
            Picker("Currency", selection: $currency) {
                ForEach(Currency.allCases) { Text($0.title) }
            }
        } footer: {
            Text("Your currency can be different from your country's. Changing it doesn't convert amounts you've already entered.")
        }
    }
}
