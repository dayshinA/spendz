import Foundation

/// What each sub screen and sheet is for. Shown the first time one opens, and from its ? button after that.
/// The import screens have no guide, as they explain themselves.
enum ScreenGuide: String, CaseIterable {
    case paymentForm, commonPayments, statementQuestions, foundPayments, correctPayment
    case paymentDetail, cancelPayment, categoryPayments, flaggedPayments
    case incomes, incomeForm, everydaySpending, ableToSave
    case savingsGoals, goalDetail, goalForm, logMoney, savingsOffer
    case insights, yearAhead, calculator, paydayForecast, statementCheck, statementNames, settings
    case accountBalances, accountForm, whereYouStand

    struct Point: Identifiable {
        let systemImage: String
        let title: LocalizedStringResource
        let text: LocalizedStringResource

        var id: String { title.key }
    }

    var title: LocalizedStringResource {
        switch self {
        case .paymentForm: "Your payment's details"
        case .commonPayments: "Pick a common payment"
        case .statementQuestions: "Help Spendz read your file"
        case .foundPayments: "Choose what to add"
        case .correctPayment: "Fix a payment"
        case .paymentDetail: "Everything about one payment"
        case .cancelPayment: "Keep a record of cancelling"
        case .categoryPayments: "One category's payments"
        case .flaggedPayments: "Payments you may want to cancel"
        case .incomes: "The money you get"
        case .incomeForm: "Your income's details"
        case .everydaySpending: "What you spend day to day"
        case .ableToSave: "What you can put aside"
        case .savingsGoals: "Things you're saving for"
        case .goalDetail: "One savings goal"
        case .goalForm: "Plan a savings goal"
        case .logMoney: "Keep your goal up to date"
        case .savingsOffer: "Put extra money to use"
        case .insights: "A closer look at your money"
        case .yearAhead: "Your next 12 months"
        case .calculator: "Try out numbers"
        case .paydayForecast: "Will your money last?"
        case .statementCheck: "What your statement shows"
        case .statementNames: "Match a name"
        case .settings: "Make Spendz yours"
        case .accountBalances: "What's in each account"
        case .accountForm: "Your account's details"
        case .whereYouStand: "Until your next payday"
        }
    }

    var points: [Point] {
        switch self {
        case .paymentForm: [
            .init(systemImage: "text.badge.plus", title: "Fill it in faster", text: "For a new payment, pick a common one or import a statement or screenshot from the top. Or type it in yourself."),
            .init(systemImage: "calendar", title: "Payment date and frequency", text: "Pick a day it leaves your account and how often. Spendz works out the other dates."),
            .init(systemImage: "person.2.fill", title: "Shared with someone", text: "Turn this on if you split the cost. Only your share counts in your totals."),
            .init(systemImage: "calendar.badge.checkmark", title: "Has an end date", text: "For a contract or finance plan. The payment stops counting after that day."),
            .init(systemImage: "flag.fill", title: "Flags", text: "Mark a payment as a free trial, or one to cancel soon, and see what cancelling would save. You can also keep a link to its cancel page."),
            .init(systemImage: "bell.fill", title: "Remind me", text: "Get a notification two days before it leaves."),
        ]
        case .commonPayments: [
            .init(systemImage: "magnifyingglass", title: "Find it", text: "Scroll or search for the company."),
            .init(systemImage: "hand.tap.fill", title: "Tap it", text: "Spendz fills in the name, type, category and cancel link if it has one. You add the price and date."),
        ]
        case .statementQuestions: [
            .init(systemImage: "questionmark", title: "Answer what's asked", text: "Banks write statements in different ways. Spendz only asks about what it couldn't work out."),
            .init(systemImage: "list.bullet", title: "Check the first rows", text: "They show how Spendz reads your file. If the dates and amounts look right, continue."),
        ]
        case .foundPayments: [
            .init(systemImage: "checkmark.circle.fill", title: "Tick the ones you want", text: "Only ticked payments are added. Nothing is saved until you tap Add."),
            .init(systemImage: "pencil", title: "Tap one to correct it", text: "You can change its name, amount, frequency, date, type and category first."),
            .init(systemImage: "building.columns.fill", title: "Paid from", text: "If you've added accounts, choose the one these payments leave from."),
        ]
        case .correctPayment: [
            .init(systemImage: "pencil", title: "Change anything that's wrong", text: "Fix the details here, then go back to the list."),
            .init(systemImage: "tray.fill", title: "Nothing is saved yet", text: "The payment is only added when you tap Add on the list."),
        ]
        case .paymentDetail: [
            .init(systemImage: "calendar", title: "When and how much", text: "See the next payment date and, if it isn't monthly, what it costs a month."),
            .init(systemImage: "pencil", title: "Edit", text: "Change any detail. When you change the price, Spendz keeps the old one."),
            .init(systemImage: "xmark.circle.fill", title: "Mark as cancelled", text: "Use this after you cancel with the company. The payment stops counting, and you see what you've saved since."),
            .init(systemImage: "trash.fill", title: "Delete payment", text: "Removes it from Spendz for good, with its history. It doesn't cancel the real payment."),
        ]
        case .cancelPayment: [
            .init(systemImage: "phone.fill", title: "Cancel it for real first", text: "Spendz can't cancel a payment. Only the company or your bank can."),
            .init(systemImage: "calendar", title: "Pick the day you cancelled", text: "Spendz stops counting the payment and adds up what you save from then on."),
            .init(systemImage: "arrow.uturn.backward", title: "You can undo it", text: "Open the payment again and tap Undo cancellation."),
        ]
        case .categoryPayments: [
            .init(systemImage: "sum", title: "Monthly cost", text: "What all the payments in this category cost you in a month."),
            .init(systemImage: "hand.tap.fill", title: "Tap a payment", text: "See its details or change it. You can move it to another category when you edit it."),
        ]
        case .flaggedPayments: [
            .init(systemImage: "flag.fill", title: "Why they're here", text: "You marked these as a free trial or as one to cancel soon."),
            .init(systemImage: "banknote.fill", title: "What you'd save", text: "Each one shows what cancelling would save in a month and in a year."),
            .init(systemImage: "link", title: "Cancel page", text: "If you saved a link, it opens the company's page. Then mark the payment as cancelled here."),
        ]
        case .incomes: [
            .init(systemImage: "arrow.triangle.2.circlepath", title: "Regular", text: "Pay that keeps coming, such as wages. It counts in what's left each month."),
            .init(systemImage: "gift.fill", title: "One-off", text: "Money you get once, such as a gift. It shows as extra in the month it arrives."),
            .init(systemImage: "star.fill", title: "Main pay", text: "\"Until payday\" on Home counts down to this one."),
            .init(systemImage: "cart.fill", title: "Everyday spending", text: "Add roughly what you spend in a month on things like food. Spendz uses it to work out what you can save."),
        ]
        case .incomeForm: [
            .init(systemImage: "arrow.triangle.2.circlepath", title: "Regular or one-off", text: "Choose regular for pay that repeats, and one-off for money you get once."),
            .init(systemImage: "banknote.fill", title: "Amount", text: "Enter what reaches your account each time, after tax. If it changes, turn on \"The amount varies\" and enter what you usually get."),
            .init(systemImage: "calendar", title: "Payday", text: "Add it to see what's left until you're next paid."),
            .init(systemImage: "building.columns.fill", title: "Paid into", text: "If you've added accounts, choose the one this money arrives in. Spendz adds it to that account's estimated balance."),
            .init(systemImage: "tag.fill", title: "Tag", text: "Says where the money comes from. Insights groups your income by tag."),
        ]
        case .everydaySpending: [
            .init(systemImage: "cart.fill", title: "Make a rough guess", text: "Add up a normal month of food, travel and going out."),
            .init(systemImage: "minus.circle.fill", title: "Leave out your payments", text: "Anything already saved as a payment is counted, so don't add it again."),
            .init(systemImage: "building.columns.fill", title: "Leaves from", text: "If you've added accounts, choose the one you mostly spend from. Spendz takes a bit off its estimated balance each day."),
        ]
        case .ableToSave: [
            .init(systemImage: "banknote.fill", title: "The big number", text: "What a normal month leaves after your payments and everyday spending."),
            .init(systemImage: "pencil", title: "Everyday spending", text: "Tap it to change it. The other lines come from your income and payments."),
            .init(systemImage: "target", title: "Your goals", text: "If you have savings goals, see whether there's enough for all of them."),
        ]
        case .savingsGoals: [
            .init(systemImage: "plus", title: "Add a goal", text: "Tap + to start saving for something, like a holiday."),
            .init(systemImage: "chart.pie.fill", title: "The rings", text: "Each ring fills up as you save. Below the name is what the goal still needs a month."),
            .init(systemImage: "hand.tap.fill", title: "Tap a goal", text: "Add money, take some out or change the plan."),
        ]
        case .goalDetail: [
            .init(systemImage: "plus.circle.fill", title: "Add money", text: "Tap this each time you put money aside. Spendz only keeps a record, so move the real money in your bank's app."),
            .init(systemImage: "minus.circle.fill", title: "Take money out", text: "Use this if you spend some of what you saved."),
            .init(systemImage: "calendar", title: "Your plan", text: "See how much is left, what to save each month and when you'll get there."),
            .init(systemImage: "list.bullet", title: "Logged", text: "Everything you've added or taken out. Swipe left on one to delete it."),
        ]
        case .goalForm: [
            .init(systemImage: "target", title: "Target", text: "How much you want to have in the end."),
            .init(systemImage: "calendar", title: "Date or monthly amount", text: "Choose one and Spendz works out the other."),
            .init(systemImage: "creditcard.fill", title: "Paid in by", text: "If one of your payments already goes into these savings, pick it here so it isn't counted twice."),
        ]
        case .logMoney: [
            .init(systemImage: "square.and.pencil", title: "This is only a record", text: "Spendz never moves money. Do that in your bank's app, then write the amount here."),
            .init(systemImage: "calendar", title: "Date", text: "Pick the day you moved it, so Insights puts it in the right month."),
        ]
        case .savingsOffer: [
            .init(systemImage: "target", title: "Choose a goal", text: "Pick where some of your one-off money should go."),
            .init(systemImage: "banknote.fill", title: "Choose how much", text: "It can be all of it or just a part. Spendz only keeps a record, so move the real money in your bank's app."),
        ]
        case .insights: [
            .init(systemImage: "calendar", title: "Year ahead", text: "Opens your next 12 months, to see which ones will cost more."),
            .init(systemImage: "chart.pie.fill", title: "Spending", text: "Where your money goes, your biggest payments and any prices that went up."),
            .init(systemImage: "banknote.fill", title: "Income", text: "Where your money comes from and how much of it goes on payments."),
            .init(systemImage: "target", title: "Savings", text: "What you save each month, whether your goals are on track, and what cancelling has saved you."),
        ]
        case .yearAhead: [
            .init(systemImage: "chart.bar.fill", title: "The bars", text: "Each bar is a month's payments. Orange months cost a lot more than average."),
            .init(systemImage: "line.diagonal", title: "The dashed line", text: "Your income, if you've added a regular one. Months that cost more than it are red."),
            .init(systemImage: "tray.and.arrow.down.fill", title: "Yearly bills", text: "Shows what to put away each month, so a big bill isn't a surprise."),
        ]
        case .calculator: [
            .init(systemImage: "cart.fill", title: "Can I afford it?", text: "Type a price. See what a regular one does to your month, or whether a one-off one fits before payday."),
            .init(systemImage: "target", title: "Save up", text: "Type a target to see how long it takes or how much to save. You can turn it into a goal."),
            .init(systemImage: "arrow.up.arrow.down", title: "New pay", text: "Try a different amount to see what a rise or a cut would mean."),
            .init(systemImage: "lock.fill", title: "It's safe to play with", text: "Nothing you type here changes your real numbers."),
        ]
        case .paydayForecast: [
            .init(systemImage: "building.columns.fill", title: "Your balance today", text: "It starts from the balances you've saved for your current accounts. You can type another one instead, which isn't saved."),
            .init(systemImage: "arrow.down.to.line", title: "Lowest point", text: "The least you'll have before payday. If it's below zero, you'd run short."),
            .init(systemImage: "chart.line.downtrend.xyaxis", title: "Day by day", text: "The chart follows your balance, and the list shows each day a payment leaves or money comes in."),
        ]
        case .statementCheck: [
            .init(systemImage: "building.columns.fill", title: "Statement from", text: "Choose the account, so Spendz knows which payments should be there."),
            .init(systemImage: "arrow.up.arrow.down", title: "Price changed", text: "Leave a switch on to update the price in Spendz."),
            .init(systemImage: "exclamationmark.triangle.fill", title: "Still charging", text: "You cancelled these or they should have ended, but money still left. Check with the company."),
            .init(systemImage: "questionmark", title: "Didn't leave", text: "Spendz expected these but couldn't find them. If one is there under another name, tap it to match it."),
            .init(systemImage: "checkmark", title: "You decide", text: "Nothing changes until you tap Save."),
        ]
        case .statementNames: [
            .init(systemImage: "textformat", title: "Banks use odd names", text: "A company can look different on your statement. Tap the line that is this payment."),
            .init(systemImage: "sparkles", title: "Next time is easier", text: "Once you save the check-up, Spendz remembers the name."),
        ]
        case .settings: [
            .init(systemImage: "person.fill", title: "Your details", text: "Change your name, country and currency. Changing the currency doesn't convert your amounts."),
            .init(systemImage: "building.columns.fill", title: "Your accounts", text: "Add the accounts and cards you use. Tap one to change its name, type or balance. Deleting one keeps its payments."),
            .init(systemImage: "bell.fill", title: "Balance notifications", text: "Get asked to check your balances before a bill, on payday and after 10 days without an update. Never more than two a week."),
            .init(systemImage: "questionmark", title: "Take the tour again", text: "Shows you around again, and explains each screen the next time you open it."),
            .init(systemImage: "trash.fill", title: "Delete my Spendz account", text: "Erases everything you've entered on this phone. You can't undo it."),
        ]
        case .accountBalances: [
            .init(systemImage: "function", title: "These are estimates", text: "Spendz can't see your bank. It starts from the last balance you gave, then counts your payments, income and everyday spending since."),
            .init(systemImage: "checkmark", title: "That's right", text: "Tap it if the estimate matches your bank's app."),
            .init(systemImage: "pencil", title: "Change", text: "If it doesn't match, type the real balance. The estimate starts again from there."),
            .init(systemImage: "exclamationmark.triangle.fill", title: "Short before payday", text: "Spendz warns you if an account won't cover its own payments, and which other one could. It never moves money, so do that in your bank's app."),
        ]
        case .whereYouStand: [
            .init(systemImage: "checkmark.circle.fill", title: "Covered or short", text: "Whether each account can pay for what leaves it before your next payday, from the balances you just checked."),
            .init(systemImage: "banknote.fill", title: "Safe to spend", text: "What your current accounts hold, minus the payments due before payday."),
        ]
        case .accountForm: [
            .init(systemImage: "building.columns.fill", title: "Type", text: "Choose current, savings or credit card. Only current accounts count when Spendz checks if you'll make it to payday."),
            .init(systemImage: "banknote.fill", title: "Balance today", text: "Copy it from your bank's app. You can leave it empty, and the rest of Spendz still works."),
        ]
        }
    }
}
