# Spendz

An iPhone app that keeps every subscription, direct debit, standing order and bill in one place. It shows how many you have, what they cost, and what's left of your income.

Everything stays on the phone. There is no account to create, no server and no tracking.

<p>
  <img src="docs/screenshots/home.png" width="24%" alt="Home, showing £1,275.78 left each month, savings goals and the next payments">
  <img src="docs/screenshots/payments.png" width="24%" alt="Payments, listing subscriptions and direct debits with their monthly and yearly cost">
  <img src="docs/screenshots/insights.png" width="24%" alt="Insights, with a ring showing the monthly cost by category">
  <img src="docs/screenshots/year-ahead.png" width="24%" alt="Year ahead, a bar for each month's payments against income">
</p>

The figures in the screenshots are made up.

## What it does

- **Payments:** weekly to yearly payments, shared bills, free trials, price history, contract end dates and reminders.
- **What's left:** income minus payments, each month and until the next payday, with several incomes and pay schedules.
- **Import:** finds repeating payments in a bank statement (CSV or PDF) or a screenshot. Nothing is saved until you confirm it.
- **Statement check-up:** compares a statement with your saved payments, and points out changed prices, cancelled payments that are still charging, and payments that didn't leave.
- **Savings goals:** shows what each goal needs a month, whether you can afford it, and how much sooner cancelling something would get you there.
- **Account balances:** estimates what's in each account today from the last balance you typed, your payments, income and everyday spending. Confirming or correcting one takes a tap.
- **Before payday:** shows what's safe to spend, and warns when an account won't cover its own payments, with which other account could.
- **Balance notifications:** ask for a quick balance check before a bill, on payday or after 10 days without an update, at most twice a week. They are off until you turn them on, and hide amounts unless you ask for them.
- **Home screen widgets:** what's safe to spend, what's left, and the next payments.
- **Planning:** a year-ahead chart, a day-by-day balance until payday, and a calculator for trying out a price, a savings target or a pay change.

Spendz only records payments and savings. It can't move money or cancel anything for you.

## How it's built

Swift and SwiftUI, with SwiftData for storage, Swift Charts, PDFKit, Vision, UserNotifications and WidgetKit. It has no third-party dependencies and supports iOS 18 and later.

```
Spendz/
  Models/         SwiftData models and enums
  Logic/          calculations, dates and statement reading
  Notifications/  payment reminders and balance notifications
  Views/          SwiftUI screens and components
SpendzWidgets/    home screen widgets (WidgetKit)
SpendzTests/      unit tests (Swift Testing)
SpendzUITests/    interface tests (XCUITest)
```

Some decisions behind it:

- **Calculations are kept apart from the screens.** They are plain types in `Logic/` that take the date as an input, so tests can cover month ends, leap years and paydays without waiting for them.
- **Money is always `Decimal`**, never a floating-point number, so pennies don't drift.
- **Statement import has no code for specific banks.** It works out the separator, columns, date format and money direction from the file itself, and asks when something is unclear, such as whether 03/04 is in March or April.
- **Figures explain themselves.** The ⓘ beside a worked-out figure shows how it was reached with your own numbers, and tests check that the lines add up to it.
- **Statements and screenshots are read on the phone** and never kept.

[CLAUDE.md](CLAUDE.md) has the full feature roadmap and the reasoning behind each decision.

## Running it

You need a Mac with Xcode. The project is built with Xcode 27.3.

1. Clone the repository and open `Spendz.xcodeproj`.
2. Choose an iPhone simulator and press Run.

To run it on your own iPhone, first choose your team under Signing & Capabilities. A free Apple account is enough.

Press ⌘U to run all the tests. For only the unit tests, which take a few seconds once built:

```bash
xcodebuild test -project Spendz.xcodeproj -scheme Spendz \
  -destination 'platform=iOS Simulator,name=iPhone 18 Pro' \
  -only-testing:SpendzTests
```

## What's next

- Backup and restore to a file you keep.
- Later, optional sync through its own backend (TypeScript, Fastify and PostgreSQL). The app will stay fully usable offline.
