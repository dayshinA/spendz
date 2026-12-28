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
        // The setup then suggests the UK and pounds, so tests don't have to pick them.
        app.launchArguments += ["-AppleLocale", "en_GB"]
        // The guides would cover the screens of every test but their own.
        app.launchArguments += ["-skipGuides", "YES"]
    }

    func testSetupAsksForANameAndAccountsOnlyOnce() throws {
        app.launch()
        XCTAssertTrue(app.staticTexts["Every payment in one place"].appears())
        app.buttons["Next"].tap()
        XCTAssertTrue(app.staticTexts["Know what's left"].appears())
        app.buttons["Next"].tap()
        XCTAssertTrue(app.buttons["Get started"].appears())
        app.buttons["Get started"].tap()
        XCTAssertTrue(app.buttons["Continue"].appears())
        XCTAssertFalse(app.buttons["Continue"].isEnabled)
        enterDetails()
        app.buttons["Revolut"].tap()
        app.buttons["Add account"].tap()
        nameAccount("Joint card")
        // Finishing without a balance is fine.
        XCTAssertTrue(app.buttons["Joint card, Add balance"].appears())
        app.buttons["Finish"].tap()
        XCTAssertTrue(app.buttons["Skip tour"].appears())
        app.buttons["Skip tour"].tap()
        XCTAssertTrue(app.navigationBars[homeTitle].appears())

        app.terminate()
        app.launch()
        XCTAssertTrue(app.navigationBars[homeTitle].appears())
        app.buttons["Add payment"].tap()
        XCTAssertTrue(app.textFields["Name"].appears())
        type(paymentName, into: "Name")
        type("12.5", into: "Amount")
        pick("Revolut", from: "Account")
        app.buttons["Save"].tap()
        try openDetails()
        XCTAssertTrue(app.staticTexts["Account, Revolut"].exists)
        app.terminate()
    }

    func testTheTourRunsOnceAndCanBeTakenAgain() throws {
        app.launch()
        XCTAssertTrue(app.buttons["Skip"].appears())
        app.buttons["Skip"].tap()
        enterDetails()
        app.buttons["Finish"].tap()
        followTour()

        app.terminate()
        app.launch()
        XCTAssertTrue(app.buttons["Settings"].appears())
        XCTAssertFalse(app.buttons["Skip tour"].waitForExistence(timeout: 2))
        app.buttons["Settings"].tap()
        tapWhenVisible("Take the tour again")
        followTour()
        app.terminate()
    }

    func testScreensExplainThemselvesOnceAndFiguresSayHowTheyAreCalculated() throws {
        app.launchArguments.removeLast(2)
        launchPastSetup()
        app.buttons["Add income"].tap()
        // Opens by itself the first time, over a sheet.
        XCTAssertTrue(app.staticTexts["Your income's details"].appears())
        app.buttons["Got it"].tap()
        XCTAssertTrue(app.buttons["Got it"].disappears())
        type("2000", into: "Amount")
        app.buttons["Save"].tap()
        XCTAssertEqual(try whatsLeft(), 2000)

        app.buttons["How is this calculated?"].firstMatch.tap()
        XCTAssertTrue(savingRow("Work", "2,000.00").appears())
        app.buttons["Done"].tap()
        XCTAssertTrue(app.buttons["Done"].disappears())

        // Not a second time, unless asked for.
        app.buttons["Edit income"].tap()
        XCTAssertTrue(app.staticTexts["The money you get"].appears())
        app.buttons["Got it"].tap()
        XCTAssertTrue(app.buttons["Got it"].disappears())
        app.buttons["Add income"].tap()
        XCTAssertTrue(app.textFields["Amount"].appears())
        XCTAssertFalse(app.buttons["Got it"].waitForExistence(timeout: 2))
        // The list behind the form has one too, which can't be tapped.
        let about = app.buttons.matching(identifier: "About this screen").allElementsBoundByIndex
        try XCTUnwrap(about.first(where: \.isHittable)).tap()
        XCTAssertTrue(app.staticTexts["Your income's details"].appears())
        XCTAssertFalse(app.buttons["Stop explaining new screens"].exists)
        app.buttons["Got it"].tap()
        XCTAssertTrue(app.buttons["Got it"].disappears())
        app.buttons["Cancel"].tap()
        goBack()

        picker("Savings goals").tap()
        XCTAssertTrue(app.staticTexts["Things you're saving for"].appears())
        app.buttons["Stop explaining new screens"].tap()
        XCTAssertTrue(app.buttons["Got it"].disappears())
        app.buttons["Add goal"].tap()
        XCTAssertTrue(app.textFields["Name"].appears())
        XCTAssertFalse(app.buttons["Got it"].waitForExistence(timeout: 2))
        app.terminate()
    }

    func testDeletingTheAccountWarnsThenReturnsToTheIntroduction() throws {
        launchPastSetup()
        try addPayment()
        open(tab: "Home")
        app.buttons["Settings"].tap()
        let delete = app.buttons["Delete my Spendz account"]
        XCTAssertTrue(app.navigationBars["Settings"].appears())
        for _ in 0..<5 where !delete.isHittable { app.swipeUp() }

        delete.tap()
        XCTAssertTrue(app.alerts["Delete your Spendz account?"].appears())
        app.alerts.buttons["Cancel"].tap()
        XCTAssertTrue(app.navigationBars["Settings"].exists)

        delete.tap()
        app.alerts.buttons["Delete everything"].tap()
        XCTAssertTrue(app.buttons["Skip"].appears())
        app.terminate()

        launchPastSetup()
        XCTAssertTrue(app.staticTexts["No payments yet"].appears())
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

    func testTheEndOfAScreenScrollsClearOfTheTabBar() throws {
        launchPastSetup()
        // At its full size, before scrolling shrinks it.
        let barTop = tabBar.frame.minY
        try addPayment()
        open(tab: "Home")
        for _ in 0..<3 { app.swipeUp() }
        let lastTool = app.buttons["Statement check-up, Has a price changed?"]
        XCTAssertTrue(lastTool.appears())
        XCTAssertLessThan(lastTool.frame.maxY, barTop)
        app.terminate()
    }

    func testWhatsLeftFollowsEveryPaymentChange() throws {
        launchPastSetup()
        let addIncome = app.buttons["Add income"]
        XCTAssertTrue(addIncome.appears())
        addIncome.tap()
        XCTAssertTrue(app.textFields["Amount"].appears())
        type("2000", into: "Amount")
        app.buttons["Save"].tap()
        let start = try whatsLeft()
        XCTAssertEqual(start, 2000)
        let addPayday = app.buttons["Add payday"]
        addPayday.tap()
        XCTAssertTrue(app.navigationBars["Income"].appears())
        pick("Day 1", from: "Payday")
        app.buttons["Save"].tap()
        XCTAssertTrue(addPayday.disappears())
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

        // One-off money shows as extra and leaves the monthly figure alone.
        app.buttons["Edit income"].tap()
        XCTAssertTrue(picker("Work, ").appears())
        addIncome.tap()
        XCTAssertTrue(app.buttons["One-off"].appears())
        app.buttons["One-off"].tap()
        type("Aunt", into: "Name")
        type("50", into: "Amount")
        app.buttons["Save"].tap()
        XCTAssertTrue(picker("Aunt").appears())
        goBack()
        XCTAssertTrue(app.staticTexts["+£50.00 extra this month"].appears())
        XCTAssertEqual(try whatsLeft(), start)

        app.buttons["Edit income"].tap()
        XCTAssertTrue(picker("Work, ").appears())
        picker("Work, ").tap()
        tapWhenVisible("Delete income")
        XCTAssertTrue(picker("Work, ").disappears())
        goBack()
        XCTAssertTrue(app.staticTexts["What's left each month?"].appears())
        app.terminate()
    }

    func testLoggingMoneyUpdatesASavingsGoal() throws {
        launchPastSetup()
        picker("Savings goals").tap()
        app.buttons["Add goal"].tap()
        XCTAssertTrue(app.textFields["Name"].appears())
        type("Holiday", into: "Name")
        type("600", into: "Target")
        app.buttons["Monthly amount"].tap()
        type("100", into: "Save each month")
        XCTAssertTrue(savingRow("Still to save", "600.00").appears())
        app.buttons["Save"].tap()

        let goal = picker("Holiday")
        XCTAssertTrue(goal.appears())
        goal.tap()
        XCTAssertTrue(app.navigationBars["Goal"].appears())
        XCTAssertTrue(savingRow("Each month", "100.00").exists)
        XCTAssertFalse(app.buttons["Take money out"].isEnabled)

        logMoney("550", with: "Add money")
        XCTAssertTrue(savingRow("Still to save", "50.00").appears())
        XCTAssertTrue(savingRow("Each month", "50.00").exists)
        logMoney("20", with: "Take money out")
        XCTAssertTrue(savingRow("Still to save", "70.00").appears())

        app.terminate()
        app.launch()
        let card = picker("Savings goals")
        XCTAssertTrue(card.appears())
        XCTAssertTrue(card.label.contains("530.00"))
        card.tap()
        goal.tap()
        let delete = app.buttons["Delete goal"]
        XCTAssertTrue(app.navigationBars["Goal"].appears())
        // The list only loads rows near the screen.
        for _ in 0..<5 where !delete.isHittable { app.swipeUp() }
        delete.tap()
        app.buttons["Delete"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["No savings goals yet"].appears())
        app.terminate()
    }

    func testTheBalanceIsFollowedUntilPaydayAndOnlyASavedOneIsKept() throws {
        launchPastSetup()
        tapWhenVisible("Will I make it to payday?, Check today's balance")
        XCTAssertTrue(app.staticTexts["When's payday?"].appears())
        goBack()
        scrollUp(to: app.buttons["Add income"])
        app.buttons["Add income"].tap()
        XCTAssertTrue(app.textFields["Amount"].appears())
        type("2000", into: "Amount")
        pick("Day 1", from: "Payday")
        app.buttons["Save"].tap()
        // Due today, so it is always before payday.
        try addPayment()
        open(tab: "Home")

        tapWhenVisible("Will I make it to payday?, Check today's balance")
        XCTAssertTrue(app.textFields["Balance today"].appears())
        type("10", into: "Balance today")
        XCTAssertTrue(savingRow("Lowest point", "-£2.50").appears())
        XCTAssertTrue(savingRow("You'd be up to", "£2.50 short").appears())
        turnOn("Today's payments have left")
        XCTAssertTrue(savingRow("Lowest point", "£10.00").appears())
        XCTAssertTrue(app.staticTexts["You'd make it to payday"].appears())

        goBack()
        tapWhenVisible("Will I make it to payday?, Check today's balance")
        XCTAssertTrue(app.textFields["Balance today"].appears())
        XCTAssertEqual(app.textFields["Balance today"].value as? String, "Balance today")

        // A saved balance is kept, and the check starts from it.
        goBack()
        tapWhenVisible("Account balances, What's in each account today")
        XCTAssertTrue(app.buttons["Add account"].appears())
        app.buttons["Add account"].tap()
        nameAccount("Barclays")
        XCTAssertTrue(app.buttons["Add balance, Barclays"].appears())
        app.buttons["Add balance, Barclays"].tap()
        XCTAssertTrue(app.textFields["Balance today"].appears())
        type("100", into: "Balance today")
        app.buttons["Save"].tap()
        XCTAssertTrue(app.buttons["Change, Barclays"].appears())
        goBack()
        tapWhenVisible("Will I make it to payday?, Check today's balance")
        XCTAssertTrue(savingRow("Lowest point", "£87.50").appears())
        XCTAssertFalse(app.textFields["Balance today"].exists)
        goBack()
        XCTAssertEqual(try figure("Safe to spend"), 87.5)

        // Less than the payment, so Home warns about the account.
        tapWhenVisible("Account balances, What's in each account today")
        app.buttons["Change, Barclays"].tap()
        XCTAssertTrue(app.textFields["Balance today"].appears())
        app.textFields["Balance today"].tap()
        app.textFields["Balance today"].typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 10) + "10")
        app.buttons["Save"].tap()
        XCTAssertTrue(savingRow("Barclays will be", "£2.50 short today").appears())
        goBack()
        XCTAssertEqual(try figure("Safe to spend"), -2.5)
        XCTAssertTrue(app.buttons.matching(
            NSPredicate(format: "label CONTAINS %@", "Barclays will be £2.50 short today")
        ).firstMatch.exists)
        app.terminate()
    }

    func testTheCalculatorTriesNumbersAndCanStartAGoal() throws {
        launchPastSetup()
        app.buttons["Add income"].tap()
        XCTAssertTrue(app.textFields["Amount"].appears())
        type("2000", into: "Amount")
        app.buttons["Save"].tap()
        XCTAssertEqual(try whatsLeft(), 2000)

        tapWhenVisible("Calculator, Can I afford this?")
        XCTAssertTrue(app.navigationBars["Calculator"].appears())
        type("45", into: "Price")
        XCTAssertTrue(savingRow("Left each month", "1,955.00").appears())

        app.buttons["New pay"].tap()
        type("1500", into: "New amount")
        XCTAssertTrue(savingRow("Left each month", "1,500.00").appears())

        app.buttons["Save up"].tap()
        type("600", into: "Target")
        app.buttons["Monthly amount"].tap()
        type("100", into: "Save each month")
        tapWhenVisible("Make this a savings goal")
        XCTAssertTrue(app.navigationBars["New goal"].appears())
        type("Holiday", into: "Name")
        app.buttons["Save"].tap()
        XCTAssertTrue(app.navigationBars["New goal"].disappears())
        XCTAssertFalse(savingRow("Still to save", "600.00").exists)

        goBack()
        XCTAssertEqual(try whatsLeft(), 2000)
        let card = picker("Savings goals")
        XCTAssertTrue(card.appears())
        XCTAssertTrue(card.label.contains("600.00"))
        app.terminate()
    }

    func testCancellingAPaymentKeepsItOutOfTheTotalsUntilUndone() throws {
        launchPastSetup()
        try addPayment()

        try openDetails()
        tapWhenVisible("Mark as cancelled")
        XCTAssertTrue(app.navigationBars["Mark as cancelled"].appears())
        app.buttons["Save"].tap()
        XCTAssertTrue(app.navigationBars["Mark as cancelled"].disappears())
        XCTAssertTrue(savingRow("Saved since cancelling", "0.00").appears())
        goBack()

        try relaunch()
        XCTAssertTrue(row.label.contains("Cancelled "))
        XCTAssertTrue(app.staticTexts["Cancelled and ended"].exists)
        XCTAssertTrue(savingRow("Payments", "0").appears())
        XCTAssertTrue(savingRow("Monthly cost", "0.00").exists)
        open(tab: "Upcoming")
        XCTAssertFalse(row.exists)

        try openDetails()
        tapWhenVisible("Undo cancellation")
        XCTAssertTrue(app.buttons["Mark as cancelled"].appears())
        goBack()
        XCTAssertFalse(row.label.contains("Cancelled "))
        XCTAssertTrue(savingRow("Monthly cost", "12.50").appears())
        open(tab: "Upcoming")
        XCTAssertTrue(row.appears())
        open(tab: "Insights")
        // New payments start in the Other category.
        XCTAssertTrue(picker("Other, ").appears())
        app.buttons["Income"].tap()
        XCTAssertTrue(app.staticTexts["No income to show"].appears())
        app.buttons["Savings"].tap()
        XCTAssertTrue(app.staticTexts["No savings yet"].appears())
        XCTAssertTrue(picker("Year ahead").exists)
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
        XCTAssertTrue(savingRow("Monthly cost", "4.00").appears())
        try openDetails()
        XCTAssertTrue(savingRow("Your share", "4.00").exists)
        app.terminate()
    }

    func testImportingAStatementAddsOnlyTheTickedPayments() throws {
        // No day is above the 12th, so the date order has to be asked.
        let rows = ["05/01/2026", "05/02/2026", "05/03/2026"].flatMap {
            ["\($0),NETFLIX.COM 866579,-9.99", "\($0),ACME GYM,-20.00"]
        }
        let file = Data((["Date,Description,Amount"] + rows).joined(separator: "\n").utf8)
        // Encoded, as line breaks don't survive in a launch argument.
        app.launchArguments += ["-testStatement", file.base64EncodedString()]
        launchPastSetup()
        app.buttons["Add payment"].tap()
        XCTAssertTrue(app.buttons["Import a bank statement"].appears())
        app.buttons["Import a bank statement"].tap()
        // The button only responds once the screen has finished sliding in.
        XCTAssertTrue(app.navigationBars["Import a statement"].appears())
        XCTAssertTrue(app.buttons["Choose files"].wait(for: \.isHittable, toEqual: true, timeout: 5))
        app.buttons["Choose files"].tap()

        XCTAssertTrue(app.navigationBars["Check the statement"].appears())
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "5 January 2026")).firstMatch.exists)
        tapWhenVisible("Find payments")
        XCTAssertTrue(app.buttons["Add 2"].appears())
        app.switches["Add Acme Gym"].tap()
        XCTAssertTrue(app.buttons["Add 1"].appears())
        picker("Netflix").tap()
        XCTAssertTrue(app.navigationBars["Correct payment"].appears())
        type(" Family", into: "Name")
        goBack()
        XCTAssertTrue(app.buttons["Add 1"].appears())
        app.buttons["Add 1"].tap()

        XCTAssertTrue(app.navigationBars[homeTitle].appears())
        open(tab: "Payments")
        XCTAssertTrue(picker("Netflix Family").appears())
        XCTAssertTrue(picker("Netflix Family").label.contains("9.99"))
        XCTAssertFalse(app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Acme Gym")).firstMatch.exists)
        app.terminate()
    }

    func testAStatementCheckUpChangesOnlyWhatIsTicked() throws {
        // Dated a month ago, when the test's payment was last due. The month's name leaves nothing to ask about.
        let format = Date.FormatStyle(locale: Locale(identifier: "en_GB")).day(.twoDigits).month(.abbreviated).year()
        let calendar = Calendar.current
        let due = try XCTUnwrap(calendar.date(byAdding: .month, value: -1, to: .now))
        let rows = try [(-10, "CAFE,-4.10"), (0, "\(paymentName),-15.00"), (10, "CAFE,-4.30")].map { days, row in
            "\(try XCTUnwrap(calendar.date(byAdding: .day, value: days, to: due)).formatted(format)),\(row)"
        }
        let file = Data((["Date,Description,Amount"] + rows).joined(separator: "\n").utf8)
        app.launchArguments += ["-testStatement", file.base64EncodedString()]
        launchPastSetup()
        try addPayment()

        open(tab: "Home")
        tapWhenVisible("Statement check-up, Has a price changed?")
        XCTAssertTrue(app.navigationBars["Statement check-up"].appears())
        XCTAssertTrue(app.buttons["Choose files"].wait(for: \.isHittable, toEqual: true, timeout: 5))
        app.buttons["Choose files"].tap()
        XCTAssertTrue(app.navigationBars["Check-up"].appears())
        XCTAssertTrue(app.buttons["Save 1"].appears())
        let tick = app.switches.matching(NSPredicate(format: "label BEGINSWITH %@", paymentName)).firstMatch
        XCTAssertTrue(tick.label.contains("15.00"))
        tick.coordinate(withNormalizedOffset: CGVector(dx: 0.93, dy: 0.5)).tap()
        XCTAssertTrue(app.buttons["Done"].appears())
        tick.coordinate(withNormalizedOffset: CGVector(dx: 0.93, dy: 0.5)).tap()
        XCTAssertTrue(app.buttons["Save 1"].appears())
        app.buttons["Save 1"].tap()

        XCTAssertTrue(app.navigationBars[homeTitle].appears())
        try openDetails()
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "15.00")).firstMatch.exists)
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "12.50")).firstMatch.exists)
        app.terminate()
    }

    func testImportingAScreenshotNeedsTheMissingDetails() throws {
        let size = CGSize(width: 390, height: 400)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 2
        let image = UIGraphicsImageRenderer(size: size, format: format).pngData { context in
            UIColor.white.setFill()
            context.fill(CGRect(origin: .zero, size: size))
            let attributes = [NSAttributedString.Key.font: UIFont.systemFont(ofSize: 17)]
            for (name, amount, y) in [("Netflix", "£9.99", 100.0), ("Acme Gym", "£20.00", 180)] {
                name.draw(at: CGPoint(x: 20, y: y), withAttributes: attributes)
                amount.draw(at: CGPoint(x: 300, y: y), withAttributes: attributes)
            }
        }
        app.launchArguments += ["-testScreenshot", image.base64EncodedString()]
        launchPastSetup()
        app.buttons["Add payment"].tap()
        XCTAssertTrue(app.buttons["Import from a screenshot"].appears())
        app.buttons["Import from a screenshot"].tap()
        XCTAssertTrue(app.navigationBars["Import from a screenshot"].appears())
        XCTAssertTrue(app.buttons["Choose screenshots"].wait(for: \.isHittable, toEqual: true, timeout: 5))
        app.buttons["Choose screenshots"].tap()

        XCTAssertTrue(app.buttons["Add 2"].waitForExistence(timeout: 20))
        XCTAssertFalse(app.buttons["Add 2"].isEnabled)
        app.switches["Add Acme Gym"].tap()
        XCTAssertTrue(app.buttons["Add 1"].appears())
        XCTAssertFalse(app.buttons["Add 1"].isEnabled)
        pick("Monthly", from: "Set missing frequencies")
        XCTAssertTrue(picker("Netflix, Needs a date").appears())
        picker("Netflix").tap()
        XCTAssertTrue(picker("Payment date").appears())
        picker("Payment date").tap()
        goBack()
        XCTAssertTrue(app.buttons["Add 1"].wait(for: \.isEnabled, toEqual: true, timeout: 5))
        app.buttons["Add 1"].tap()

        XCTAssertTrue(app.navigationBars[homeTitle].appears())
        open(tab: "Payments")
        XCTAssertTrue(picker("Netflix").appears())
        XCTAssertFalse(app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Acme Gym")).firstMatch.exists)
        app.terminate()
    }

    private func followTour() {
        let titles = [
            "See what's left", "Add your payments", "Save for something", "Check before you spend", "All your payments",
            "What's coming up", "Where your money goes", "Change your details",
        ]
        var frames: [String: CGRect] = [:]
        for title in titles {
            XCTAssertTrue(app.staticTexts[title].appears(), title)
            frames[title] = app.staticTexts[title].frame
            app.buttons[title == titles.last ? "Done" : "Next"].tap()
        }
        XCTAssertTrue(app.navigationBars[homeTitle].appears())
        XCTAssertTrue(app.buttons["Add payment"].isHittable)
        // The tour hides everything else from tests, so compare with the buttons once it is over.
        XCTAssertGreaterThan(frames["Add your payments"]?.minY ?? 0, app.buttons["Add payment"].frame.maxY)
        XCTAssertGreaterThan(frames["Change your details"]?.minY ?? 0, app.buttons["Settings"].frame.maxY)
        XCTAssertLessThan(frames["All your payments"]?.maxY ?? .infinity, tabBar.frame.minY)
    }

    private func tapWhenVisible(_ name: String) {
        let button = app.buttons[name]
        for _ in 0..<5 where !button.isHittable { app.swipeUp() }
        button.tap()
    }

    private func logMoney(_ amount: String, with button: String) {
        app.buttons[button].tap()
        XCTAssertTrue(app.navigationBars[button].appears())
        type(amount, into: "Amount")
        app.buttons["Save"].tap()
        XCTAssertTrue(app.navigationBars[button].disappears())
    }

    private func launchPastSetup() {
        app.launch()
        XCTAssertTrue(app.buttons["Skip"].appears())
        app.buttons["Skip"].tap()
        enterDetails()
        app.buttons["Finish"].tap()
        XCTAssertTrue(app.buttons["Skip tour"].appears())
        app.buttons["Skip tour"].tap()
        XCTAssertTrue(app.navigationBars[homeTitle].appears())
    }

    /// Fills in the first two setup screens and opens the accounts one.
    private func enterDetails() {
        XCTAssertTrue(app.textFields["Your name"].appears())
        type("Sam", into: "Your name")
        app.buttons["Continue"].firstMatch.tap()
        XCTAssertTrue(app.buttons["Next"].appears())
        app.buttons["Next"].tap()
        XCTAssertTrue(app.buttons["Finish"].appears())
    }

    private func nameAccount(_ name: String) {
        let field = app.alerts.textFields.firstMatch
        XCTAssertTrue(field.appears())
        field.typeText(name)
        app.alerts.buttons["Save account"].tap()
        XCTAssertTrue(app.alerts.firstMatch.disappears())
    }

    private func turnOn(_ name: String) {
        let toggle = app.switches[name].firstMatch
        XCTAssertTrue(toggle.appears())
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

    /// Reads the amount at the end of a line at the top of the Home tab.
    private func figure(_ title: String) throws -> Decimal {
        open(tab: "Home")
        let figure = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", title)).firstMatch
        scrollUp(to: figure)
        XCTAssertTrue(figure.appears())
        // The payday line has a date before its amount.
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
        XCTAssertTrue(app.textFields["Name"].appears())
        type(paymentName, into: "Name")
        type("12.5", into: "Amount")
        app.buttons["Save"].tap()
        XCTAssertTrue(app.navigationBars["New payment"].disappears())
        try showRow()
    }

    /// The app's own bar, which tests don't see as one of the system's `tabBars`.
    private var tabBar: XCUIElement { app.otherElements["Tab bar"] }

    private func open(tab: String) {
        let button = tabBar.buttons[tab].firstMatch
        XCTAssertTrue(button.appears())
        button.tap()
        XCTAssertTrue(app.navigationBars[tab == "Home" ? homeTitle : tab].appears())
    }

    private func goBack() {
        app.navigationBars.buttons["BackButton"].tap()
    }

    private func openDetails() throws {
        try showRow()
        row.tap()
        XCTAssertTrue(app.navigationBars["Payment"].appears())
    }

    /// Opens the payment's details, then its form.
    private func openPayment() throws {
        try openDetails()
        app.buttons["Edit"].tap()
        XCTAssertTrue(app.navigationBars["Edit payment"].appears())
    }

    /// Closes the form, then goes back from the details to the list.
    private func closeForm(with button: String) throws {
        app.buttons[button].tap()
        XCTAssertTrue(app.navigationBars["Edit payment"].disappears())
        goBack()
        XCTAssertTrue(app.navigationBars["Payments"].appears())
    }

    private func deletePayment() throws {
        try showRow()
        row.swipeLeft()
        app.buttons["Delete"].tap()
        XCTAssertTrue(row.disappears())
    }

    /// Scrolls down to the test's payment on the Payments tab. The list only loads rows near the screen.
    private func showRow() throws {
        open(tab: "Payments")
        for _ in 0..<5 where !row.isHittable { app.swipeUp() }
        XCTAssertTrue(row.appears())
    }

    private func scrollUp(to element: XCUIElement) {
        for _ in 0..<5 where !element.isHittable { app.swipeDown() }
    }

    /// Adds to the end of the field's current text, scrolling first if the keyboard covers it.
    private func type(_ text: String, into field: String) {
        let element = app.textFields[field]
        // Wait for a closing menu, as tapping a field that is off screen crashes the test runner.
        if !element.isHittable { _ = element.wait(for: \.isHittable, toEqual: true, timeout: 2) }
        scrollClear(to: element)
        XCTAssertTrue(element.isHittable || element.wait(for: \.isHittable, toEqual: true, timeout: 5))
        element.coordinate(withNormalizedOffset: CGVector(dx: 0.95, dy: 0.5)).tap()
        element.typeText(text)
    }

    /// Scrolls until the field is between the navigation bar and the keyboard.
    /// One behind either still counts as hittable, but the tap would land on the bar or a key.
    private func scrollClear(to field: XCUIElement) {
        let bar = app.navigationBars.firstMatch
        let keyboard = app.keyboards.firstMatch
        for _ in 0..<10 {
            let top = bar.exists ? bar.frame.maxY : 0
            let bottom = keyboard.exists ? keyboard.frame.minY : app.frame.maxY
            var distance: CGFloat = -200
            if field.exists {
                if field.frame.minY >= top && field.frame.maxY <= bottom { return }
                // Drags only as far as needed, as a full swipe can carry the field past the other side.
                distance = min(max((top + bottom) / 2 - field.frame.midY, -200), 200)
            }
            let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.35))
            let end = start.withOffset(CGVector(dx: 0, dy: distance))
            start.press(forDuration: 0.05, thenDragTo: end, withVelocity: .default, thenHoldForDuration: 0.1)
        }
    }

    private func picker(_ name: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", name)).firstMatch
    }

    private func pick(_ option: String, from name: String) {
        picker(name).tap()
        app.buttons[option].firstMatch.tap()
    }
}

/// `waitForExistence` takes a second even when the element is already there, so these look first.
@MainActor
private extension XCUIElement {
    func appears() -> Bool {
        exists || waitForExistence(timeout: 5)
    }

    func disappears() -> Bool {
        !exists || waitForNonExistence(timeout: 5)
    }
}
