//
//  BMI.swift
//  LiftDays
//
//  Body Mass Index = kg / m², with WHO adult categories.
//

import UIKit

enum BMICategory: CaseIterable {
    case underweight, normal, overweight, obese

    /// WHO adult cut-offs.
    static let normalLowerBound = 18.5
    static let overweightLowerBound = 25.0
    static let obeseLowerBound = 30.0

    init(bmi: Double) {
        switch bmi {
        case ..<Self.normalLowerBound: self = .underweight
        case ..<Self.overweightLowerBound: self = .normal
        case ..<Self.obeseLowerBound: self = .overweight
        default: self = .obese
        }
    }

    var title: String {
        switch self {
        case .underweight: return "Underweight"
        case .normal: return "Normal"
        case .overweight: return "Overweight"
        case .obese: return "Obese"
        }
    }

    var range: String {
        switch self {
        case .underweight: return "< 18.5"
        case .normal: return "18.5 – 24.9"
        case .overweight: return "25 – 29.9"
        case .obese: return "≥ 30"
        }
    }

    var note: String {
        switch self {
        case .underweight: return "Below the healthy range for your height."
        case .normal: return "You're in the healthy range. Keep it up!"
        case .overweight: return "A little above the healthy range."
        case .obese: return "Well above the healthy range."
        }
    }

    var color: UIColor {
        switch self {
        case .underweight: return .dynamic(light: 0x1E6FD9, dark: 0x5AA9FF)
        case .normal: return .dynamic(light: 0x2E8B3A, dark: 0x7BE07F)
        case .overweight: return .dynamic(light: 0xC96A00, dark: 0xFFA24C)
        case .obese: return .dynamic(light: 0xD32F2F, dark: 0xFF6B6B)
        }
    }
}

struct BMI: Equatable {
    /// Rounded to one decimal place.
    let value: Double

    var category: BMICategory { BMICategory(bmi: value) }

    init?(weightKg: Double, heightCm: Double) {
        guard weightKg > 0, heightCm > 0 else { return nil }
        let metres = heightCm / 100
        value = ((weightKg / (metres * metres)) * 10).rounded() / 10
    }

    var formatted: String { value.formatted(.number.precision(.fractionLength(1))) }

    /// Weights (kg) that give a "Normal" BMI for this height.
    static func healthyWeightRange(heightCm: Double) -> ClosedRange<Double>? {
        guard heightCm > 0 else { return nil }
        let squared = pow(heightCm / 100, 2)
        return (BMICategory.normalLowerBound * squared)...(24.9 * squared)
    }
}
