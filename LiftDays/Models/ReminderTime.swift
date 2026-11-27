//
//  ReminderTime.swift
//  LiftDays
//
//  A time of day (hour + minute) stored as minutes after midnight.
//

import Foundation

struct ReminderTime: Equatable {
    static let defaultWorkout = ReminderTime(hour: 19, minute: 0)

    let minutes: Int

    init(minutes: Int) { self.minutes = min(max(minutes, 0), 24 * 60 - 1) }
    init(hour: Int, minute: Int) { self.init(minutes: hour * 60 + minute) }

    var hour: Int { minutes / 60 }
    var minute: Int { minutes % 60 }

    init(date: Date, calendar: Calendar = .current) {
        let parts = calendar.dateComponents([.hour, .minute], from: date)
        self.init(hour: parts.hour ?? 19, minute: parts.minute ?? 0)
    }

    /// Today at this time (for UIDatePicker).
    func date(on day: Date = Date(), calendar: Calendar = .current) -> Date {
        calendar.date(bySettingHour: hour, minute: minute, second: 0, of: day) ?? day
    }

    /// Localized, e.g. "7:00 PM" or "19:00".
    var formatted: String { date().formatted(date: .omitted, time: .shortened) }
}

extension ReminderTime {
    /// Fire dates at this time for the next `days` days, starting today, that are still in the
    /// future and not excluded by `skip` (e.g. a day that already has a workout).
    func upcomingFireDates(from now: Date = Date(), days: Int, calendar: Calendar = .current, skip: (Date) -> Bool = { _ in false }) -> [Date] {
        let today = calendar.startOfDay(for: now)
        return (0..<days).compactMap { offset in
            guard let day = calendar.date(byAdding: .day, value: offset, to: today) else { return nil }
            let fire = date(on: day, calendar: calendar)
            return fire > now && !skip(day) ? fire : nil
        }
    }
}
