//
//  WorkoutRepository.swift
//  LiftDays
//

import CoreData

final class WorkoutRepository {
    private let context: NSManagedObjectContext
    private let calendar: Calendar

    init(context: NSManagedObjectContext, calendar: Calendar = .current) {
        self.context = context
        self.calendar = calendar
    }

    // MARK: Days

    func days(in month: Date, profile: UserProfile) throws -> [WorkoutDay] {
        guard let interval = calendar.dateInterval(of: .month, for: month) else { return [] }
        let request = NSFetchRequest<WorkoutDay>(entityName: "WorkoutDay")
        request.predicate = NSPredicate(format: "profile == %@ AND date >= %@ AND date < %@", profile, interval.start as NSDate, interval.end as NSDate)
        request.relationshipKeyPathsForPrefetching = ["sessions"]
        return try context.fetch(request)
    }

    func day(on date: Date, profile: UserProfile) throws -> WorkoutDay? {
        let start = calendar.startOfDay(for: date)
        guard let end = calendar.date(byAdding: .day, value: 1, to: start) else { return nil }
        let request = NSFetchRequest<WorkoutDay>(entityName: "WorkoutDay")
        request.fetchLimit = 1
        request.predicate = NSPredicate(format: "profile == %@ AND date >= %@ AND date < %@", profile, start as NSDate, end as NSDate)
        return try context.fetch(request).first
    }

    func draft(on date: Date, profile: UserProfile) throws -> WorkoutDraft {
        guard let day = try day(on: date, profile: profile) else { return WorkoutDraft() }
        let sessions = day.orderedSessions.compactMap { session -> MuscleSessionDraft? in
            guard let muscle = session.muscle else { return nil }
            let exercises = session.orderedExercises.map { ExerciseDraft(name: $0.name ?? "Exercise", sets: Int($0.sets), durationMinutes: Int($0.durationMinutes)) }
            return MuscleSessionDraft(muscle: muscle, exercises: exercises)
        }
        var calories: CalorieDraft?
        if let intensity = day.calorieIntensityCategoryID.flatMap(CalorieIntensity.init(rawValue:)), day.durationMinutes > 0, day.bodyWeightKgAtWorkout > 0 {
            calories = CalorieDraft(durationMinutes: Int(day.durationMinutes), bodyWeightKg: day.bodyWeightKgAtWorkout, intensity: intensity)
        }
        return WorkoutDraft(sessions: sessions, calories: calories)
    }

    /// Writes the draft for `date`, replacing what was there. An empty draft deletes the day.
    func save(_ draft: WorkoutDraft, on date: Date, profile: UserProfile) throws {
        let existing = try day(on: date, profile: profile)
        guard !draft.isEmpty else {
            if let existing { context.delete(existing); try context.save() }
            return
        }

        let target = existing ?? WorkoutDay(context: context)
        target.id = target.id ?? UUID()
        target.date = calendar.startOfDay(for: date)
        target.profile = profile
        target.durationMinutes = Int16(clamping: draft.calories?.durationMinutes ?? 0)
        target.bodyWeightKgAtWorkout = draft.calories?.bodyWeightKg ?? 0
        target.calorieIntensityCategoryID = draft.calories?.intensity.rawValue
        target.estimatedActiveCalories = draft.calories?.estimate ?? 0
        target.calorieEstimateMethodVersion = CalorieIntensity.methodVersion

        target.sessions?.forEach(context.delete)
        target.sessions = []
        for (sessionIndex, sessionDraft) in draft.sessions.enumerated() {
            let session = MuscleSession(context: context)
            session.id = UUID()
            session.muscleID = sessionDraft.muscle.rawValue
            session.order = Int16(sessionIndex)
            session.day = target
            for (exerciseIndex, exerciseDraft) in sessionDraft.exercises.enumerated() {
                let entry = ExerciseEntry(context: context)
                entry.id = UUID()
                entry.name = exerciseDraft.name
                entry.sets = Int32(exerciseDraft.sets)
                entry.durationMinutes = Int32(exerciseDraft.durationMinutes)
                entry.order = Int16(exerciseIndex)
                entry.session = session
            }
        }
        profile.updatedAt = Date()
        try context.save()
    }

    // MARK: Exercises

    /// Custom exercise names this profile has logged before for `muscle` (not in the built-in list).
    func customExerciseNames(for muscle: Muscle, profile: UserProfile) throws -> [String] {
        let request = NSFetchRequest<NSDictionary>(entityName: "ExerciseEntry")
        request.resultType = .dictionaryResultType
        request.propertiesToFetch = ["name"]
        request.returnsDistinctResults = true
        request.predicate = NSPredicate(format: "session.muscleID == %@ AND session.day.profile == %@", muscle.rawValue, profile)
        let builtIn = Set(muscle.exercises.map { $0.lowercased() })
        let names = try context.fetch(request).compactMap { $0["name"] as? String }
        return Array(Set(names.filter { !builtIn.contains($0.lowercased()) }))
            .sorted { $0.localizedStandardCompare($1) == .orderedAscending }
    }
}
