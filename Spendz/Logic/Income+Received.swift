import Foundation

extension Income {
    /// What arrives from `start` up to, but not including, `end`, which are the start of one month and of the next.
    /// Pay in weeks counts its real paydays, or its monthly equivalent until the user sets one.
    func received(inMonthFrom start: Date, to end: Date, calendar: Calendar = .current) -> Decimal {
        if let receivedOn {
            return receivedOn >= start && receivedOn < end ? amount : 0
        }
        guard let interval = schedule.daysBetweenPaydays, let knownPayday else { return monthlyAmount }
        let known = calendar.startOfDay(for: knownPayday)
        let toStart = calendar.dateComponents([.day], from: known, to: start).day ?? 0
        let days = calendar.dateComponents([.day], from: start, to: end).day ?? 0
        // How many days into the month its first payday falls. The known one can be before or after the month.
        let first = ((-toStart) % interval + interval) % interval
        return first < days ? amount * Decimal((days - 1 - first) / interval + 1) : 0
    }
}
