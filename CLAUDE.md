# Spendz

An iOS app for tracking recurring outgoings — subscriptions, direct debits, standing orders and bills — in one place, so the user always knows how many they have, what they cost, and what's left of their income.

Built for anybody who would find it useful. It is also a CV project aimed at full-stack roles, so code quality, tests and documented decisions matter as much as features.

## Phase 1 (current): on-device only

Everything lives on the phone with SwiftData. No backend, no network calls, no iCloud. All data is typed in by the user, or read from a statement file they choose.

The app records direct debits; it cannot create or cancel them. Only the company or the bank can. Offer a link to the bank or the company's cancel page instead.

### Feature roadmap

Build one feature at a time, in this order. Each one ends with a working app, passing tests and its box ticked here. Tick the box as part of the feature's own work, as soon as its "Done when" line is met. Don't build ahead: a field, model or screen arrives with the feature that first needs it.

What's left to build: 17.

- [x] **1. Add and list payments**: replace the template `Item` with a `Payment` model: name, amount, frequency (weekly, fortnightly, monthly, quarterly, yearly), payment date, type (subscription, direct debit, standing order, bill), category, paying account or card, notes. One list of every payment, an add form, and swipe to delete.
  - Needs: nothing. Unlocks: 2, 3, 5, 12, 16, 17, 21.
  - Done when: a payment added in the form is still listed after relaunching the app.
- [x] **2. Edit a payment**: tap a payment to open it in the same form.
  - Needs: 1. Unlocks: 8, 9.
  - Done when: any field can be changed, and cancelling leaves the payment untouched.
- [x] **3. Totals**: count, monthly cost and yearly cost above the list. Non-monthly items are converted to a monthly equivalent. First code in `Logic/`.
  - Needs: 1. Unlocks: 4, 7, 8, 15, 18.
  - Done when: tests cover all five frequencies and an empty list.
- [x] **4. What's left**: enter income, see income minus recurring costs, live.
  - Needs: 3. Unlocks: 6, 11, 13.
  - Done when: adding, editing or deleting a payment updates the figure straight away.
- [x] **5. Upcoming payments**: work out each payment's next dates from its payment date and frequency, then show what leaves the account this week and this month.
  - Needs: 1. Unlocks: 6, 10, 15, 20, 30.
  - Done when: tests cover month ends (a payment on the 31st), leap years and year boundaries.
- [x] **6. Left until payday**: add a payday to income, and count only payments due before the next one.
  - Needs: 4, 5. Unlocks: 19, 27, 28, 31.
  - Done when: tests cover a payment due before, on and after payday.
- [x] **7. Category breakdown**: monthly cost per category as simple bars (Swift Charts).
  - Needs: 3. Unlocks: nothing further.
  - Done when: the bars add up to the monthly total.
- [x] **8. Flags**: "cancel soon" and "free trial ends on…", with the saving from cutting them and a link to the cancel page.
  - Needs: 2, 3. Unlocks: 10, 14, 15, 16.
  - Done when: flagging a payment shows its monthly and yearly saving.
- [x] **9. Price history**: editing an amount keeps the old price and the date it changed.
  - Needs: 2. Unlocks: 29.
  - Done when: changing an amount adds an entry, and changing any other field doesn't.
- [x] **10. Reminders**: local notifications for renewals and trial endings.
  - Needs: 5, 8. Unlocks: 15, 32.
  - Done when: editing or deleting a payment also updates or removes its reminder.
- [x] **11. Home screen widgets**: safe to spend, with a warning when an account will be short; what's left each month and until payday; and the next payments, in three sizes. A tap opens the tab a widget is about.
  - Needs: 4, 5, 6, 31. Unlocks: nothing further.
  - Done when: the widgets match the app after a change, tests cover their figures on today and later days, and each says what to add when there is nothing to show yet.
- [x] **12. Savings goals**: name, target, and a date or monthly amount (the app works out the other), with money logged in and out and progress shown on a Home card. Spendz only records the money; it never moves any.
  - Needs: 1. Unlocks: 13, 14, 17, 25.
  - Done when: logging money updates the goal's progress and what it still needs each month, and deleting the Spendz account deletes goals too.
- [x] **13. Able to save**: everyday spending added to income, compared with what all goals need. A goal can link to a payment that already funds it.
  - Needs: 4, 12. Unlocks: 14, 19, 27, 28, 30.
  - Done when: tests cover no income, goals needing more than is available, and a linked payment not being counted twice.
- [x] **14. Savings insights**: on track or behind, expected finish date, saved per month, and how much sooner cancelling flagged payments gets there.
  - Needs: 8, 12, 13. Unlocks: nothing further.
  - Done when: tests cover a goal that is on track, behind, finished and past its date.
- [x] **15. Cancelled and ending payments**: mark a payment as cancelled to keep its history and show what has been saved since, and add an optional end date for contracts and finance plans, with a reminder before it.
  - Needs: 3, 5, 8, 10. Unlocks: 29.
  - Done when: tests cover a cancelled payment and one past its end date leaving the totals, upcoming payments and reminders, and the amount saved since cancelling.
- [x] **16. Quick add**: pick a common payment from a list built into the app, which fills in the name, type, category and cancel link. The user types the price and date.
  - Needs: 1, 8. Unlocks: 21.
  - Done when: picking one fills in the add form, every field can still be changed, and a payment can still be added from scratch.
- [ ] **17. Backup and restore**: save all data to a file the user keeps, and restore from it.
  - Needs: 1, 12. Unlocks: 29.
  - Done when: tests cover a backup restoring every model and its links, and a damaged file leaving the current data untouched.
- [x] **18. Shared bills**: the user's own share of a payment, which is what every total counts. The full amount still shows on the payment.
  - Needs: 3. Unlocks: nothing further.
  - Done when: tests cover a shared payment in the totals, upcoming payments and category breakdown, and one that isn't shared staying the same.
- [x] **19. More pay schedules**: income paid weekly, fortnightly, every four weeks or monthly, converted to a monthly equivalent.
  - Needs: 6, 13. Unlocks: 24.
  - Done when: tests cover the next payday and the monthly income for each schedule.
- [x] **20. Year ahead**: what leaves in each of the next 12 months as bars, pointing out the expensive months, and how much to set aside each month for yearly bills.
  - Needs: 5. Unlocks: 25.
  - Done when: tests cover a yearly payment landing in the right month, and the bars adding up to the year's payments.
- [x] **21. Import a CSV statement**: open a bank statement saved as CSV, find the payments that repeat, and tick the ones to add. It works for any bank: the layout (separator, columns, date format, money in and out) is worked out from the file, with no code for specific banks, and the user is asked when it isn't clear. The file is read on the phone and not kept.
  - Needs: 1, 16. Unlocks: 22, 23, 29.
  - Done when: tests cover made-up UK, Ghana and US statements in different layouts, an unclear date order asking the user, and a file that isn't a statement; and nothing is saved until the user confirms.
- [x] **22. Import a PDF statement**: the same import from a PDF, for banks that don't offer CSV. Only the reading of the file is new; finding and confirming payments is shared with 21.
  - Needs: 21. Unlocks: 29.
  - Done when: tests cover made-up PDF statements in different layouts finding the same payments as their CSV versions, and a PDF with no readable text explaining why it can't be imported.
- [x] **23. Import from a screenshot**: choose screenshots of a bank's direct debits or of app subscriptions, and the phone reads the names and amounts, plus how often and when each is paid if the screen shows it. It works for any bank, with no code for specific ones. The user fills in what's missing and ticks the ones to add. The pictures are read on the phone and not kept.
  - Needs: 16, 21. Unlocks: nothing further.
  - Done when: tests cover made-up screens in different layouts, a missing date or frequency having to be filled in before the payment can be added, and a picture with no payments; and nothing is saved until the user confirms.
- [x] **24. Several incomes**: a list of incomes, each with a name, an amount and a tag (work, side job, family, benefits, gift, other). An income is either regular, with a pay schedule, or one-off, with a date. One that varies uses a usual amount the user can correct. One regular income is the main pay. The income already saved becomes the first entry, tagged work and set as the main pay, and everyday spending stays a single figure for the person, not one per income. Insights gets a ring of income by tag, and a line on whether work pay covers the bills.
  - Needs: 19. Unlocks: 25, 27, 28, 30.
  - Done when: tests cover what's left and able to save adding up every regular income, one-off money shown on Home as this month's extra and left out of the monthly figures, left until payday following only the main pay, the breakdown by tag adding up to its total, and the saved income carrying over with nothing lost.
- [x] **25. Income in savings and the year ahead**: when one-off money arrives, offer to put some of it towards a savings goal, which logs it like any other money in. The year ahead sets each month's income against its costs and points out the tight months.
  - Needs: 12, 20, 24. Unlocks: nothing further.
  - Done when: tests cover the offer updating the goal's progress, declining it changing nothing, one-off money counting only in the month it arrives, and a month whose costs are more than its income.
- [x] **26. More insights, in tabs**: Insights gets a Spending, Income and Savings switcher, with the year ahead as a row above it. Spending adds the biggest payments by yearly cost, price rises and what they add a year, and subscriptions against essentials. Income adds how much of the regular income goes on payments, and this year's one-off money by tag. Savings adds what cancelling has saved.
  - Needs: 7, 9, 14, 15, 20, 24. Unlocks: nothing further.
  - Done when: everything Insights showed before is still there, and tests cover the biggest payments, a price that rose, fell or changed frequency, a shared payment's rise, the split adding up to the monthly total, and one-off money from another year left out.
- [x] **27. Calculator**: a card on Home opens one screen that tries out numbers against the user's own money, and saves nothing. It answers three questions. Can I afford it: a regular price shows the new monthly amount left and able to save, and how far short the goals would be; a one-off price is compared with what's left until payday after everyday spending, with how long it would take to save for. How long to save: a target and either a date or a monthly amount gives the other, compared with able to save, and one tap opens it as a new savings goal. What if my pay changes: a new amount for a regular income shows the share of income the payments take and what's left after everyday spending. A price or a pay change never moves a goal's date, because those come from its plan and the money logged. No plain number pad.
  - Needs: 6, 13, 24. Unlocks: nothing further.
  - Done when: tests cover a regular price, a one-off price that fits and one that doesn't, working out a date and a monthly amount, a pay cut, and no income; and trying numbers changes nothing saved.
- [x] **28. Will I make it to payday?**: the user types today's balance, one total for all their accounts, and sees it day by day until the next main payday, with payments and everyday spending taken off, and the lowest point or how short they'd be. The balance typed here is never saved, because an old one gives a wrong answer. Feature 30 changes where it starts from.
  - Needs: 6, 13, 24. Unlocks: 30.
  - Done when: tests cover a dip that recovers before payday, running short, a payment due today, other income arriving before payday, and no payday set.
- [x] **29. Statement check-up**: import a statement from one account, even a single month, and compare it with the payments saved. It points out a price that changed, a cancelled payment still charging, and a payment that should have left that account but didn't. When a name doesn't match, the user picks the payment once, and Spendz remembers the company's name as the bank writes it. The statement still isn't kept. Working out everyday spending from a statement is left for later, because transfers, cash and card bills could make it wrong.
  - Needs: 9, 15, 17, 21, 22. Unlocks: nothing further.
  - Done when: tests cover each of the three findings, a shared payment compared by its full amount, a remembered name matching next time, and a payment from another account or outside the statement's dates not being called missing; and nothing changes until the user confirms.
- [x] **30. Account balances**: a balance for each current and savings account, which the user can type at setup or skip, and add or change later. Spendz can't see the bank, so it estimates today's balance from the last one typed, using the payments, income and everyday spending since then, and always labels it as an estimate with the day it was last updated. The user picks which account each income goes into and which one everyday spending leaves from. A quick update screen lists each account with its estimate, to confirm or correct in seconds. "Will I make it to payday?" then starts from the current accounts' estimated total instead of asking for it. The user can still type another balance there, which isn't saved, and types one as before when no balances are saved. Balances stay on the phone, and the rest of the app works without them. No credit cards yet, because their balance is money owed.
  - Needs: 5, 13, 24, 28. Unlocks: 31, 32.
  - Done when: tests cover an estimate after a payment, a payday and everyday spending, a correction replacing the estimate, an account with no balance staying without one, and the payday check starting from the saved balances or, without any, from a typed one; and the setup can be finished without typing a balance.
- [x] **31. Shortfall warnings and safe to spend**: warns when an account won't cover its own payments before the next main payday, with the day, how much it is short and which other account could cover it, such as "Barclays will be £40 short on Thursday. Move £40 from Revolut." Spendz only suggests the move; it never moves any money. Home also shows one safe to spend figure: the balance of the current accounts minus everything due before payday, marked as an estimate.
  - Needs: 6, 30. Unlocks: 32.
  - Done when: tests cover one account running short while the total is enough, no account able to cover it, pay arriving before the payment, a payment with no account, savings left out of safe to spend, and no balances or payday set.
- [x] **32. Balance notifications**: local notifications sent for a reason, never at random: 2 to 3 days before a bill ("Rent leaves Barclays on Thursday. Is there enough in there?"), on payday, and after about 10 days without a balance update. At most two a week, none when the balances were updated recently, and bills close together share one. Amounts stay off the lock screen unless the user turns them on, and these can be switched off separately from the reminders in 10. Tapping one opens the quick update screen, then shows where the user stands: covered until payday with what's safe to spend, or which account will be short.
  - Needs: 10, 30, 31. Unlocks: nothing further.
  - Done when: tests cover each of the three moments, the weekly limit, a recent update skipping one, bills close together sharing one, and amounts hidden by default; and switching these off leaves the other reminders on.

**Milestones**: after 4 the app answers its three main questions (how many, what they cost, what's left), so it is ready for first feedback. After 10 it is ready for more people to try; TestFlight and the App Store also need the paid account.

## Later phases

Design today's code so these slot in without rewrites:

- **Phase 2 — own backend for sync and accounts**: TypeScript with Fastify, PostgreSQL, Drizzle or Prisma, Zod, an OpenAPI spec that generates the Swift client, Sign in with Apple, hosted on the owner's server with Docker Compose and Caddy. Sync is opt-in; the app stays fully usable offline.
- **Phase 3 — extras**: shared list for couples' joint bills, React web dashboard, CSV export, GitHub Actions CI.
- **Maybe later**: Open Banking transaction import to detect recurring payments automatically.

Storing other people's financial data means GDPR, a privacy policy, encrypted backups and account deletion — plan for these before phase 2 ships.

## Decisions to keep

- Money is `Decimal`, formatted with the currency chosen in the profile (`.money(in:)`, with the currency from the environment). The currency is separate from the country, and changing it doesn't convert amounts.
- The country only decides which banks are suggested and how an unclear date in an import is read, such as 03/04/2026. The app offers the UK, Ghana and the US.
- Every SwiftData property has a default value, and every model has `id: UUID` and `updatedAt`, so sync can be added later.
- Enums are stored as raw `String` properties with typed computed accessors.
- A cancelled payment, or one past its end date, is kept as history. Calculations take the day they are for and leave these out with `isActive(on:)`; only what already left the account before then still counts until payday.
- A shared payment keeps its full `amount` and the user's `ownShare`. Calculations use `ownCost`, which is the share when there is one. Changing the share doesn't add to the price history.
- An income keeps the `amount` of one pay and its `schedule`. Monthly figures add up `monthlyAmount`, the monthly equivalent, which is zero for one-off money (`receivedOn` is set). Left until payday uses one pay of `mainPay`: the regular income the user chose, or their only one. With several and none chosen, Home asks rather than guessing. Everyday spending is on `Profile`. A year counts as 52 weeks, for pay and payments alike.
- The year ahead counts real payment dates over 12 calendar months, starting with all of the current one, so its total can differ slightly from the yearly cost. A month is expensive when it costs at least a fifth more than the average, and tight when it costs more than its income, which counts real paydays too. Without a regular income, nothing is compared.
- Essentials in `SpendingSplit` go by category (housing, utilities, phone & internet, insurance, transport, loans & savings), whatever the payment type, because a gym can be a direct debit and a phone plan a subscription. A payment that funds a savings goal isn't essential.
- A price rise compares today's price with the oldest one kept, both as a yearly cost. The user's old share isn't recorded, so a shared payment counts the same part of the rise as it does of the price.
- One-off money from the last month is offered to a savings goal once on Home (`SavingsOffer`). `hasAnsweredSavingsOffer` remembers either answer.
- The calculator (`Calculator`) runs the same calculations with pretend numbers, and never creates or changes a model. A one-off price is compared with left until payday after a pay period's everyday spending, so that figure is lower than the one on Home.
- `PaydayForecast` starts from the current accounts' estimates (`AccountBalances`), or from a balance typed in the check, which is never saved. It spreads a pay period's everyday spending evenly over its days, counts payments due today unless the user says they have left, and takes money arriving today as already in the balance.
- `BalanceEstimate` starts from the last balance the user gave an account. Payments due today are already off it, unless the balance was given today and the user didn't say they had left. Today's everyday spending is still to come, and money that arrived on the day of the update was already in it. `PaydayForecast` carries on from exactly there, so change the two together or something counts twice.
- `SafeToSpend` takes the same payments as the payday check off the current accounts' estimates. Everyday spending isn't taken off, as it is what the money is for, and money still to arrive isn't added.
- An `AccountShortfall` follows one account by itself, with its own payments, income and everyday spending. It only warns on a day a payment leaves, never because everyday spending empties the account. A covering account must be able to spare the whole amount until payday, savings are only suggested when no current account can, and the same spare money is never suggested twice.
- `BalanceNudges` plans the balance notifications for the next five weeks, at 6 in the evening, once a current account has a balance. Bills due two and three days later share one. An account updated in the last three days needs none. The weekly limit is any seven days, with paydays kept first, then the dearest bills. `Profile.nudgeDates` remembers when they were sent or will be, so the limit holds when they are planned again. They are off until the user turns them on, and share iOS's limit of 64 with the payment reminders.
- A tap on a balance notification opens `BalanceCheckView` through UIKit (`presentOnTop`), because a SwiftUI sheet from `RootView` closes any form already open and loses what was typed.
- Money with no account chosen counts as the only current account's when there is no other current account or card (`onlyCurrentAccount`). Otherwise no estimate counts it, and the balances screen says so. The total and the payday check leave savings accounts out, and a credit card never has a balance.
- Calculations live in plain types under `Logic/`, separate from views, and are covered by Swift Testing tests.
- Every worked-out figure has a small ⓘ (`.explained(by:)`) that opens a `Calculation`: how the figure is reached, in the user's own numbers. A `Calculation` uses the same `Logic/` types as the screen, and `CalculationTests` check that its lines add up to the figure shown, so change them together.
- A statement import has no code for specific banks. `StatementFinder` works out the layout from the cells, then the headings, then whether the balance adds up, and records a `StatementDoubt` for anything the user has to settle. The file stays in memory only. The CSV reader is our own because Apple's TabularData rejects files whose rows differ in length.
- A PDF statement goes through the same import: `StatementReader` reads each word and its position, and `PDFTable` turns them into rows like a CSV's. Word positions come from PDFKit's `selection(for:)`, because `characterBounds(at:)` drifts at line breaks. Several files can be imported together if they are from one account, and a locked PDF's password is never kept. Scans aren't supported.
- The statement check-up (`StatementCheck`) shares the import's reading. `StatementMatcher` gives each charge to one payment at most: by name first, then by the same amount near the day it was due. A payment is only called missing if it leaves from the statement's account and its day, plus five days for weekends and bank holidays (three when weekly or fortnightly), is inside the dates of a file. `Payment.bankName` keeps the company's name as the bank writes it, without references, once the user agrees, and can be corrected in the payment's form.
- In the check-up, a new price is saved from the day it first left, and a shared payment's `ownShare` changes in proportion. A price starts off when it is more than double or half the old one, or the statement is old. Turning on a cancelled payment that is still charging makes it active again; Spendz never does that by itself.
- A screenshot import reads the text with Vision (`ScreenshotReader`), and `ScreenshotPayments` works out from the gaps between lines which text belongs to each amount. A frequency or date the screen doesn't show stays empty in `FoundPayment` until the user fills it in, and is never guessed. Vision can return Russian letters for English names, so `ScreenshotReader` swaps them back.
- The tab bar is our own (`SpendzTabBar`), because the system's can't be made smaller, and its shrinking (`tabBarMinimizeBehavior`) needs iOS 26 and leaves only the open tab's icon. It sits over a `TabView` whose own bar is hidden. Wide screens, such as an iPad's, keep the system's bar.
- Minimum iOS is 18.0, so people on older iOS can install it.
- Version 1 is iPhone only (`TARGETED_DEVICE_FAMILY`). The iPad layout code stays for a later version.
- Signing uses a free Personal Team: capabilities that need the paid Apple Developer Program (iCloud, push notifications) fail to sign. App Groups work with a free account.
- The data is in the app group `group.com.dayshinandan.Spendz`, so that the widgets can read it. SwiftData copied it there by itself and left the old copy in place, which `SpendzStore.deleteEverything` removes too. A widget only reads, and never makes the store: an empty one made first would stop that copy.
- The widgets share one `SummaryProvider`, which plans a week of days at a time from `WidgetSummary`. The app reloads them after every save (`ModelContext.didSave`). Amounts are `privacySensitive`, so iOS can hide them while the phone is locked. The next payments cover 30 days rather than the calendar month, which would leave the widget empty at the end of it.
- The widgets are their own target, and use the app's files by target membership. A model, or a `Logic/` file the widgets come to need, must be ticked for `SpendzWidgets` too, or that target won't build.
- Bundle ID prefix: `com.dayshinandan`.

## Project structure

Standard Xcode layout, one type per file, grouped by role:

```
Spendz/
  Models/      SwiftData models and enums
  Logic/       pure calculation and date code
  Notifications/  scheduling with UserNotifications, what the balance notifications say, and taps on them
  Views/       SwiftUI screens and components
SpendzWidgets/ the home screen widgets
SpendzTests/   Swift Testing unit tests
SpendzUITests/
docs/          screenshots for the README, taken with made-up data
```

## App layout

Four tabs, each with its own navigation stack: **Home** (dashboard: what's left on a purple top, accounts that will be short, safe to spend, one-off money to put towards a goal, flags, able to save with savings goals, what's next, then a Tools list with the payday check, account balances, calculator and statement check-up), **Payments** (the totals, every active payment by type, then the cancelled and ended ones), **Upcoming** (this week or month, by day) and **Insights** (the year ahead, then three tabs: Spending, Income and Savings). Home stays short: a new tool gets a row under Tools, and detail goes on its own screen or in another tab. Its navigation bar is the same purple as `HomeHeaderBackground`'s top edge, so keep the two matching. Rows open a detail screen with a back button; adding and editing happen in sheets. The add form also leads to the common payments and the statement and screenshot imports. The colours (accent, purple backgrounds, screen background, cards) are in the asset catalogue, and each category's icon and colour is in `PaymentCategory+Style.swift`. The tab bar shrinks to its icons on the way down a screen and grows back on the way up, so give every scrolling screen inside a tab `.shrinksTabBar()`, which also leaves room for its end to scroll clear of the bar. Give new lists and forms `.screenBackground()`, panels `.card()`, and headline amounts `AmountText`, so every screen keeps one look.

The app opens on a short splash screen that starts the same as the system launch screen (`Spendz-Info.plist`), so keep the two matching. While there is no `Profile`, on first start or after deleting the Spendz account, three introduction pages come next, then the setup. It asks for a name, a country and currency, and the accounts payments leave from, each with a balance if the user wants to add one. All of them can be changed later in Settings, opened from Home, along with light or dark mode. Settings can also delete the user's Spendz account, which erases all their data and returns to the introduction. After the setup, a guided tour (`TourOverlay`) dims Home and points at one card or button at a time. `Profile.needsTour` keeps it to once per person, and Settings can start it again. Its words are in `TourStep`, so keep them true when a screen changes. The tour stays on the main screens: every other screen and sheet explains itself the first time it opens, with `.screenGuide(_:)`, and again from its ? button. Those words are in `ScreenGuide`, and `Profile.seenGuides` remembers which have been shown. The two import start pages have no guide, as the pages are explanations themselves. Give every new screen a guide. A payment's account is optional, and deleting an account keeps its payments.

UI tests launch the app with `-testStore <name>`, which gives each test its own empty store, and `-testStatement <base64>` to import a file without the system's file picker, or `-testScreenshot <base64>` for a picture without the photo picker. `-skipGuides YES` stops the screen guides opening by themselves. `-nudgeDelay <seconds>` sends the next balance notification that soon, to try one by hand (all debug builds only).

## How to write code here

- Before writing or changing code that uses an Apple framework (SwiftUI, SwiftData, Swift Charts, WidgetKit, UserNotifications, Swift Testing), look up the current API with Context7, and check Apple's developer documentation for anything Context7 doesn't cover. Use the newest API available for the iOS 18 minimum, with `#available` checks for anything newer.
- Write idiomatic, standard Swift: small views, clear names, value types for logic, no force unwraps outside tests.
- Keep comments short: a one-line `///` on non-obvious types and functions, and a brief note where the reason isn't clear from the code.
- Write the smallest change that does the job; add abstractions only when a second use appears.
- Add or update tests for every change to `Logic/`, then build and run the tests before calling work done.
- While building, run only the unit tests (`-only-testing:SpendzTests`). Run the full set, with the slow UI tests, once at the end.
- Use one simulator only. Reuse the one that is already booted, run tests on it one after another, and never boot a second or run tests on several at once.

## Git

- Commit and push only when the user asks.
- Commits are authored by the user alone, with no Claude co-author line.
- Work on `main` unless the user asks for a branch.
