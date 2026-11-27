//
//  WeighInPolicy.swift
//  LiftDays
//
//  Weekly weigh-ins run Monday → Sunday. A weigh-in is "due" from Monday until the
//  user logs a weight (or taps "Skip this week").
//

import Foundation

struct WeighInPolicy {
    let calendar: Calendar

    init(calendar base: Calendar = .current) {
        var calendar = base
        calendar.firstWeekday = 2 // Monday
        self.calendar = calendar
    }

    /// Monday 00:00 of the week containing `date`.
    func weekStart(for date: Date) -> Date {
        calendar.dateInterval(of: .weekOfYear, for: date)?.start ?? calendar.startOfDay(for: date)
    }

    func isDue(now: Date = Date(), lastEntryDate: Date?, skippedWeek: Date?) -> Bool {
        let thisWeek = weekStart(for: now)
        if let skippedWeek, calendar.isDate(skippedWeek, inSameDayAs: thisWeek) { return false }
        guard let lastEntryDate else { return true }
        return lastEntryDate < thisWeek
    }

    /// The next `count` Mondays at `hour`:00 that are still in the future (this Monday included if not passed).
    func upcomingReminderDates(from now: Date = Date(), count: Int, hour: Int = 17) -> [Date] {
        var dates: [Date] = []
        var monday = weekStart(for: now)
        while dates.count < count {
            if let fire = calendar.date(bySettingHour: hour, minute: 0, second: 0, of: monday), fire > now {
                dates.append(fire)
            }
            guard let next = calendar.date(byAdding: .weekOfYear, value: 1, to: monday) else { break }
            monday = next
        }
        return dates
    }

    // MARK: Skip storage (per profile)

    private static func skipKey(_ profileID: UUID) -> String { "weighInSkippedWeek.\(profileID.uuidString)" }

    func skippedWeek(for profileID: UUID, defaults: UserDefaults = .standard) -> Date? {
        defaults.object(forKey: Self.skipKey(profileID)) as? Date
    }

    func skipThisWeek(for profileID: UUID, now: Date = Date(), defaults: UserDefaults = .standard) {
        defaults.set(weekStart(for: now), forKey: Self.skipKey(profileID))
    }
}
