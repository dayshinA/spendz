import Foundation
import Testing
import UIKit
@testable import Spendz

/// Draws made-up screens as pictures, in the kinds of layout banks and the App Store use, then reads them back.
@MainActor
struct ScreenshotPaymentsTests {
    private let calendar = Calendar.london

    @Test func readsABankListWithNoDatesOrFrequencies() async throws {
        let items = try await found(in: [screen { screen in
            screen.write("Direct debits", size: 28)
            screen.space(20)
            for (name, amount) in [("NETFLIX.COM", "£9.99"), ("Thames Water", "£31.50"), ("Acme Insurance", "£1,250.00")] {
                screen.row(name, amount)
                screen.write("Reference 12345678", size: 13)
                screen.space(24)
            }
            screen.write("Standing orders", size: 22)
            screen.space(16)
            screen.row("J Landlord", "£900.00")
        }])
        #expect(items.map(text) == [
            "Netflix 9.99 - directDebit -", "Thames Water 31.5 - directDebit -",
            "Acme Insurance 1250 - directDebit -", "J Landlord 900 - standingOrder -",
        ])
        #expect(items.allSatisfy { $0.isSelected && !$0.isComplete && $0.makePayment() == nil })
        #expect(items[0].cancelURL != nil)
    }

    /// Logos beside the names, the price below them, and a list of ones that have ended.
    @Test func readsSubscriptionsAndLeavesOutEndedOnes() async throws {
        let items = try await found(in: [screen { screen in
            screen.write("Subscriptions", size: 20, x: 140)
            screen.space(20)
            screen.write("Active", size: 20)
            screen.space(16)
            for (name, plan, renews, price) in [
                ("Apple Music", "Individual (Monthly)", "Renews 5 January", "£10.99"),
                ("Acme Maps", "Premium Plan (1 year)", "Renews 14 March 2027", "£24.99"),
            ] {
                screen.logo("A")
                screen.write(name, size: 17, x: 90)
                screen.write(plan, size: 14, x: 90)
                screen.write(renews, size: 14, x: 90)
                screen.write(price, size: 14, x: 90)
                screen.space(28)
            }
            screen.write("Inactive", size: 20)
            screen.space(16)
            screen.write("Acme Weather", size: 17, x: 90)
            screen.write("Expired 3 June 2026", size: 14, x: 90)
            screen.write("£1.99", size: 14, x: 90)
        }])
        #expect(items.map(text) == [
            "Apple Music 10.99 monthly subscription 2027-01-05", "Acme Maps 24.99 yearly subscription 2027-03-14",
        ])
        #expect(items.allSatisfy { $0.isComplete })
    }

    @Test func readsUSAndGhanaianAmountsAndDates() async throws {
        let us = try await found(in: [screen { screen in
            screen.row("Acme Power", "$85.20")
            screen.write("Next payment 01/05/2027 • Every month", size: 13)
            screen.space(24)
            screen.row("Acme Gym", "$20.00/wk")
            screen.write("Last paid Dec 18", size: 13)
        }], country: .unitedStates)
        #expect(us.map(text) == [
            "Acme Power 85.2 monthly subscription 2027-01-05", "Acme Gym 20 weekly subscription 2026-12-18",
        ])
        let ghana = try await found(in: [screen { screen in
            screen.row("Acme Internet", "GHS 1,250.00")
            screen.write("Monthly, next on 27 Dec", size: 13)
        }], country: .ghana)
        #expect(ghana.map(text) == ["Acme Internet 1250 monthly subscription 2026-12-27"])
    }

    /// Two screenshots of one list, taken while scrolling.
    @Test func listsAnOverlappingPaymentOnceAndSpotsOnesAlreadyAdded() async throws {
        let first = screen { screen in
            screen.row("Acme Gym", "£20.00")
            screen.space(30)
            screen.row("Spotify", "£11.99")
        }
        let second = screen { screen in
            screen.row("Spotify", "£11.99")
            screen.space(30)
            screen.row("Acme Films", "£5.00")
        }
        let existing = Payment(
            name: "Spotify", amount: 10, frequency: .monthly, paymentDate: .now, type: .subscription, category: .other
        )
        let items = try await found(in: [first, second], existing: [existing])
        #expect(items.map(\.name) == ["Acme Gym", "Spotify", "Acme Films"])
        #expect(items.map(\.isSelected) == [true, false, true])
    }

    /// A second amount in the details, dates that aren't payments, and a total.
    @Test func ignoresWhatIsntAPayment() throws {
        let items = payments(in: [
            ("Total per month £300.00", 0.9), ("Acme Gym", 0.80), ("£20.00", 0.80), ("Set up 3 Mar 2020", 0.77),
            ("Last paid £19.00 on 5 Dec", 0.74), ("Every 4 weeks", 0.71), ("24/7 Fitness", 0.62), ("£15.00", 0.62),
        ])
        #expect(items.map(text) == ["Acme Gym 20 - subscription 2026-12-05", "24/7 Fitness 15 - subscription -"])
    }

    @Test func findsNothingInAPictureWithNoPayments() async throws {
        let letter = screen { $0.write("Dear Sam, see you on 3 January at 10:30.", size: 17) }
        let items = try await found(in: [letter])
        #expect(items.isEmpty)
    }

    // MARK: - Reading

    private func found(
        in images: [Data], country: Country = .unitedKingdom, existing: [Payment] = []
    ) async throws -> [FoundPayment] {
        var screens: [[ScreenshotText]] = []
        for image in images { screens.append(try await ScreenshotReader.texts(in: image)) }
        return ScreenshotPayments(
            screens: screens, existing: existing, country: country, calendar: calendar, today: try calendar.day("2026-12-23")
        ).items
    }

    /// Amounts sit on the right, and everything else on the left.
    private func payments(in lines: [(text: String, y: CGFloat)]) -> [FoundPayment] {
        let texts = lines.map {
            ScreenshotText(text: $0.text, frame: CGRect(x: $0.text.hasPrefix("£") ? 0.8 : 0.1, y: $0.y, width: 0.15, height: 0.02))
        }
        let today = (try? calendar.day("2026-12-23")) ?? .now
        return ScreenshotPayments(screens: [texts], existing: [], country: .unitedKingdom, calendar: calendar, today: today).items
    }

    private func text(_ payment: FoundPayment) -> String {
        let frequency = payment.frequency.map { "\($0)" } ?? "-"
        return "\(payment.name) \(payment.amount) \(frequency) \(payment.type) \(payment.paymentDate.map(calendar.text) ?? "-")"
    }

    // MARK: - Drawing

    private func screen(draw: (inout ScreenWriter) -> Void) -> Data {
        UIGraphicsImageRenderer(size: CGSize(width: 390, height: 844)).pngData { context in
            UIColor.white.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 390, height: 844))
            var writer = ScreenWriter()
            writer.write("9:41", size: 15)
            writer.space(20)
            draw(&writer)
        }
    }
}

/// Writes a phone screen line by line.
@MainActor
private struct ScreenWriter {
    private var y: CGFloat = 20

    mutating func write(_ text: String, size: CGFloat, x: CGFloat = 20) {
        let attributes = [NSAttributedString.Key.font: UIFont.systemFont(ofSize: size)]
        text.draw(at: CGPoint(x: x, y: y), withAttributes: attributes)
        y += size * 1.3
    }

    mutating func row(_ name: String, _ amount: String) {
        let width = amount.size(withAttributes: [.font: UIFont.systemFont(ofSize: 17)]).width
        let top = y
        write(amount, size: 17, x: 370 - width)
        y = top
        write(name, size: 17)
    }

    /// Doesn't move down, as the text goes beside it.
    func logo(_ letter: String) {
        UIColor.systemBlue.setFill()
        UIBezierPath(roundedRect: CGRect(x: 20, y: y + 5, width: 56, height: 56), cornerRadius: 12).fill()
        letter.draw(at: CGPoint(x: 34, y: y + 10), withAttributes: [
            .font: UIFont.boldSystemFont(ofSize: 36), .foregroundColor: UIColor.white,
        ])
    }

    mutating func space(_ height: CGFloat) { y += height }
}
