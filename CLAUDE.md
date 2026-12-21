# Spendz

An iOS app for tracking recurring outgoings — subscriptions, direct debits, standing orders and bills — in one place, so the user always knows how many they have, what they cost, and what's left of their income.

Built for the owner's girlfriend first, then friends via TestFlight. It is also a CV project aimed at full-stack roles, so code quality, tests and documented decisions matter as much as features.

## Phase 1 (current): on-device only

Everything lives on the phone with SwiftData. No backend, no network calls, no iCloud.

Version 1 features (all from data the user types in):

- One list of every recurring payment; add, edit and delete freely.
- Each item: name, amount, frequency (weekly, fortnightly, monthly, quarterly, yearly), payment date, type (subscription, direct debit, standing order, bill), category, paying account or card, notes.
- Totals: monthly and yearly cost and a count. Non-monthly items are converted to a monthly equivalent.
- What's left: income minus recurring costs, live; also what's left until next payday, counting only payments due before it.
- Upcoming payments: what leaves the account this week and this month.
- Category breakdown as simple bars (Swift Charts).
- Flags: "cancel soon" and "free trial ends on…", with the saving from cutting them.
- Price-change history: editing an amount keeps the old price.
- Local notifications for renewals and trial endings.
- Home screen widget showing what's left this month.

The app records direct debits; it cannot create or cancel them. Only the company or the bank can. Offer a link to the bank or the company's cancel page instead.

## Later phases

Design today's code so these slot in without rewrites:

- **Phase 2 — own backend for sync and accounts**: TypeScript with Fastify, PostgreSQL, Drizzle or Prisma, Zod, an OpenAPI spec that generates the Swift client, Sign in with Apple, hosted on the owner's server with Docker Compose and Caddy. Sync is opt-in; the app stays fully usable offline.
- **Phase 3 — extras**: shared list for couples' joint bills, React web dashboard, CSV export, GitHub Actions CI.
- **Maybe later**: Open Banking transaction import to detect recurring payments automatically.

Storing friends' financial data means GDPR, a privacy policy, encrypted backups and account deletion — plan for these before phase 2 ships.

## Decisions to keep

- Money is `Decimal`, formatted with the user's locale currency.
- Every SwiftData property has a default value, and every model has `id: UUID` and `updatedAt`, so sync can be added later.
- Enums are stored as raw `String` properties with typed computed accessors.
- Calculations live in plain types under `Logic/`, separate from views, and are covered by Swift Testing tests.
- Minimum iOS is 18.0, so friends on older iOS can install it.
- Signing uses a free Personal Team: capabilities that need the paid Apple Developer Program (iCloud, push notifications, App Groups) fail to sign. A widget sharing data with the app needs App Groups, so it waits for the paid account.
- Bundle ID prefix: `com.dayshinandan`.

## Project structure

Standard Xcode layout, one type per file, grouped by role:

```
Spendz/
  Models/      SwiftData models and enums
  Logic/       pure calculation and date code
  Views/       SwiftUI screens and components
SpendzTests/   Swift Testing unit tests
SpendzUITests/
docs/          architecture notes and decisions
```

## How to write code here

- Before writing or changing code that uses an Apple framework (SwiftUI, SwiftData, Swift Charts, WidgetKit, UserNotifications, Swift Testing), look up the current API with Context7, and check Apple's developer documentation for anything Context7 doesn't cover. Use the newest API available for the iOS 18 minimum, with `#available` checks for anything newer.
- Write idiomatic, standard Swift: small views, clear names, value types for logic, no force unwraps outside tests.
- Keep comments short: a one-line `///` on non-obvious types and functions, and a brief note where the reason isn't clear from the code.
- Write the smallest change that does the job; add abstractions only when a second use appears.
- Add or update tests for every change to `Logic/`, then build and run the tests before calling work done.

## Git

- Commit and push only when the user asks.
- Commits are authored by the user alone, with no Claude co-author line.
- Work on `main` unless the user asks for a branch.
