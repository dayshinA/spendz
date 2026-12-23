import XCTest

/// Uses XCTest: under Swift Testing, every wait in a test gave up at once after about 30 seconds (Xcode 27.3).
@MainActor
final class PaymentUITests: XCTestCase {
    let app = XCUIApplication()
    let homeTitle = "Welcome, Sam"
    let paymentName = "Test \(UUID().uuidString.prefix(8))"

    override func setUp() async throws {
        continueAfterFailure = false
        // A new, empty store for each test, kept when the test relaunches the app.
        app.launchArguments = ["-testStore", "UITests-\(UUID().uuidString)"]
    }

    func testSetupAsksForANameAndAccountsOnlyOnce() throws {
        app.launch()
        XCTAssertTrue(app.buttons["Continue"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["Continue"].isEnabled)
        enterDetails()
        app.buttons["Revolut"].tap()
        app.buttons["Add account"].tap()
        nameAccount("Joint card")
        XCTAssertTrue(app.buttons["Joint card"].waitForExistence(timeout: 5))
        app.buttons["Finish"].tap()
        XCTAssertTrue(app.navigationBars[homeTitle].waitForExistence(timeout: 5))

        app.terminate()
        app.launch()
        XCTAssertTrue(app.navigationBars[homeTitle].waitForExistence(timeout: 5))
        app.buttons["Add payment"].tap()
        XCTAssertTrue(app.textFields["Name"].waitForExistence(timeout: 5))
        type(paymentName, into: "Name")
        type("12.5", into: "Amount")
        pick("Revolut", from: "Account")
        app.buttons["Save"].tap()
        try openDetails()
        XCTAssertTrue(app.staticTexts["Account, Revolut"].exists)
        app.terminate()
    }

    func testSettingsChangeTheNameAndDeletingAnAccountKeepsThePayment() throws {
        launchPastSetup()
        app.buttons["Add payment"].tap()
        XCTAssertTrue(app.textFields["Name"].waitForExistence(timeout: 5))
        type(paymentName, into: "Name")
        type("12.5", into: "Amount")
        app.buttons["Add account"].tap()
        nameAccount("Joint card")
        app.buttons["Save"].tap()

        app.buttons["Settings"].tap()
        XCTAssertTrue(app.navigationBars["Settings"].waitForExistence(timeout: 5))
        // Return closes the keyboard, which would cover the accounts.
        type("my\n", into: "Your name")
        app.swipeUp()
        app.buttons["Joint card"].swipeLeft()
        app.buttons["Delete"].tap()
        XCTAssertTrue(app.buttons["Joint card"].waitForNonExistence(timeout: 5))
        app.buttons["Done"].tap()
        XCTAssertTrue(app.navigationBars["Welcome, Sammy"].waitForExistence(timeout: 5))
        try showRow()
        app.terminate()
    }

    func testCurrencyIsSeparateFromTheCountry() throws {
        app.launch()
        enterDetails(country: "🇬🇭 Ghana")
        XCTAssertTrue(app.buttons["GCB Bank"].exists)
        app.buttons["Finish"].tap()
        try addPayment()
        XCTAssertTrue(row.label.contains("£12.50"))

        open(tab: "Home")
        app.buttons["Settings"].tap()
        XCTAssertTrue(app.navigationBars["Settings"].waitForExistence(timeout: 5))
        pick("Ghanaian cedi (GH₵)", from: "Currency")
        XCTAssertTrue(picker("Country").label.contains("Ghana"))
        app.buttons["Done"].tap()
        XCTAssertTrue(app.navigationBars["Settings"].waitForNonExistence(timeout: 5))
        try relaunch()
        XCTAssertTrue(row.label.contains("GH₵12.50"))
        app.terminate()
    }

    func testDeletingTheAccountWarnsThenReturnsToTheSetup() throws {
        launchPastSetup()
        try addPayment()
        open(tab: "Home")
        app.buttons["Settings"].tap()
        let delete = app.buttons["Delete my Spendz account"]
        XCTAssertTrue(app.navigationBars["Settings"].waitForExistence(timeout: 5))
        for _ in 0..<5 where !delete.isHittable { app.swipeUp() }

        delete.tap()
        XCTAssertTrue(app.alerts["Delete your Spendz account?"].waitForExistence(timeout: 5))
        app.alerts.buttons["Cancel"].tap()
        XCTAssertTrue(app.navigationBars["Settings"].exists)

        delete.tap()
        app.alerts.buttons["Delete everything"].tap()
        XCTAssertTrue(app.buttons["Continue"].waitForExistence(timeout: 5))
        app.terminate()

        launchPastSetup()
        XCTAssertTrue(app.staticTexts["No payments yet"].waitForExistence(timeout: 5))
        app.terminate()
    }

    func testAddedPaymentSurvivesRelaunchAndCanBeDeleted() throws {
        launchPastSetup()
        app.buttons["Add payment"].tap()
        XCTAssertTrue(app.buttons["Save"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["Save"].isEnabled)
        app.buttons["Cancel"].tap()

        try addPayment()
        try relaunch()
        try deletePayment()
        app.terminate()
    }

    func testDeletingFromTheDetailsReturnsToTheList() throws {
        launchPastSetup()
        try addPayment()

        try openDetails()
        app.swipeUp()
        app.buttons["Delete payment"].tap()
        app.buttons["Delete"].firstMatch.tap()
        XCTAssertTrue(app.navigationBars["Payments"].waitForExistence(timeout: 5))
        XCTAssertFalse(row.exists)
        app.terminate()
    }

    func testCancellingAnEditLeavesThePaymentUntouched() throws {
        launchPastSetup()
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
        app.terminate()
    }

    func testSavedEditsSurviveRelaunch() throws {
        launchPastSetup()
        try addPayment()

        try openPayment()
        type(" edited", into: "Name")
        type("9", into: "Amount")
        pick("Quarterly", from: "Frequency")
        pick("Bill", from: "Type")
        pick("Utilities", from: "Category")
        app.buttons["Add account"].tap()
        nameAccount("Joint card")
        XCTAssertTrue(picker("Account").label.contains("Joint card"))
        type("Off-peak", into: "Notes")
        try closeForm(with: "Save")

        try relaunch()
        XCTAssertTrue(row.label.contains("\(paymentName) edited"))
        try openPayment()
        XCTAssertEqual(app.textFields["Amount"].value as? String, "12.509")
        XCTAssertTrue(picker("Frequency").label.contains("Quarterly"))
        XCTAssertTrue(picker("Type").label.contains("Bill"))
        XCTAssertTrue(picker("Category").label.contains("Utilities"))
        XCTAssertTrue(picker("Account").label.contains("Joint card"))
        app.swipeUp()
        // A filled multi-line field no longer exposes its placeholder, so find it by value.
        XCTAssertTrue(app.textFields.matching(NSPredicate(format: "value == %@", "Off-peak")).firstMatch.exists)
        try closeForm(with: "Cancel")
        app.terminate()
    }

    func testWhatsLeftFollowsEveryPaymentChange() throws {
        launchPastSetup()
        let addIncome = app.buttons["Add monthly income"]
        XCTAssertTrue(addIncome.waitForExistence(timeout: 5))
        addIncome.tap()
        XCTAssertTrue(app.textFields["Monthly income"].waitForExistence(timeout: 5))
        type("2000", into: "Monthly income")
        app.buttons["Save"].tap()
        let start = try whatsLeft()
        XCTAssertEqual(start, 2000)
        let addPayday = app.buttons["Add payday"]
        addPayday.tap()
        XCTAssertTrue(app.navigationBars["Income"].waitForExistence(timeout: 5))
        pick("Day 1", from: "Payday")
        app.buttons["Save"].tap()
        XCTAssertTrue(addPayday.waitForNonExistence(timeout: 5))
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

        app.buttons["Edit income"].tap()
        app.buttons["Delete income"].tap()
        XCTAssertTrue(addIncome.waitForExistence(timeout: 5))
        app.terminate()
    }

    func testUpcomingPaymentsListAPaymentDueToday() throws {
        launchPastSetup()
        try addPayment()

        open(tab: "Upcoming")
        for period in ["This week", "This month"] {
            app.buttons[period].tap()
            XCTAssertTrue(row.waitForExistence(timeout: 5))
            XCTAssertTrue(row.label.contains("12.50"))
        }
        app.terminate()
    }

    func testCategoryBreakdownShowsThePaymentsCategory() throws {
        launchPastSetup()
        try addPayment()

        open(tab: "Insights")
        // New payments start in the Other category.
        let other = picker("Other, ")
        for _ in 0..<5 where !other.isHittable { app.swipeUp() }
        other.tap()
        XCTAssertTrue(app.navigationBars["Other"].waitForExistence(timeout: 5))
        for _ in 0..<5 where !row.isHittable { app.swipeUp() }
        XCTAssertTrue(row.exists)
        goBack()
        XCTAssertTrue(app.navigationBars["Insights"].waitForExistence(timeout: 5))
        app.terminate()
    }

    func testFlaggingAPaymentShowsItsSaving() throws {
        launchPastSetup()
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
        XCTAssertTrue(row.label.contains("Trial ends"))
        open(tab: "Home")
        picker("Flagged payments").tap()
        XCTAssertTrue(app.navigationBars["Flagged payments"].waitForExistence(timeout: 5))
        for _ in 0..<5 where !row.isHittable { app.swipeUp() }
        XCTAssertTrue(row.exists)
        XCTAssertTrue(savingRow("Yearly saving", "150.00").exists)
        XCTAssertTrue(app.descendants(matching: .any)["Open cancel page"].exists)
        goBack()
        XCTAssertTrue(app.navigationBars[homeTitle].waitForExistence(timeout: 5))
        app.terminate()
    }

    func testReminderCanBeTurnedOnAndStaysOn() throws {
        launchPastSetup()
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
        app.terminate()
    }

    func testChangingTheAmountAddsToThePriceHistory() throws {
        launchPastSetup()
        try addPayment()

        try openPayment()
        type(" edited", into: "Name")
        try closeForm(with: "Save")
        try openDetails()
        app.swipeUp()
        XCTAssertFalse(app.staticTexts["Price history"].exists)
        goBack()
        try openPayment()
        type("9", into: "Amount")
        try closeForm(with: "Save")

        try relaunch()
        XCTAssertTrue(row.label.contains("12.51"))
        try openDetails()
        app.swipeUp()
        XCTAssertTrue(app.staticTexts["Price history"].waitForExistence(timeout: 5))
        let oldPrice = app.staticTexts.matching(
            NSPredicate(format: "label BEGINSWITH %@ AND label CONTAINS %@", "Until ", "12.50")
        )
        XCTAssertEqual(oldPrice.count, 1)
        goBack()
        app.terminate()
    }

    func testLoggingMoneyUpdatesASavingsGoal() throws {
        launchPastSetup()
        picker("Savings goals").tap()
        app.buttons["Add goal"].tap()
        XCTAssertTrue(app.textFields["Name"].waitForExistence(timeout: 5))
        type("Holiday", into: "Name")
        type("600", into: "Target")
        app.buttons["Monthly amount"].tap()
        type("100", into: "Save each month")
        XCTAssertTrue(savingRow("Still to save", "600.00").waitForExistence(timeout: 5))
        app.buttons["Save"].tap()

        let goal = picker("Holiday")
        XCTAssertTrue(goal.waitForExistence(timeout: 5))
        goal.tap()
        XCTAssertTrue(app.navigationBars["Goal"].waitForExistence(timeout: 5))
        XCTAssertTrue(savingRow("Each month", "100.00").exists)
        XCTAssertFalse(app.buttons["Take money out"].isEnabled)

        logMoney("550", with: "Add money")
        XCTAssertTrue(savingRow("Still to save", "50.00").waitForExistence(timeout: 5))
        XCTAssertTrue(savingRow("Each month", "50.00").exists)
        logMoney("20", with: "Take money out")
        XCTAssertTrue(savingRow("Still to save", "70.00").waitForExistence(timeout: 5))

        app.terminate()
        app.launch()
        let card = picker("Savings goals")
        XCTAssertTrue(card.waitForExistence(timeout: 5))
        XCTAssertTrue(card.label.contains("530.00"))
        card.tap()
        goal.tap()
        let delete = app.buttons["Delete goal"]
        XCTAssertTrue(app.navigationBars["Goal"].waitForExistence(timeout: 5))
        // The list only loads rows near the screen.
        for _ in 0..<5 where !delete.isHittable { app.swipeUp() }
        delete.tap()
        app.buttons["Delete"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["No savings goals yet"].waitForExistence(timeout: 5))
        app.terminate()
    }

    func testAbleToSaveWarnsUntilTheGoalIsLinkedToItsPayment() throws {
        launchPastSetup()
        app.buttons["Add monthly income"].tap()
        XCTAssertTrue(app.textFields["Monthly income"].waitForExistence(timeout: 5))
        type("1000", into: "Monthly income")
        type("900", into: "Everyday spending")
        app.buttons["Save"].tap()
        XCTAssertEqual(try figure("Able to save each month"), 100)

        try addPayment()
        XCTAssertEqual(try figure("Able to save each month"), 87.5)
        picker("Savings goals").tap()
        app.buttons["Add goal"].tap()
        XCTAssertTrue(app.textFields["Name"].waitForExistence(timeout: 5))
        type("Holiday", into: "Name")
        type("600", into: "Target")
        app.buttons["Monthly amount"].tap()
        type("100", into: "Save each month")
        app.buttons["Save"].tap()
        let goal = picker("Holiday")
        XCTAssertTrue(goal.waitForExistence(timeout: 5))
        goBack()
        let warning = app.staticTexts["Your goals need £100.00 a month, £12.50 more than you can save."]
        XCTAssertTrue(warning.waitForExistence(timeout: 5))

        picker("Savings goals").tap()
        goal.tap()
        app.buttons["Edit"].tap()
        XCTAssertTrue(app.navigationBars["Edit goal"].waitForExistence(timeout: 5))
        picker("Paid in by").tap()
        app.buttons["\(paymentName), £12.50"].firstMatch.tap()
        app.buttons["Save"].tap()
        XCTAssertTrue(savingRow("Paid in by", paymentName).waitForExistence(timeout: 5))
        goBack()
        goBack()
        XCTAssertTrue(app.staticTexts["Covers the £87.50 a month your goals need"].waitForExistence(timeout: 5))
        XCTAssertFalse(warning.exists)
        app.terminate()
    }

    func testInsightsShowHowMuchSoonerCancellingReachesAGoal() throws {
        launchPastSetup()
        try addPayment()
        try openPayment()
        app.swipeUp()
        turnOn("Cancel soon")
        try closeForm(with: "Save")

        open(tab: "Home")
        let card = picker("Savings goals")
        for _ in 0..<5 where !card.isHittable { app.swipeUp() }
        card.tap()
        app.buttons["Add goal"].tap()
        XCTAssertTrue(app.textFields["Name"].waitForExistence(timeout: 5))
        type("Holiday", into: "Name")
        type("150", into: "Target")
        app.buttons["Monthly amount"].tap()
        type("12.5", into: "Save each month")
        app.buttons["Save"].tap()
        XCTAssertTrue(picker("Holiday").waitForExistence(timeout: 5))

        open(tab: "Insights")
        let goal = picker("Holiday")
        for _ in 0..<5 where !goal.isHittable { app.swipeUp() }
        XCTAssertTrue(goal.label.contains("Too soon to tell"))
        // The payment also costs 12.50 a month, so it halves the 12 months.
        XCTAssertTrue(goal.label.contains("6 months sooner"), goal.label)
        goal.tap()
        XCTAssertTrue(app.navigationBars["Goal"].waitForExistence(timeout: 5))
        logMoney("150", with: "Add money")
        goBack()
        XCTAssertTrue(app.navigationBars["Insights"].waitForExistence(timeout: 5))
        for _ in 0..<5 where !goal.isHittable { app.swipeUp() }
        XCTAssertTrue(goal.label.contains("Goal reached"))
        app.terminate()
    }

    func testCancellingAPaymentKeepsItOutOfTheTotalsUntilUndone() throws {
        launchPastSetup()
        try addPayment()

        try openDetails()
        tapWhenVisible("Mark as cancelled")
        XCTAssertTrue(app.navigationBars["Mark as cancelled"].waitForExistence(timeout: 5))
        app.buttons["Save"].tap()
        XCTAssertTrue(app.navigationBars["Mark as cancelled"].waitForNonExistence(timeout: 5))
        XCTAssertTrue(savingRow("Saved since cancelling", "0.00").waitForExistence(timeout: 5))
        goBack()

        try relaunch()
        XCTAssertTrue(row.label.contains("Cancelled "))
        XCTAssertTrue(app.staticTexts["Cancelled and ended"].exists)
        open(tab: "Home")
        XCTAssertTrue(savingRow("Payments", "0").waitForExistence(timeout: 5))
        XCTAssertTrue(savingRow("Monthly cost", "0.00").exists)
        open(tab: "Upcoming")
        XCTAssertFalse(row.exists)

        try openDetails()
        tapWhenVisible("Undo cancellation")
        XCTAssertTrue(app.buttons["Mark as cancelled"].waitForExistence(timeout: 5))
        goBack()
        XCTAssertFalse(row.label.contains("Cancelled "))
        open(tab: "Home")
        XCTAssertTrue(savingRow("Monthly cost", "12.50").waitForExistence(timeout: 5))
        app.terminate()
    }

    func testAnEndDateIsKeptAndTurnsOnTheReminder() throws {
        launchPastSetup()
        try addPayment()

        try openPayment()
        app.swipeUp()
        turnOn("Has an end date")
        allowNotifications()
        app.swipeUp()
        XCTAssertEqual(app.switches["Remind me"].firstMatch.value as? String, "1")
        try closeForm(with: "Save")

        try relaunch()
        XCTAssertTrue(row.label.contains("Ends on"))
        open(tab: "Home")
        XCTAssertTrue(savingRow("Monthly cost", "12.50").waitForExistence(timeout: 5))
        app.terminate()
    }

    func testPickingACommonPaymentFillsInTheFormAndCanBeChanged() throws {
        launchPastSetup()
        app.buttons["Add payment"].tap()
        XCTAssertTrue(app.textFields["Name"].waitForExistence(timeout: 5))
        app.buttons["Choose a common payment"].tap()
        XCTAssertTrue(app.navigationBars["Common payments"].waitForExistence(timeout: 5))
        let search = app.searchFields.firstMatch
        search.tap()
        search.typeText("netf")
        picker("Netflix").tap()

        XCTAssertTrue(app.navigationBars["New payment"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.textFields["Name"].value as? String, "Netflix")
        XCTAssertTrue(picker("Type").label.contains("Subscription"))
        XCTAssertTrue(picker("Category").label.contains("Entertainment"))
        XCTAssertFalse(app.buttons["Save"].isEnabled)
        type(" \(paymentName)", into: "Name")
        type("12.5", into: "Amount")
        pick("Bill", from: "Type")
        pick("Other", from: "Category")
        let link = app.textFields["Cancel page link"]
        for _ in 0..<5 where !link.isHittable { app.swipeUp() }
        XCTAssertEqual(link.value as? String, "https://www.netflix.com/cancelplan")
        // A long link sits under its label, so the middle of the row is above the text.
        link.coordinate(withNormalizedOffset: CGVector(dx: 0.95, dy: 0.8)).tap()
        link.typeText("?a=1")
        app.buttons["Save"].tap()
        XCTAssertTrue(app.navigationBars["New payment"].waitForNonExistence(timeout: 5))

        try relaunch()
        XCTAssertTrue(row.label.contains("Netflix \(paymentName)"))
        try openPayment()
        XCTAssertFalse(app.buttons["Choose a common payment"].exists)
        XCTAssertTrue(picker("Type").label.contains("Bill"))
        XCTAssertTrue(picker("Category").label.contains("Other"))
        for _ in 0..<5 where !link.isHittable { app.swipeUp() }
        XCTAssertEqual(link.value as? String, "https://www.netflix.com/cancelplan?a=1")
        try closeForm(with: "Cancel")
        app.terminate()
    }

    func testASharedPaymentCountsOnlyTheUsersShare() throws {
        launchPastSetup()
        try addPayment()

        try openPayment()
        turnOn("Shared with someone")
        // Half of 12.50 is filled in. A share has to be less than the amount.
        XCTAssertEqual(app.textFields["Your share"].value as? String, "6.25")
        let share = app.textFields["Your share"]
        let delete = XCUIKeyboardKey.delete.rawValue
        type(String(repeating: delete, count: 4) + "13", into: "Your share")
        XCTAssertEqual(share.value as? String, "13")
        XCTAssertTrue(app.buttons["Save"].wait(for: \.isEnabled, toEqual: false, timeout: 5))
        share.typeText(String(repeating: delete, count: 2) + "4")
        XCTAssertEqual(share.value as? String, "4")
        XCTAssertTrue(app.buttons["Save"].wait(for: \.isEnabled, toEqual: true, timeout: 5))
        try closeForm(with: "Save")

        try relaunch()
        XCTAssertTrue(row.label.contains("£4.00"))
        XCTAssertTrue(row.label.contains("of £12.50"))
        open(tab: "Home")
        XCTAssertTrue(savingRow("Monthly cost", "4.00").waitForExistence(timeout: 5))
        try openDetails()
        XCTAssertTrue(savingRow("Your share", "4.00").exists)
        app.terminate()
    }

    private func tapWhenVisible(_ name: String) {
        let button = app.buttons[name]
        for _ in 0..<5 where !button.isHittable { app.swipeUp() }
        button.tap()
    }

    private func logMoney(_ amount: String, with button: String) {
        app.buttons[button].tap()
        XCTAssertTrue(app.navigationBars[button].waitForExistence(timeout: 5))
        type(amount, into: "Amount")
        app.buttons["Save"].tap()
        XCTAssertTrue(app.navigationBars[button].waitForNonExistence(timeout: 5))
    }

    private func launchPastSetup() {
        app.launch()
        enterDetails()
        app.buttons["Finish"].tap()
        XCTAssertTrue(app.navigationBars[homeTitle].waitForExistence(timeout: 5))
    }

    /// Fills in the first two setup screens and opens the accounts one. Amounts are always in pounds.
    private func enterDetails(country: String = "🇬🇧 United Kingdom") {
        XCTAssertTrue(app.textFields["Your name"].waitForExistence(timeout: 5))
        type("Sam", into: "Your name")
        app.buttons["Continue"].firstMatch.tap()
        XCTAssertTrue(app.buttons["Next"].waitForExistence(timeout: 5))
        pick(country, from: "Country")
        pick("British pound (£)", from: "Currency")
        app.buttons["Next"].tap()
        XCTAssertTrue(app.buttons["Finish"].waitForExistence(timeout: 5))
    }

    private func nameAccount(_ name: String) {
        let field = app.alerts.textFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.typeText(name)
        app.alerts.buttons["Save account"].tap()
        XCTAssertTrue(app.alerts.firstMatch.waitForNonExistence(timeout: 5))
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

    /// Reads the amount at the end of a line on the Home tab's balance card.
    private func figure(_ title: String) throws -> Decimal {
        open(tab: "Home")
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

    private func open(tab: String) {
        let button = app.tabBars.buttons[tab]
        XCTAssertTrue(button.waitForExistence(timeout: 5))
        button.tap()
        XCTAssertTrue(app.navigationBars[tab == "Home" ? homeTitle : tab].waitForExistence(timeout: 5))
    }

    private func goBack() {
        app.navigationBars.buttons["BackButton"].tap()
    }

    private func openDetails() throws {
        try showRow()
        row.tap()
        XCTAssertTrue(app.navigationBars["Payment"].waitForExistence(timeout: 5))
    }

    /// Opens the payment's details, then its form.
    private func openPayment() throws {
        try openDetails()
        app.buttons["Edit"].tap()
        XCTAssertTrue(app.navigationBars["Edit payment"].waitForExistence(timeout: 5))
    }

    /// Closes the form, then goes back from the details to the list.
    private func closeForm(with button: String) throws {
        app.buttons[button].tap()
        XCTAssertTrue(app.navigationBars["Edit payment"].waitForNonExistence(timeout: 5))
        goBack()
        XCTAssertTrue(app.navigationBars["Payments"].waitForExistence(timeout: 5))
    }

    private func deletePayment() throws {
        try showRow()
        row.swipeLeft()
        app.buttons["Delete"].tap()
        XCTAssertTrue(row.waitForNonExistence(timeout: 5))
    }

    /// Scrolls down to the test's payment on the Payments tab. The list only loads rows near the screen.
    private func showRow() throws {
        open(tab: "Payments")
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
            // A swipe can carry the field past the top of a long form.
            // One behind the navigation bar still counts as hittable, but the tap would land on the bar.
            let isInView = element.wait(for: \.isHittable, toEqual: true, timeout: 2)
            if !isInView || element.frame.minY < app.navigationBars.firstMatch.frame.maxY {
                app.swipeDown(velocity: .slow)
            }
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
