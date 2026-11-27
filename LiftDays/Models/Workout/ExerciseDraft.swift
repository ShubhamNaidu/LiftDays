//
//  ExerciseDraft.swift
//  LiftDays
//

import Foundation

struct ExerciseDraft: Equatable {
    var name: String
    var sets: Int = 0
    var durationMinutes: Int = 0
    // Future per-set logging: add `var setLogs: [SetDraft]` (reps, weight) here and a
    // matching `SetLog` entity under ExerciseEntry. `sets` can then derive from `setLogs.count`.

    init(name: String, sets: Int = 0, durationMinutes: Int = 0) {
        self.name = name; self.sets = sets; self.durationMinutes = durationMinutes
    }

    init(name: String, metric: ExerciseMetric, value: Int) {
        self.init(name: name)
        self[metric] = value
    }

    /// The value tracked by `metric` (sets for strength, minutes for cardio).
    subscript(metric: ExerciseMetric) -> Int {
        get { metric == .sets ? sets : durationMinutes }
        set { if metric == .sets { sets = newValue } else { durationMinutes = newValue } }
    }
}

extension MuscleSessionDraft {
    var metric: ExerciseMetric { muscle.metric }
    var total: Int { exercises.reduce(0) { $0 + $1[metric] } }
}
