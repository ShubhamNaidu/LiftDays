//
//  WorkoutDraft.swift
//  LiftDays
//
//  Plain value types the UI edits. WorkoutRepository maps them to/from Core Data.
//

import Foundation

struct WorkoutDraft: Equatable {
    var sessions: [MuscleSessionDraft] = []
    var calories: CalorieDraft?

    var isEmpty: Bool { sessions.isEmpty && calories == nil }
    var muscles: [Muscle] { sessions.map(\.muscle) }
}

struct MuscleSessionDraft: Equatable {
    let muscle: Muscle
    var exercises: [ExerciseDraft] = []
}
