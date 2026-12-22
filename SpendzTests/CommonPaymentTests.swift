import Foundation
import Testing
@testable import Spendz

@MainActor
struct CommonPaymentTests {
    @Test func namesAreUnique() {
        let names = CommonPayment.all.map { $0.name.lowercased() }
        #expect(Set(names).count == names.count)
    }

    @Test func everySubscriptionHasASecureCancelPage() {
        for payment in CommonPayment.all where payment.type == .subscription {
            #expect(payment.cancelURL != nil, "\(payment.name)")
        }
        for url in CommonPayment.all.compactMap(\.cancelURL) {
            #expect(url.scheme == "https", "\(url)")
        }
    }

    @Test(arguments: ["", "  "])
    func anEmptySearchShowsEverything(text: String) {
        #expect(CommonPayment.matching(text).count == CommonPayment.all.count)
    }

    @Test func searchIgnoresCaseAndSpacesAround() {
        #expect(CommonPayment.matching(" netf ").map(\.name) == ["Netflix"])
        #expect(CommonPayment.matching("no such payment").isEmpty)
    }
}
