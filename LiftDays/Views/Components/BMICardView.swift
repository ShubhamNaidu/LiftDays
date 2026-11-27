//
//  BMICardView.swift
//  LiftDays
//
//  BMI value + category chip + 4-segment scale with a marker, healthy range and disclaimer.
//  Used on the profile screen and as the live preview in the profile form.
//

import UIKit

final class BMICardView: UIView {
    /// Scale shown on the bar (BMI values outside are clamped to the ends).
    private static let scaleRange: ClosedRange<Double> = 15...40
    private static let segments: [(BMICategory, ClosedRange<Double>)] = [
        (.underweight, 15...18.5), (.normal, 18.5...25), (.overweight, 25...30), (.obese, 30...40)
    ]

    private let titleLabel = UILabel()
    private let valueLabel = UILabel()
    private let chip = PaddedLabel()
    private let noteLabel = UILabel()
    private let bar = UIView()
    private var segmentViews: [UIView] = []
    private let marker = UIView()
    private let tickLabels = UIView()
    private let rangeLabel = UILabel()
    private let disclaimer = UILabel()
    private let emptyLabel = UILabel()
    private let content = UIStackView()
    private var markerValue: Double?

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = AppTheme.surface
        layer.cornerRadius = 18
        layer.cornerCurve = .continuous

        titleLabel.text = "BMI"
        titleLabel.font = .preferredFont(forTextStyle: .subheadline).bold
        titleLabel.textColor = AppTheme.secondaryText

        let rounded = UIFont.systemFont(ofSize: 44, weight: .heavy)
        valueLabel.font = rounded.fontDescriptor.withDesign(.rounded).map { UIFont(descriptor: $0, size: 44) } ?? rounded
        valueLabel.textColor = AppTheme.primaryText

        chip.font = .systemFont(ofSize: 14, weight: .bold)
        chip.horizontalPadding = 10
        chip.setContentCompressionResistancePriority(.required, for: .horizontal)
        chip.textAlignment = .center
        chip.layer.cornerRadius = 8
        chip.clipsToBounds = true
        chip.setContentHuggingPriority(.required, for: .horizontal)

        noteLabel.font = .preferredFont(forTextStyle: .subheadline)
        noteLabel.textColor = AppTheme.primaryText
        noteLabel.numberOfLines = 0

        bar.layer.cornerRadius = 4
        bar.clipsToBounds = true
        let segmentStack = UIStackView()
        segmentStack.axis = .horizontal
        segmentStack.spacing = 2
        let total = Self.scaleRange.upperBound - Self.scaleRange.lowerBound
        for (category, range) in Self.segments {
            let segment = UIView()
            segment.backgroundColor = category.color
            segmentStack.addArrangedSubview(segment)
            segmentViews.append(segment)
            segment.widthAnchor.constraint(equalTo: segmentStack.widthAnchor, multiplier: (range.upperBound - range.lowerBound) / total, constant: -2).isActive = true
        }
        bar.addSubview(segmentStack)
        segmentStack.translatesAutoresizingMaskIntoConstraints = false

        marker.backgroundColor = AppTheme.primaryText
        marker.layer.cornerRadius = 7
        marker.layer.borderWidth = 3
        marker.isHidden = true
        let barContainer = UIView()
        barContainer.addSubview(bar)
        barContainer.addSubview(marker)
        bar.translatesAutoresizingMaskIntoConstraints = false
        marker.translatesAutoresizingMaskIntoConstraints = false

        // Ticks sit exactly under the category boundaries (proportional to the scale).
        let scaleSpan = Self.scaleRange.upperBound - Self.scaleRange.lowerBound
        for boundary in [BMICategory.normalLowerBound, BMICategory.overweightLowerBound, BMICategory.obeseLowerBound] {
            let tick = UILabel()
            tick.text = boundary.formatted(.number.precision(.fractionLength(0...1)))
            tick.font = .monospacedDigitSystemFont(ofSize: 10, weight: .medium); tick.textColor = AppTheme.secondaryText
            tickLabels.addSubview(tick)
            tick.translatesAutoresizingMaskIntoConstraints = false
            let fraction = (boundary - Self.scaleRange.lowerBound) / scaleSpan
            NSLayoutConstraint.activate([
                tick.topAnchor.constraint(equalTo: tickLabels.topAnchor), tick.bottomAnchor.constraint(equalTo: tickLabels.bottomAnchor),
                NSLayoutConstraint(item: tick, attribute: .centerX, relatedBy: .equal, toItem: tickLabels, attribute: .trailing, multiplier: fraction, constant: 0)
            ])
        }

        rangeLabel.font = .preferredFont(forTextStyle: .footnote)
        rangeLabel.textColor = AppTheme.secondaryText
        rangeLabel.numberOfLines = 0
        disclaimer.text = "BMI is a general guide and doesn't account for muscle mass."
        disclaimer.font = .preferredFont(forTextStyle: .caption2)
        disclaimer.textColor = AppTheme.secondaryText
        disclaimer.numberOfLines = 0

        emptyLabel.text = "Add your height and weight to see your BMI."
        emptyLabel.font = .preferredFont(forTextStyle: .subheadline)
        emptyLabel.textColor = AppTheme.secondaryText
        emptyLabel.numberOfLines = 0

        let valueRow = UIStackView(arrangedSubviews: [valueLabel, chip, UIView()])
        valueRow.alignment = .center
        valueRow.spacing = 12

        [titleLabel, valueRow, noteLabel, barContainer, tickLabels, rangeLabel, disclaimer, emptyLabel].forEach(content.addArrangedSubview)
        content.axis = .vertical
        content.spacing = 6
        content.setCustomSpacing(0, after: titleLabel)
        content.setCustomSpacing(14, after: noteLabel)
        content.setCustomSpacing(4, after: barContainer)
        content.setCustomSpacing(12, after: tickLabels)
        addSubview(content)
        content.translatesAutoresizingMaskIntoConstraints = false

        NSLayoutConstraint.activate([
            content.topAnchor.constraint(equalTo: topAnchor, constant: 16), content.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -16),
            content.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 18), content.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -18),
            chip.heightAnchor.constraint(equalToConstant: 28),
            barContainer.heightAnchor.constraint(equalToConstant: 16),
            bar.leadingAnchor.constraint(equalTo: barContainer.leadingAnchor), bar.trailingAnchor.constraint(equalTo: barContainer.trailingAnchor),
            bar.centerYAnchor.constraint(equalTo: barContainer.centerYAnchor), bar.heightAnchor.constraint(equalToConstant: 8),
            segmentStack.topAnchor.constraint(equalTo: bar.topAnchor), segmentStack.bottomAnchor.constraint(equalTo: bar.bottomAnchor),
            segmentStack.leadingAnchor.constraint(equalTo: bar.leadingAnchor), segmentStack.trailingAnchor.constraint(equalTo: bar.trailingAnchor, constant: 2),
            marker.widthAnchor.constraint(equalToConstant: 14), marker.heightAnchor.constraint(equalToConstant: 14),
            marker.centerYAnchor.constraint(equalTo: barContainer.centerYAnchor)
        ])
        registerForTraitChanges([UITraitUserInterfaceStyle.self]) { (view: BMICardView, _) in view.updateMarkerColors() }
        configure(bmi: nil, heightCm: nil, unitSystem: .metric)
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func configure(bmi: BMI?, heightCm: Double?, unitSystem: UnitSystem) {
        let hasValue = bmi != nil
        [valueLabel.superview, noteLabel, rangeLabel, disclaimer].forEach { $0?.isHidden = !hasValue }
        emptyLabel.isHidden = hasValue
        markerValue = bmi?.value
        marker.isHidden = !hasValue
        segmentViews.forEach { $0.alpha = hasValue ? 1 : 0.35 }

        if let bmi {
            let category = bmi.category
            valueLabel.text = bmi.formatted
            chip.text = category.title
            chip.textColor = category.color
            chip.backgroundColor = category.color.withAlphaComponent(0.16)
            noteLabel.text = category.note
        }
        if let heightCm, let range = BMI.healthyWeightRange(heightCm: heightCm) {
            let low = Int(unitSystem.displayWeight(fromKg: range.lowerBound).rounded())
            let high = Int(unitSystem.displayWeight(fromKg: range.upperBound).rounded())
            rangeLabel.text = "Healthy range for \(unitSystem.formatHeight(cm: heightCm)): \(low)–\(high) \(unitSystem.weightUnit)"
        }
        updateMarkerColors()
        setNeedsLayout()

        isAccessibilityElement = true
        accessibilityLabel = bmi.map { "BMI \($0.formatted), \($0.category.title). \($0.category.note)" } ?? emptyLabel.text
    }

    private func updateMarkerColors() {
        marker.layer.borderColor = AppTheme.surface.resolvedColor(with: traitCollection).cgColor
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        guard let value = markerValue, bar.bounds.width > 0 else { return }
        let range = Self.scaleRange
        let fraction = (min(max(value, range.lowerBound), range.upperBound) - range.lowerBound) / (range.upperBound - range.lowerBound)
        let barFrame = bar.convert(bar.bounds, to: marker.superview)
        marker.center.x = barFrame.minX + barFrame.width * fraction
    }
}
