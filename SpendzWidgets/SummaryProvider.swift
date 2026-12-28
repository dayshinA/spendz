import SwiftData
import WidgetKit

struct SummaryEntry: TimelineEntry {
    let date: Date
    /// Nil until the user has set up the app.
    let summary: WidgetSummary?
}

/// Reads the app's data for all the widgets. The app reloads them after every change,
/// so only the day changes between entries.
struct SummaryProvider: TimelineProvider {
    private static let daysPlanned = 7

    func placeholder(in context: Context) -> SummaryEntry { .sample }

    func getSnapshot(in context: Context, completion: @escaping (SummaryEntry) -> Void) {
        let entry = entries(on: [.now])[0]
        // The widget gallery shows made-up figures until there are real ones.
        completion(context.isPreview && entry.summary == nil ? .sample : entry)
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<SummaryEntry>) -> Void) {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: .now)
        let nextDays = (1..<Self.daysPlanned).compactMap { calendar.date(byAdding: .day, value: $0, to: today) }
        completion(Timeline(entries: entries(on: [.now] + nextDays), policy: .atEnd))
    }

    /// One entry for each date, without figures if there is no data to read.
    private func entries(on dates: [Date]) -> [SummaryEntry] {
        let summaries = (try? summaries(on: dates)) ?? [:]
        return dates.map { SummaryEntry(date: $0, summary: summaries[$0]) }
    }

    private func summaries(on dates: [Date]) throws -> [Date: WidgetSummary] {
        guard let container = try SpendzStore.makeReadOnlyContainer() else { return [:] }
        // Not the main context, which doesn't keep the container alive.
        let context = ModelContext(container)
        guard let profile = try context.fetch(FetchDescriptor<Profile>()).first else { return [:] }
        let accounts = try context.fetch(FetchDescriptor<Account>(sortBy: [SortDescriptor(\.name)]))
        let incomes = try context.fetch(FetchDescriptor<Income>())
        let payments = try context.fetch(FetchDescriptor<Payment>())
        return withExtendedLifetime(context) {
            Dictionary(uniqueKeysWithValues: dates.map {
                ($0, WidgetSummary(profile: profile, accounts: accounts, incomes: incomes, payments: payments, on: $0))
            })
        }
    }
}
