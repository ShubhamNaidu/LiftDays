//
//  UIViewController+ValueEntry.swift
//  LiftDays
//

import UIKit

extension UIViewController {
    /// Alert with a number field for typing an exact sets count or duration in minutes.
    func presentValueEntry(metric: ExerciseMetric, current: Int, title: String? = nil, onSave: @escaping (Int) -> Void) {
        let range = metric.range
        let alert = UIAlertController(
            title: title ?? metric.title,
            message: metric == .sets ? "Number of sets (\(range.lowerBound)–\(range.upperBound))" : "Minutes (\(range.lowerBound)–\(range.upperBound))",
            preferredStyle: .alert)
        alert.addTextField { field in
            field.keyboardType = .numberPad
            field.placeholder = metric == .sets ? "Sets" : "Minutes"
            if current > 0 { field.text = "\(current)" }
        }
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        alert.addAction(UIAlertAction(title: "Save", style: .default) { [weak alert] _ in
            guard let typed = Int(alert?.textFields?.first?.text ?? "") else { return }
            onSave(min(max(typed, range.lowerBound), range.upperBound))
        })
        present(alert, animated: true)
    }
}
