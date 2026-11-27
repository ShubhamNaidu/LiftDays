//
//  Muscle.swift
//  LiftDays
//

import UIKit

enum Muscle: String, CaseIterable {
    case chest, back, biceps, triceps, core, shoulders, legs, cardio, other

    var title: String {
        switch self {
        case .chest: return "Chest"
        case .back: return "Back"
        case .biceps: return "Biceps"
        case .triceps: return "Triceps"
        case .core: return "Core"
        case .shoulders: return "Shoulders"
        case .legs: return "Legs"
        case .cardio: return "Cardio"
        case .other: return "Other"
        }
    }

    /// Compact label for the narrow calendar cells.
    var shortTitle: String {
        switch self {
        case .shoulders: return "Shldr"
        default: return title
        }
    }

    var symbolName: String {
        switch self {
        case .chest: return "figure.strengthtraining.traditional"
        case .back: return "figure.rower"
        case .biceps: return "dumbbell.fill"
        case .triceps: return "figure.strengthtraining.functional"
        case .core: return "figure.core.training"
        case .shoulders: return "figure.arms.open"
        case .legs: return "figure.step.training"
        case .cardio: return "figure.run"
        case .other: return "figure.cross.training"
        }
    }

    var symbol: UIImage? { UIImage(systemName: symbolName) ?? UIImage(systemName: "dumbbell.fill") }

    /// Readable as text on both light and dark surfaces.
    var color: UIColor {
        switch self {
        case .chest: return .dynamic(light: 0xD32F2F, dark: 0xFF6B6B)
        case .back: return .dynamic(light: 0x1565C0, dark: 0x5AA9FF)
        case .biceps: return .dynamic(light: 0xC25E00, dark: 0xFFA24C)
        case .triceps: return .dynamic(light: 0x7B1FA2, dark: 0xC48BFF)
        case .core: return .dynamic(light: 0x8A6D00, dark: 0xFFD54F)
        case .shoulders: return .dynamic(light: 0x00796B, dark: 0x4DD0C1)
        case .legs: return .dynamic(light: 0x2E7D32, dark: 0x7BE07F)
        case .cardio: return .dynamic(light: 0xC2185B, dark: 0xFF7AB6)
        case .other: return .dynamic(light: 0x5F6368, dark: 0xB0B3B8)
        }
    }

    /// Cardio is logged as a duration; everything else in sets.
    var metric: ExerciseMetric { self == .cardio ? .minutes : .sets }

    /// Built-in exercises for this muscle, alphabetically sorted.
    var exercises: [String] {
        (Self.catalog[self] ?? []).sorted { $0.localizedStandardCompare($1) == .orderedAscending }
    }

    private static let catalog: [Muscle: [String]] = [
        .chest: ["Barbell Bench Press", "Incline Barbell Bench Press", "Decline Bench Press", "Dumbbell Bench Press", "Incline Dumbbell Press", "Dumbbell Chest Fly", "Cable Crossover", "Low-to-High Cable Fly", "Pec Deck Machine", "Machine Chest Press", "Push-Up", "Chest Dip"],
        .back: ["Pull-Up", "Chin-Up", "Lat Pulldown", "Close-Grip Lat Pulldown", "Barbell Bent-Over Row", "Single-Arm Dumbbell Row", "Seated Cable Row", "T-Bar Row", "Machine Row", "Deadlift", "Straight-Arm Pulldown", "Back Extension"],
        .biceps: ["Barbell Curl", "EZ-Bar Curl", "Alternating Dumbbell Curl", "Hammer Curl", "Preacher Curl", "Incline Dumbbell Curl", "Concentration Curl", "Cable Curl", "Spider Curl", "Reverse Curl"],
        .triceps: ["Cable Triceps Pushdown", "Rope Pushdown", "Overhead Triceps Extension", "Overhead Cable Extension", "EZ-Bar Skull Crusher", "Close-Grip Bench Press", "Triceps Dip", "Dumbbell Kickback", "Diamond Push-Up", "Single-Arm Cable Extension"],
        .core: ["Plank", "Side Plank", "Crunch", "Cable Crunch", "Bicycle Crunch", "Hanging Knee Raise", "Hanging Leg Raise", "Ab Wheel Rollout", "Russian Twist", "Dead Bug", "Pallof Press", "Mountain Climber"],
        .shoulders: ["Overhead Press", "Seated Dumbbell Shoulder Press", "Arnold Press", "Machine Shoulder Press", "Dumbbell Lateral Raise", "Cable Lateral Raise", "Front Raise", "Reverse Pec Deck Fly", "Face Pull", "Upright Row", "Barbell Shrug", "Dumbbell Shrug"],
        .legs: ["Barbell Back Squat", "Front Squat", "Goblet Squat", "Hack Squat", "Leg Press", "Leg Extension", "Romanian Deadlift", "Lying Leg Curl", "Seated Leg Curl", "Bulgarian Split Squat", "Walking Lunge", "Barbell Hip Thrust", "Standing Calf Raise", "Seated Calf Raise"],
        .cardio: ["Treadmill Run", "Outdoor Run", "Incline Walk", "Cycling", "Spin Class", "Rowing Machine", "Elliptical", "Stair Climber", "Jump Rope", "Swimming", "HIIT Intervals", "Assault Bike"],
        .other: ["Kettlebell Swing", "Burpee", "Battle Rope Waves", "Sled Push", "Farmer's Carry", "Wrist Curl", "Reverse Wrist Curl", "Box Jump", "Medicine Ball Slam", "Stretching / Mobility"]
    ]
}
