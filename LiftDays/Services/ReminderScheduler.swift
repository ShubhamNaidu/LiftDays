//
//  ReminderScheduler.swift
//  LiftDays
//
//  LOCAL notifications (UNUserNotificationCenter) for:
//    • the weekly weigh-in — Mondays at 5 PM, skipping weeks already logged or skipped
//    • the daily workout reminder — at the profile's chosen time, skipping today if a workout
//      is already logged
//  Local notifications need only the user's runtime permission — no Push Notifications
//  capability, entitlement, APNs or paid developer account.
//
//  A repeating trigger can't skip individual days/weeks, so we schedule individual requests
//  for a rolling window and rebuild them (`refresh`) on launch and after every relevant change.
//  iOS keeps at most 64 pending requests per app: 4 weigh-ins + 14 workout days per profile.
//

import UIKit
import UserNotifications

extension Notification.Name {
    /// Posted when a workout reminder is tapped; the calendar then opens today's workout page.
    static let openTodaysWorkout = Notification.Name("LiftDays.openTodaysWorkout")
}

final class ReminderScheduler: NSObject, UNUserNotificationCenterDelegate {
    static let shared = ReminderScheduler()

    static let weighInHour = 17
    private static let weighInWeeksAhead = 4
    private static let workoutDaysAhead = 14

    private enum Kind: String {
        case weighIn = "weighin"
        case workout = "workout"
    }

    private let center = UNUserNotificationCenter.current()
    private let policy = WeighInPolicy()

    /// Returns a profile by ID so foreground presentation can check whether it's still needed.
    var profileLookup: ((UUID) -> UserProfile?)?

    /// Profile whose "log today's workout" reminder was tapped, waiting for the calendar to handle it.
    private(set) var pendingWorkoutProfileID: UUID?

    func consumePendingWorkout(for profileID: UUID?) -> Bool {
        guard let profileID, pendingWorkoutProfileID == profileID else { return false }
        pendingWorkoutProfileID = nil
        return true
    }

    // MARK: Permission

    /// Asks once; later calls just report the current state.
    func requestAuthorizationIfNeeded(completion: ((Bool) -> Void)? = nil) {
        center.getNotificationSettings { [center] settings in
            switch settings.authorizationStatus {
            case .notDetermined:
                center.requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
                    DispatchQueue.main.async { completion?(granted) }
                }
            case .authorized, .provisional, .ephemeral:
                DispatchQueue.main.async { completion?(true) }
            default:
                DispatchQueue.main.async { completion?(false) }
            }
        }
    }

    // MARK: Scheduling

    private struct Plan {
        let kind: Kind
        let profileID: UUID
        let fire: Date
        let title: String
        let body: String
    }

    func reschedule(for profiles: [UserProfile], now: Date = Date()) {
        // Snapshot Core Data values on the calling (main) thread.
        var plans: [Plan] = []
        for profile in profiles {
            guard let id = profile.id else { continue }
            let name = profile.displayName?.split(separator: " ").first.map(String.init) ?? "there"

            if profile.weighInReminderEnabled {
                let lastEntry = profile.orderedWeights.last?.date
                let skipped = policy.skippedWeek(for: id)
                for fire in policy.upcomingReminderDates(from: now, count: Self.weighInWeeksAhead, hour: Self.weighInHour) {
                    let week = policy.weekStart(for: fire)
                    if let lastEntry, lastEntry >= week { continue }
                    if let skipped, policy.calendar.isDate(skipped, inSameDayAs: week) { continue }
                    plans.append(Plan(kind: .weighIn, profileID: id, fire: fire,
                                      title: "Weekly weigh-in", body: "Hi \(name), time to log this week's weight 📈"))
                }
            }

            if profile.workoutReminderEnabled {
                let fires = profile.workoutReminderTime.upcomingFireDates(from: now, days: Self.workoutDaysAhead) { profile.hasWorkout(on: $0) }
                for fire in fires {
                    plans.append(Plan(kind: .workout, profileID: id, fire: fire,
                                      title: "Log today's workout 💪", body: "Hi \(name), what did you train today? Tap to log it."))
                }
            }
        }

        center.getPendingNotificationRequests { [center] pending in
            let prefixes = [Kind.weighIn, .workout].map { "\($0.rawValue)." }
            let ours = pending.map(\.identifier).filter { id in prefixes.contains { id.hasPrefix($0) } }
            center.removePendingNotificationRequests(withIdentifiers: ours)
            for plan in plans {
                let content = UNMutableNotificationContent()
                content.title = plan.title
                content.body = plan.body
                content.sound = .default
                content.userInfo = ["profileID": plan.profileID.uuidString, "kind": plan.kind.rawValue]
                var components = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: plan.fire)
                components.second = 0
                let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
                let day = plan.fire.formatted(.iso8601.year().month().day())
                let identifier = "\(plan.kind.rawValue).\(plan.profileID.uuidString).\(day)"
                center.add(UNNotificationRequest(identifier: identifier, content: content, trigger: trigger))
            }
        }
    }

    /// Convenience: reschedule for every profile in the store.
    func refresh(using repository: ProfileRepository) {
        reschedule(for: (try? repository.profiles()) ?? [])
    }

    // MARK: UNUserNotificationCenterDelegate

    /// While the app is open, only show a banner if it's still relevant.
    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification,
                                withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        let info = notification.request.content.userInfo
        let idString = info["profileID"] as? String
        let kind = (info["kind"] as? String).flatMap(Kind.init(rawValue:)) ?? .weighIn
        DispatchQueue.main.async { [policy, profileLookup] in
            guard let id = idString.flatMap(UUID.init(uuidString:)), let profile = profileLookup?(id) else {
                return completionHandler([.banner, .sound])
            }
            let stillNeeded: Bool
            switch kind {
            case .weighIn: stillNeeded = policy.isDue(lastEntryDate: profile.orderedWeights.last?.date, skippedWeek: policy.skippedWeek(for: id))
            case .workout: stillNeeded = !profile.hasWorkout(on: Date())
            }
            completionHandler(stillNeeded ? [.banner, .sound] : [])
        }
    }

    /// Weigh-in: opening the app is enough (the calendar's due-check shows the sheet).
    /// Workout: remember the profile and ask the calendar to open today's workout page.
    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse,
                                withCompletionHandler completionHandler: @escaping () -> Void) {
        let info = response.notification.request.content.userInfo
        if (info["kind"] as? String) == Kind.workout.rawValue, let id = (info["profileID"] as? String).flatMap(UUID.init(uuidString:)) {
            DispatchQueue.main.async { [weak self] in
                self?.pendingWorkoutProfileID = id
                NotificationCenter.default.post(name: .openTodaysWorkout, object: nil)
            }
        }
        completionHandler()
    }
}
