//
//  ExerciseMetric.swift
//  LiftDays
//

import Foundation

/// How an exercise's volume is logged: strength work counts sets, cardio counts minutes.
enum ExerciseMetric: Equatable {
    case sets, minutes

    var title: String { self == .sets ? "Sets" : "Duration" }
    var range: ClosedRange<Int> { self == .sets ? 1...20 : 1...300 }
    var step: Int { self == .sets ? 1 : 5 }
    var defaultValue: Int { self == .sets ? 3 : 20 }
    /// Short unit shown next to a bare number ("4 sets" / "30 min").
    func unit(for value: Int) -> String { self == .sets ? (value == 1 ? "set" : "sets") : "min" }
    func format(_ value: Int) -> String {
        if self == .minutes && value == 0 { return "Tap to set duration" }
        if self == .minutes && value >= 60 {
            let hours = value / 60, minutes = value % 60
            return minutes == 0 ? "\(hours) hr" : "\(hours) hr \(minutes) min"
        }
        return "\(value) \(unit(for: value))"
    }
}
