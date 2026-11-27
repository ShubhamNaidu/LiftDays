//
//  CoreDataModels.swift
//  LiftDays
//
//  UserProfile ─< WorkoutDay ─< MuscleSession ─< ExerciseEntry
//  UserProfile ─< WeightEntry
//  (Future per-set logging: ExerciseEntry ─< SetLog)
//

import CoreData

@objc(UserProfile)
final class UserProfile: NSManagedObject {
    @NSManaged var id: UUID?
    @NSManaged var displayName: String?
    @NSManaged var createdAt: Date?
    @NSManaged var updatedAt: Date?
    @NSManaged var workoutDays: Set<WorkoutDay>?
    @NSManaged var heightCm: Double
    @NSManaged var targetWeightKg: Double
    @NSManaged var unitSystemID: String?
    @NSManaged var weighInReminderEnabled: Bool
    @NSManaged var workoutReminderEnabled: Bool
    /// Minutes after midnight for the daily workout reminder (default 1140 = 7:00 PM).
    @NSManaged var workoutReminderMinutes: Int16
    @NSManaged var weights: Set<WeightEntry>?

    var unitSystem: UnitSystem {
        get { UnitSystem(rawValue: unitSystemID ?? "") ?? .metric }
        set { unitSystemID = newValue.rawValue }
    }
    /// nil when no target is set.
    var targetWeight: Double? { targetWeightKg > 0 ? targetWeightKg : nil }
    var hasBodyMetrics: Bool { heightCm > 0 }
    var orderedWeights: [WeightEntry] { (weights ?? []).sorted { ($0.date ?? .distantPast) < ($1.date ?? .distantPast) } }
    var latestWeightKg: Double? { orderedWeights.last?.weightKg }
    var workoutReminderTime: ReminderTime { ReminderTime(minutes: Int(workoutReminderMinutes)) }
    /// True when a workout with at least one muscle is saved for `date`.
    func hasWorkout(on date: Date, calendar: Calendar = .current) -> Bool {
        (workoutDays ?? []).contains { day in
            (day.date.map { calendar.isDate($0, inSameDayAs: date) } ?? false) && !(day.sessions ?? []).isEmpty
        }
    }
    var bmi: BMI? { latestWeightKg.flatMap { BMI(weightKg: $0, heightCm: heightCm) } }
}

@objc(WorkoutDay)
final class WorkoutDay: NSManagedObject {
    @NSManaged var id: UUID?
    @NSManaged var date: Date?
    @NSManaged var profile: UserProfile?
    @NSManaged var sessions: Set<MuscleSession>?
    @NSManaged var durationMinutes: Int16
    @NSManaged var bodyWeightKgAtWorkout: Double
    @NSManaged var calorieIntensityCategoryID: String?
    @NSManaged var estimatedActiveCalories: Double
    @NSManaged var calorieEstimateMethodVersion: Int16

    var orderedSessions: [MuscleSession] { (sessions ?? []).sorted { $0.order < $1.order } }
    var muscles: [Muscle] { orderedSessions.compactMap(\.muscle) }
}

@objc(MuscleSession)
final class MuscleSession: NSManagedObject {
    @NSManaged var id: UUID?
    @NSManaged var muscleID: String?
    @NSManaged var order: Int16
    @NSManaged var day: WorkoutDay?
    @NSManaged var exercises: Set<ExerciseEntry>?

    var muscle: Muscle? { muscleID.flatMap(Muscle.init(rawValue:)) }
    var orderedExercises: [ExerciseEntry] { (exercises ?? []).sorted { $0.order < $1.order } }
}

@objc(ExerciseEntry)
final class ExerciseEntry: NSManagedObject {
    @NSManaged var id: UUID?
    @NSManaged var name: String?
    @NSManaged var sets: Int32
    @NSManaged var durationMinutes: Int32
    @NSManaged var order: Int16
    @NSManaged var session: MuscleSession?
}

@objc(WeightEntry)
final class WeightEntry: NSManagedObject {
    @NSManaged var id: UUID?
    @NSManaged var date: Date?
    @NSManaged var weightKg: Double
    @NSManaged var profile: UserProfile?
}
