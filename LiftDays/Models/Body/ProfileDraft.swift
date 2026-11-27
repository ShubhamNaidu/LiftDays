//
//  ProfileDraft.swift
//  LiftDays
//
//  Form values for creating / editing a profile. Always metric internally.
//

import Foundation

struct ProfileDraft: Equatable {
    static let heightRangeCm: ClosedRange<Double> = 100...250
    static let weightRangeKg: ClosedRange<Double> = 25...300

    var name = ""
    var unitSystem: UnitSystem = .metric
    var heightCm: Double?
    /// Only used when creating a profile (becomes the first weigh-in).
    var weightKg: Double?
    var targetWeightKg: Double?
    var reminderEnabled = true
    var workoutReminderEnabled = true
    var workoutReminderTime = ReminderTime.defaultWorkout

    var trimmedName: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }

    var isHeightValid: Bool { heightCm.map(Self.heightRangeCm.contains) ?? false }
    var isWeightValid: Bool { weightKg.map(Self.weightRangeKg.contains) ?? false }
    var isTargetValid: Bool { targetWeightKg.map(Self.weightRangeKg.contains) ?? true }

    func isValid(requiresWeight: Bool) -> Bool {
        !trimmedName.isEmpty && isHeightValid && isTargetValid && (!requiresWeight || isWeightValid)
    }

    init() {}

    init(profile: UserProfile) {
        name = profile.displayName ?? ""
        unitSystem = profile.unitSystem
        heightCm = profile.heightCm > 0 ? profile.heightCm : nil
        weightKg = profile.latestWeightKg
        targetWeightKg = profile.targetWeight
        reminderEnabled = profile.weighInReminderEnabled
        workoutReminderEnabled = profile.workoutReminderEnabled
        workoutReminderTime = profile.workoutReminderTime
    }
}
