//
//  CalorieEstimate.swift
//  LiftDays
//
//  Session calorie inputs + MET-based estimate.
//

import Foundation

struct CalorieDraft: Equatable {
    var durationMinutes: Int
    var bodyWeightKg: Double
    var intensity: CalorieIntensity

    var estimate: Double? { CalorieIntensity.activeCalories(duration: durationMinutes, bodyWeight: bodyWeightKg, intensity: intensity) }
}

enum CalorieIntensity: String, CaseIterable {
    case generalResistance, compoundLifts, vigorousResistance

    static let methodVersion: Int16 = 1

    var title: String {
        switch self {
        case .generalResistance: return "General resistance training"
        case .compoundLifts: return "Compound lifts / moderate-hard effort"
        case .vigorousResistance: return "Vigorous weightlifting / bodybuilding"
        }
    }

    var met: Double {
        switch self {
        case .generalResistance: return 3.5
        case .compoundLifts: return 5
        case .vigorousResistance: return 6
        }
    }

    static func activeCalories(duration: Int, bodyWeight: Double, intensity: CalorieIntensity) -> Double? {
        guard duration > 0, bodyWeight > 0 else { return nil }
        return (intensity.met - 1) * 3.5 * bodyWeight / 200 * Double(duration)
    }
}
