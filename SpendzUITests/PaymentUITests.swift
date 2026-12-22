import XCTest

/// Uses XCTest: under Swift Testing, every wait in a test gave up at once after about 30 seconds (Xcode 27.3).
@MainActor
final class PaymentUITests: XCTestCase {
    let app = XCUIApplication()
    let paymentName = "Test \(UUID().uuidString.prefix(8))"

    override func setUp() async throws {
        continueAfterFailure = false
    }

    func testAddedPaymentSurvivesRelaunchAndCanBeDeleted() throws {
        app.launch()
        app.buttons["Add payment"].tap()
        XCTAssertTrue(app.buttons["Save"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["Save"].isEnabled)
        app.buttons["Cancel"].tap()

        try addPayment()
        try relaunch()
        try deletePayment()
        app.terminate()
    }

    func testCancellingAnEditLeavesThePaymentUntouched() throws {
        app.launch()
        try addPayment()

        try openPayment()
        XCTAssertEqual(app.textFields["Amount"].value as? String, "12.50")
        type(" changed", into: "Name")
        type("9", into: "Amount")
        pick("Yearly", from: "Frequency")
        try closeForm(with: "Cancel")

        XCTAssertFalse(row.label.contains("changed"))
        XCTAssertTrue(row.label.contains("12.50"))
        XCTAssertTrue(row.label.contains("Monthly"))
        try deletePayment()
        app.terminate()
    }

    func testSavedEditsSurviveRelaunch() throws {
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
        XCTAssertTrue(row.label.contains("\(paymentName) edited"))
        try openPayment()
        XCTAssertEqual(app.textFields["Amount"].value as? String, "12.509")
        XCTAssertTrue(picker("Frequency").label.contains("Quarterly"))
        XCTAssertTrue(picker("Type").label.contains("Bill"))
        XCTAssertTrue(picker("Category").label.contains("Utilities"))
        XCTAssertEqual(app.textFields["Account or card"].value as? String, "Joint card")
        app.swipeUp()
        // A filled multi-line field no longer exposes its placeholder, so find it by value.
        XCTAssertTrue(app.textFields.matching(NSPredicate(format: "value == %@", "Off-peak")).firstMatch.exists)
        try closeForm(with: "Cancel")
        try deletePayment()
        app.terminate()
    }

    func testWhatsLeftFollowsEveryPaymentChange() throws {
        app.launch()
        let addIncome = app.buttons["Add monthly income"]
        let addedIncome = addIncome.waitForExistence(timeout: 5)
        if addedIncome {
            addIncome.tap()
            XCTAssertTrue(app.textFields["Monthly income"].waitForExistence(timeout: 5))
            type("2000", into: "Monthly income")
            app.buttons["Save"].tap()
        }
        let start = try whatsLeft()
        let addPayday = app.buttons["Add payday"]
        let addedPayday = addPayday.exists
        if addedPayday {
            addPayday.tap()
            XCTAssertTrue(app.navigationBars["Income"].waitForExistence(timeout: 5))
            pick("Day 1", from: "Payday")
            app.buttons["Save"].tap()
            XCTAssertTrue(addPayday.waitForNonExistence(timeout: 5))
        }
        let startUntilPayday = try figure("Left until payday")

        try addPayment()
        XCTAssertEqual(try whatsLeft(), start - 12.5)
        // The payment is due today, so it always falls before the next payday.
        XCTAssertEqual(try figure("Left until payday"), startUntilPayday - 12.5)

        try openPayment()
        pick("Weekly", from: "Frequency")
        try closeForm(with: "Save")
        // 12.50 a week is 54.17 a month.
        XCTAssertTrue(abs(try whatsLeft() - (start - 54.17)) < 0.02)

        try deletePayment()
        XCTAssertEqual(try whatsLeft(), start)
        XCTAssertEqual(try figure("Left until payday"), startUntilPayday)

        if addedPayday && !addedIncome {
            picker("Monthly income").tap()
            pick("Not set", from: "Payday")
            app.buttons["Save"].tap()
            XCTAssertTrue(addPayday.waitForExistence(timeout: 5))
        }
        if addedIncome {
            picker("Monthly income").swipeLeft()
            app.buttons["Delete"].tap()
            XCTAssertTrue(addIncome.waitForExistence(timeout: 5))
        }
        app.terminate()
    }

    func testUpcomingPaymentsListAPaymentDueToday() throws {
        app.launch()
        try addPayment()

        for period in ["This week", "This month"] {
            scrollUp(to: picker(period))
            picker(period).tap()
            XCTAssertTrue(app.navigationBars[period].waitForExistence(timeout: 5))
            let due = app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", paymentName)).firstMatch
            XCTAssertTrue(due.waitForExistence(timeout: 5))
            XCTAssertTrue(due.label.contains("12.50"))
            app.navigationBars.buttons["BackButton"].tap()
            XCTAssertTrue(app.navigationBars["Payments"].waitForExistence(timeout: 5))
        }
        try deletePayment()
        app.terminate()
    }

    func testCategoryBreakdownShowsThePaymentsCategory() throws {
        app.launch()
        try addPayment()

        scrollUp(to: picker("By category"))
        picker("By category").tap()
        XCTAssertTrue(app.navigationBars["By category"].waitForExistence(timeout: 5))
        // New payments start in the Other category.
        let other = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Other, ")).firstMatch
        XCTAssertTrue(other.waitForExistence(timeout: 5))
        app.navigationBars.buttons["BackButton"].tap()
        XCTAssertTrue(app.navigationBars["Payments"].waitForExistence(timeout: 5))
        try deletePayment()
        app.terminate()
    }

    func testFlaggingAPaymentShowsItsSaving() throws {
        app.launch()
        try addPayment()

        try openPayment()
        app.swipeUp()
        turnOn("Cancel soon")
        turnOn("Free trial")
        allowNotifications()
        type("example.com/cancel", into: "Cancel page link")
        app.swipeUp()
        // 12.50 a month is 150 a year.
        XCTAssertTrue(savingRow("Monthly saving", "12.50").waitForExistence(timeout: 5))
        XCTAssertTrue(savingRow("Yearly saving", "150.00").exists)
        try closeForm(with: "Save")

        try relaunch()
        XCTAssertTrue(row.label.contains("Cancel soon"))
        XCTAssertTrue(row.label.contains("Free trial ends on"))
        scrollUp(to: picker("Flagged payments"))
        picker("Flagged payments").tap()
        XCTAssertTrue(app.navigationBars["Flagged payments"].waitForExistence(timeout: 5))
        let name = app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", paymentName)).firstMatch
        for _ in 0..<5 where !name.isHittable { app.swipeUp() }
        XCTAssertTrue(name.exists)
        XCTAssertTrue(savingRow("Yearly saving", "150.00").exists)
        XCTAssertTrue(app.descendants(matching: .any)["Open cancel page"].exists)
        app.navigationBars.buttons["BackButton"].tap()
        XCTAssertTrue(app.navigationBars["Payments"].waitForExistence(timeout: 5))
        try deletePayment()
        app.terminate()
    }

    func testReminderCanBeTurnedOnAndStaysOn() throws {
        app.launch()
        try addPayment()

        try openPayment()
        app.swipeUp()
        XCTAssertEqual(app.switches["Remind me"].firstMatch.value as? String, "0")
        turnOn("Remind me")
        allowNotifications()
        XCTAssertFalse(app.buttons["Turn on notifications in Settings"].exists)
        try closeForm(with: "Save")

        try relaunch()
        try openPayment()
        app.swipeUp()
        XCTAssertEqual(app.switches["Remind me"].firstMatch.value as? String, "1")
        try closeForm(with: "Cancel")
        try deletePayment()
        app.terminate()
    }

    func testChangingTheAmountAddsToThePriceHistory() throws {
        app.launch()
        try addPayment()

        try openPayment()
        type(" edited", into: "Name")
        try closeForm(with: "Save")
        try openPayment()
        app.swipeUp()
        XCTAssertFalse(app.staticTexts["Price history"].exists)
        app.swipeDown()
        type("9", into: "Amount")
        try closeForm(with: "Save")

        try relaunch()
        XCTAssertTrue(row.label.contains("12.51"))
        try openPayment()
        app.swipeUp()
        XCTAssertTrue(app.staticTexts["Price history"].waitForExistence(timeout: 5))
        let oldPrice = app.staticTexts.matching(
            NSPredicate(format: "label BEGINSWITH %@ AND label CONTAINS %@", "Until ", "12.50")
        )
        XCTAssertEqual(oldPrice.count, 1)
        try closeForm(with: "Cancel")
        try deletePayment()
        app.terminate()
    }

    /// Answers the permission alert, which only appears the first time.
    private func allowNotifications() {
        let allow = XCUIApplication(bundleIdentifier: "com.apple.springboard").buttons["Allow"]
        if allow.waitForExistence(timeout: 3) { allow.tap() }
    }

    private func turnOn(_ name: String) {
        let toggle = app.switches[name].firstMatch
        XCTAssertTrue(toggle.waitForExistence(timeout: 5))
        // The switch itself is at the end of the row. A tap on the label does nothing.
        toggle.coordinate(withNormalizedOffset: CGVector(dx: 0.93, dy: 0.5)).tap()
        XCTAssertEqual(toggle.value as? String, "1")
    }

    private func savingRow(_ title: String, _ amount: String) -> XCUIElement {
        app.staticTexts.matching(
            NSPredicate(format: "label BEGINSWITH %@ AND label CONTAINS %@", title, amount)
        ).firstMatch
    }

    private func whatsLeft() throws -> Decimal {
        try figure("Left each month")
    }

    /// Reads the amount at the end of a row in the "What's left" section.
    private func figure(_ title: String) throws -> Decimal {
        let figure = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", title)).firstMatch
        scrollUp(to: figure)
        XCTAssertTrue(figure.waitForExistence(timeout: 5))
        // The payday row has a date before its amount.
        let amount = figure.label.split(separator: ", ").last ?? ""
        let digits = amount.filter { $0.isNumber || $0 == "." || $0 == "-" }
        return try XCTUnwrap(Decimal(string: digits))
    }

    private var row: XCUIElement {
        app.buttons.matching(NSPredicate(format: "label CONTAINS %@", paymentName)).firstMatch
    }

    private func relaunch() throws {
        app.terminate()
        app.launch()
        try showRow()
    }

    private func addPayment() throws {
        app.buttons["Add payment"].tap()
        XCTAssertTrue(app.textFields["Name"].waitForExistence(timeout: 5))
        type(paymentName, into: "Name")
        type("12.5", into: "Amount")
        app.buttons["Save"].tap()
        XCTAssertTrue(app.navigationBars["New payment"].waitForNonExistence(timeout: 5))
        try showRow()
    }

    private func openPayment() throws {
        try showRow()
        row.tap()
        XCTAssertTrue(app.navigationBars["Edit payment"].waitForExistence(timeout: 5))
    }

    private func closeForm(with button: String) throws {
        app.buttons[button].tap()
        XCTAssertTrue(app.navigationBars["Edit payment"].waitForNonExistence(timeout: 5))
    }

    private func deletePayment() throws {
        try showRow()
        row.swipeLeft()
        app.buttons["Delete"].tap()
        XCTAssertTrue(row.waitForNonExistence(timeout: 5))
    }

    /// Scrolls down to the test's payment. The list only loads rows near the screen.
    private func showRow() throws {
        XCTAssertTrue(app.buttons["Add payment"].waitForExistence(timeout: 5))
        for _ in 0..<5 where !row.isHittable { app.swipeUp() }
        XCTAssertTrue(row.waitForExistence(timeout: 5))
    }

    private func scrollUp(to element: XCUIElement) {
        for _ in 0..<5 where !element.isHittable { app.swipeDown() }
    }

    /// Adds to the end of the field's current text, scrolling first if the keyboard covers it.
    private func type(_ text: String, into field: String) {
        let element = app.textFields[field]
        // Wait for a closing menu, as tapping a field that is off screen crashes the test runner.
        _ = element.wait(for: \.isHittable, toEqual: true, timeout: 2)
        let keyboard = app.keyboards.firstMatch
        // A field behind the keyboard still counts as hittable, but the tap would land on a key.
        if !element.isHittable || (keyboard.exists && element.frame.maxY > keyboard.frame.minY) {
            app.swipeUp()
        }
        XCTAssertTrue(element.wait(for: \.isHittable, toEqual: true, timeout: 5))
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
