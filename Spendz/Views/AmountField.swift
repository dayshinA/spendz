import SwiftUI

/// An amount to type in, with its name kept on screen once it is filled in.
struct AmountField: View {
    let title: LocalizedStringKey
    @Binding var text: String

    init(_ title: LocalizedStringKey, text: Binding<String>) {
        self.title = title
        _text = text
    }

    var body: some View {
        LabeledContent(title) {
            TextField(title, text: $text)
                .multilineTextAlignment(.trailing)
                .keyboardType(.decimalPad)
        }
    }
}
