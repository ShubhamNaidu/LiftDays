//
//  DailyThought.swift
//  LiftDays
//
//  Original, unattributed lines. A random one is shown on every launch (never repeating the last).
//

import Foundation

enum DailyThought {
    static let all: [String] = [
        "Strength is built on the days you didn't feel like showing up.",
        "The weight doesn't care about your excuses. Neither should you.",
        "Small plates, added often, move mountains.",
        "Consistency beats intensity when intensity doesn't show up.",
        "Rest is part of the program, not a break from it.",
        "Today's warm-up is yesterday's max.",
        "Progress hides in the reps nobody sees.",
        "Lift with patience. Results run on their own clock.",
        "A logged workout is a promise you kept to yourself.",
        "You don't find discipline. You build it, one set at a time.",
        "Form first. Ego last.",
        "The bar is honest: it shows exactly what you've earned.",
        "Showing up is the first rep.",
        "Every strong body was once a beginner's body.",
        "Sore today, stronger this week.",
        "Chase better, not perfect.",
        "Sleep, eat, lift, repeat. Simple isn't easy, but it works.",
        "The hardest weight to move is the one on the couch.",
        "Your only competition is last week's log.",
        "Slow reps, strong mind.",
        "Motivation starts the session. Habit finishes it.",
        "Don't wish for lighter weights. Build stronger hands.",
        "One more set is how good becomes great.",
        "Recovery is where the growth actually happens.",
        "Respect the deload. Champions are patient.",
        "Breathe, brace, lift. Then do it again.",
        "A missed day is a pause, not a stop.",
        "Strength you build in the gym follows you out of it.",
        "Leave the gym a little stronger than you walked in.",
        "Count the days you showed up, not the days you didn't.",
        "Heavy days build muscle. Light days build longevity.",
        "Train the body you have for the life you want.",
        "Grit is just effort that refuses to quit.",
        "Good technique turns effort into results.",
        "The plan works when you work the plan.",
        "You are one workout away from a better mood.",
        "Stack small wins until they look like big ones.",
        "Discipline is remembering what you want most.",
        "Quiet effort, loud results.",
        "Today counts. Make it a rep, not a regret."
    ]

    private static let lastIndexKey = "lastThoughtIndex"

    /// A random thought, never the same one as the previous launch.
    static func random(defaults: UserDefaults = .standard) -> String {
        let last = defaults.object(forKey: lastIndexKey) as? Int
        var index = Int.random(in: all.indices)
        if all.count > 1, index == last { index = (index + Int.random(in: 1..<all.count)) % all.count }
        defaults.set(index, forKey: lastIndexKey)
        return all[index]
    }
}
