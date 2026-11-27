//
//  WorkoutDatePolicy.swift
//  LiftDays
//

import Foundation

struct WorkoutDatePolicy {
    let calendar: Calendar
    let now: Date

    init(calendar: Calendar = .current, now: Date = Date()) {
        self.calendar = calendar
        self.now = now
    }

    func canEdit(_ date: Date) -> Bool {
        calendar.startOfDay(for: date) <= calendar.startOfDay(for: now)
    }
}
