import Foundation
import Testing
import XCUIAutomation

/// Serialized because every test drives the same app. Each test closes it, as launching over a running copy can fail.
@MainActor
@Suite(.serialized)
struct PaymentUITests {
    let app = XCUIApplication()
    let name = "Test \(UUID().uuidString.prefix(8))"

    @Test func addedPaymentSurvivesRelaunchAndCanBeDeleted() throws {
        app.launch()
        app.buttons["Add payment"].tap()
        try #require(app.buttons["Save"].waitForExistence(timeout: 5))
        #expect(!app.buttons["Save"].isEnabled)
        app.buttons["Cancel"].tap()

        try addPayment()
        try relaunch()
        try deletePayment()
        app.terminate()
    }

    @Test func cancellingAnEditLeavesThePaymentUntouched() throws {
        app.launch()
        try addPayment()

        try openPayment()
        #expect(app.textFields["Amount"].value as? String == "12.50")
        type(" changed", into: "Name")
        type("9", into: "Amount")
        pick("Yearly", from: "Frequency")
        try closeForm(with: "Cancel")

        #expect(!row.label.contains("changed"))
        #expect(row.label.contains("12.50"))
        #expect(row.label.contains("Monthly"))
        try deletePayment()
        app.terminate()
    }

    @Test func savedEditsSurviveRelaunch() throws {
        app.launch()
        try addPayment()

        try openPayment()
        type(" edited", into: "Name")
        type("9", into: "Amount")
        pick("Quarterly", from: "Frequency")
        pick("Bill", from: "Type")
        pick("Utilities", from: "Category")
        type("Joint card", into: "Account or card")
        type("Off-peak", into: "Notes")
        try closeForm(with: "Save")

        try relaunch()
        #expect(row.label.contains("\(name) edited"))
        try openPayment()
        #expect(app.textFields["Amount"].value as? String == "12.509")
        #expect(picker("Frequency").label.contains("Quarterly"))
        #expect(picker("Type").label.contains("Bill"))
        #expect(picker("Category").label.contains("Utilities"))
        #expect(app.textFields["Account or card"].value as? String == "Joint card")
        app.swipeUp()
        // A filled multi-line field no longer exposes its placeholder, so find it by value.
        #expect(app.textFields.matching(NSPredicate(format: "value == %@", "Off-peak")).firstMatch.exists)
        try closeForm(with: "Cancel")
        try deletePayment()
        app.terminate()
    }

    private var row: XCUIElement {
        app.buttons.matching(NSPredicate(format: "label CONTAINS %@", name)).firstMatch
    }

    private func relaunch() throws {
        app.terminate()
        app.launch()
        try #require(row.waitForExistence(timeout: 5))
    }

    private func addPayment() throws {
        app.buttons["Add payment"].tap()
        try #require(app.textFields["Name"].waitForExistence(timeout: 5))
        type(name, into: "Name")
        type("12.5", into: "Amount")
        app.buttons["Save"].tap()
        try #require(row.waitForExistence(timeout: 5))
    }

    private func openPayment() throws {
        row.tap()
        try #require(app.navigationBars["Edit payment"].waitForExistence(timeout: 5))
    }

    private func closeForm(with button: String) throws {
        app.buttons[button].tap()
        try #require(app.navigationBars["Edit payment"].waitForNonExistence(timeout: 5))
    }

    private func deletePayment() throws {
        row.swipeLeft()
        app.buttons["Delete"].tap()
        try #require(row.waitForNonExistence(timeout: 5))
    }

    /// Adds to the end of the field's current text, scrolling first if the keyboard covers it.
    private func type(_ text: String, into field: String) {
        let element = app.textFields[field]
        if !element.isHittable { app.swipeUp() }
        element.coordinate(withNormalizedOffset: CGVector(dx: 0.95, dy: 0.5)).tap()
        element.typeText(text)
    }

    private func picker(_ name: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", name)).firstMatch
    }

    private func pick(_ option: String, from name: String) {
        picker(name).tap()
        app.buttons[option].firstMatch.tap()
    }
}
