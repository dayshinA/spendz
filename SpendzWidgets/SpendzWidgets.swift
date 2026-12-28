import SwiftUI
import WidgetKit

@main
struct SpendzWidgets: WidgetBundle {
    var body: some Widget {
        SafeToSpendWidget()
        WhatsLeftWidget()
        NextPaymentsWidget()
    }
}
