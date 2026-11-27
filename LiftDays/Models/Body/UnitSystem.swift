//
//  UnitSystem.swift
//  LiftDays
//
//  Display units per profile. Everything is stored in metric (kg, cm).
//

import Foundation

enum UnitSystem: String, CaseIterable {
    case metric, imperial

    static let poundsPerKilogram = 2.20462
    static let centimetresPerInch = 2.54

    var title: String { self == .metric ? "Metric (kg, cm)" : "Imperial (lb, ft)" }
    var shortTitle: String { self == .metric ? "Metric" : "Imperial" }
    var weightUnit: String { self == .metric ? "kg" : "lb" }

    // MARK: Weight

    /// kg → display value (kg or lb).
    func displayWeight(fromKg kg: Double) -> Double { self == .metric ? kg : kg * Self.poundsPerKilogram }
    /// Display value (kg or lb) → kg.
    func kilograms(fromDisplay value: Double) -> Double { self == .metric ? value : value / Self.poundsPerKilogram }

    func formatWeight(kg: Double, includeUnit: Bool = true) -> String {
        let value = displayWeight(fromKg: kg)
        let number = value.formatted(.number.precision(.fractionLength(0...1)))
        return includeUnit ? "\(number) \(weightUnit)" : number
    }

    /// Signed change, e.g. "−0.6 kg" / "+1.2 lb".
    func formatWeightChange(kg: Double) -> String {
        let value = displayWeight(fromKg: kg)
        let magnitude = abs(value).formatted(.number.precision(.fractionLength(0...1)))
        if abs(value) < 0.05 { return "0 \(weightUnit)" }
        return "\(value < 0 ? "−" : "+")\(magnitude) \(weightUnit)"
    }

    // MARK: Height

    static func feetAndInches(fromCm cm: Double) -> (feet: Int, inches: Int) {
        let totalInches = Int((cm / centimetresPerInch).rounded())
        return (totalInches / 12, totalInches % 12)
    }

    static func centimetres(feet: Int, inches: Double) -> Double {
        (Double(feet) * 12 + inches) * centimetresPerInch
    }

    func formatHeight(cm: Double) -> String {
        guard self == .imperial else { return "\(Int(cm.rounded())) cm" }
        let (feet, inches) = Self.feetAndInches(fromCm: cm)
        return "\(feet)′ \(inches)″"
    }
}

/// Parses user-typed decimals in either "72.5" or "72,5" form.
func parseDecimal(_ text: String?) -> Double? {
    guard let text = text?.trimmingCharacters(in: .whitespaces), !text.isEmpty else { return nil }
    return Double(text.replacingOccurrences(of: ",", with: "."))
}
