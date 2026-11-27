//
//  ExerciseCell.swift
//  LiftDays
//
//  Exercise row with an inline stepper for sets or minutes.
//

import UIKit

final class ExerciseCell: UITableViewCell {
    private let stepper = UIStepper()
    private var onValueChange: ((Int) -> Void)?
    private var exerciseName = ""
    private var metric: ExerciseMetric = .sets

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        backgroundColor = AppTheme.surface
        stepper.addAction(UIAction { [weak self] _ in
            guard let self else { return }
            let value = Int(self.stepper.value)
            self.updateText(value: value)
            self.onValueChange?(value)
        }, for: .valueChanged)
        accessoryView = stepper
        editingAccessoryView = nil
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func configure(exercise: ExerciseDraft, metric: ExerciseMetric, onValueChange: @escaping (Int) -> Void) {
        exerciseName = exercise.name
        self.metric = metric
        stepper.minimumValue = Double(metric.range.lowerBound)
        stepper.maximumValue = Double(metric.range.upperBound)
        stepper.stepValue = Double(metric.step)
        stepper.value = Double(exercise[metric])
        self.onValueChange = onValueChange
        updateText(value: exercise[metric])
    }

    private func updateText(value: Int) {
        var config = defaultContentConfiguration()
        config.text = exerciseName; config.textProperties.color = AppTheme.primaryText
        config.secondaryText = metric.format(value)
        config.secondaryTextProperties.color = AppTheme.secondaryText
        config.secondaryTextProperties.font = .monospacedDigitSystemFont(ofSize: UIFont.preferredFont(forTextStyle: .subheadline).pointSize, weight: .regular)
        contentConfiguration = config
        accessibilityValue = config.secondaryText
    }
}
