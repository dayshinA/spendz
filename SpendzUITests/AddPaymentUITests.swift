import Foundation
import Testing
import XCUIAutomation

@MainActor
struct AddPaymentUITests {
    let app = XCUIApplication()

    @Test func addedPaymentSurvivesRelaunchAndCanBeDeleted() {
        let name = "Test \(UUID().uuidString.prefix(8))"
        app.launch()

        app.buttons["Add payment"].tap()
        let save = app.buttons["Save"]
        #expect(save.waitForExistence(timeout: 5))
        #expect(!save.isEnabled)

        app.textFields["Name"].tap()
        app.textFields["Name"].typeText(name)
        app.textFields["Amount"].tap()
        app.textFields["Amount"].typeText("12")
        save.tap()

        let row = app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", name)).firstMatch
        #expect(row.waitForExistence(timeout: 5))

        app.terminate()
        app.launch()
        #expect(row.waitForExistence(timeout: 5))

        row.swipeLeft()
        app.buttons["Delete"].tap()
        #expect(row.waitForNonExistence(timeout: 5))
    }
}
