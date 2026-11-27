//
//  ProfileRepository.swift
//  LiftDays
//
//  Profiles and their weigh-ins.
//

import CoreData

final class ProfileRepository {
    private let context: NSManagedObjectContext
    private let calendar: Calendar

    init(context: NSManagedObjectContext, calendar: Calendar = .current) {
        self.context = context
        self.calendar = calendar
    }

    // MARK: Profiles

    func profiles() throws -> [UserProfile] {
        let request = NSFetchRequest<UserProfile>(entityName: "UserProfile")
        request.sortDescriptors = [NSSortDescriptor(key: "createdAt", ascending: true)]
        return try context.fetch(request)
    }

    func createProfile(_ draft: ProfileDraft) throws -> UserProfile {
        let profile = UserProfile(context: context)
        profile.id = UUID()
        profile.createdAt = Date()
        apply(draft, to: profile)
        if let weight = draft.weightKg { insertWeight(weight, on: Date(), for: profile) }
        try context.save()
        return profile
    }

    func update(_ profile: UserProfile, with draft: ProfileDraft) throws {
        apply(draft, to: profile)
        try context.save()
    }

    func setTargetWeight(_ kg: Double?, for profile: UserProfile) throws {
        profile.targetWeightKg = kg ?? 0
        profile.updatedAt = Date()
        try context.save()
    }

    func setReminderEnabled(_ enabled: Bool, for profile: UserProfile) throws {
        profile.weighInReminderEnabled = enabled
        try context.save()
    }

    func setWorkoutReminder(enabled: Bool, time: ReminderTime, for profile: UserProfile) throws {
        profile.workoutReminderEnabled = enabled
        profile.workoutReminderMinutes = Int16(time.minutes)
        try context.save()
    }

    private func apply(_ draft: ProfileDraft, to profile: UserProfile) {
        profile.displayName = draft.trimmedName
        profile.unitSystem = draft.unitSystem
        profile.heightCm = draft.heightCm ?? 0
        profile.targetWeightKg = draft.targetWeightKg ?? 0
        profile.weighInReminderEnabled = draft.reminderEnabled
        profile.workoutReminderEnabled = draft.workoutReminderEnabled
        profile.workoutReminderMinutes = Int16(draft.workoutReminderTime.minutes)
        profile.updatedAt = Date()
    }

    // MARK: Weights

    /// Oldest first.
    func weights(for profile: UserProfile) throws -> [WeightEntry] {
        let request = NSFetchRequest<WeightEntry>(entityName: "WeightEntry")
        request.predicate = NSPredicate(format: "profile == %@", profile)
        request.sortDescriptors = [NSSortDescriptor(key: "date", ascending: true)]
        return try context.fetch(request)
    }

    func latestWeight(for profile: UserProfile) throws -> WeightEntry? {
        try weights(for: profile).last
    }

    /// Logs a weight for `date`; replaces an existing entry on the same day.
    @discardableResult
    func logWeight(_ kg: Double, on date: Date = Date(), for profile: UserProfile) throws -> WeightEntry {
        let entry = insertWeight(kg, on: date, for: profile)
        profile.updatedAt = Date()
        try context.save()
        return entry
    }

    func deleteWeight(_ entry: WeightEntry) throws {
        context.delete(entry)
        try context.save()
    }

    @discardableResult
    private func insertWeight(_ kg: Double, on date: Date, for profile: UserProfile) -> WeightEntry {
        let day = calendar.startOfDay(for: date)
        let existing = (profile.weights ?? []).first { $0.date.map { calendar.isDate($0, inSameDayAs: day) } ?? false }
        let entry = existing ?? WeightEntry(context: context)
        entry.id = entry.id ?? UUID()
        entry.date = day
        entry.weightKg = kg
        entry.profile = profile
        return entry
    }
}
