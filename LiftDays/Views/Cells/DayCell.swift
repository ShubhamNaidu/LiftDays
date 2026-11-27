//
//  DayCell.swift
//  LiftDays
//
//  Calendar day: date number + colored muscle tags (max 3, else 2 + "+N").
//

import UIKit

final class DayCell: UICollectionViewCell {
    private static let maxTags = 3
    private let dayLabel = UILabel()
    private let tagStack = UIStackView()
    private var isToday = false

    override init(frame: CGRect) {
        super.init(frame: frame)
        contentView.layer.cornerRadius = 12
        contentView.layer.cornerCurve = .continuous
        dayLabel.font = .preferredFont(forTextStyle: .caption1)
        tagStack.axis = .vertical; tagStack.spacing = 3; tagStack.alignment = .fill
        [dayLabel, tagStack].forEach { contentView.addSubview($0); $0.translatesAutoresizingMaskIntoConstraints = false }
        NSLayoutConstraint.activate([
            dayLabel.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 6), dayLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 7),
            tagStack.topAnchor.constraint(equalTo: dayLabel.bottomAnchor, constant: 5), tagStack.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 4), tagStack.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -4),
            tagStack.bottomAnchor.constraint(lessThanOrEqualTo: contentView.bottomAnchor, constant: -4)
        ])
        // CGColor borders don't adapt automatically; refresh on Light/Dark switch.
        registerForTraitChanges([UITraitUserInterfaceStyle.self]) { (cell: DayCell, _) in cell.updateBorder() }
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func prepareForReuse() {
        super.prepareForReuse()
        tagStack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        contentView.alpha = 1; isToday = false; updateBorder()
    }

    func configureEmpty() {
        contentView.backgroundColor = .clear; dayLabel.text = nil; isAccessibilityElement = false
        contentView.layer.borderWidth = 0
    }

    func configure(date: Date, muscles: [Muscle], isFuture: Bool) {
        contentView.backgroundColor = AppTheme.surface
        dayLabel.text = "\(Calendar.current.component(.day, from: date))"
        dayLabel.textColor = AppTheme.primaryText
        contentView.alpha = isFuture ? 0.45 : 1
        isToday = Calendar.current.isDateInToday(date)
        updateBorder()

        let visible = muscles.count > Self.maxTags ? Array(muscles.prefix(Self.maxTags - 1)) : muscles
        visible.forEach { tagStack.addArrangedSubview(makeTag(text: $0.shortTitle, color: $0.color)) }
        if visible.count < muscles.count { tagStack.addArrangedSubview(makeTag(text: "+\(muscles.count - visible.count)", color: AppTheme.secondaryText)) }

        isAccessibilityElement = true
        accessibilityLabel = DateFormatter.localizedString(from: date, dateStyle: .long, timeStyle: .none)
        accessibilityValue = muscles.isEmpty ? "No workout" : muscles.map(\.title).joined(separator: ", ")
        accessibilityTraits = .button
    }

    private func updateBorder() {
        // Every day gets a subtle outline; today is highlighted in lime.
        contentView.layer.borderWidth = isToday ? 1.5 : 1
        contentView.layer.borderColor = (isToday ? AppTheme.accent : AppTheme.border).cgColor
    }

    private func makeTag(text: String, color: UIColor) -> UILabel {
        let tag = PaddedLabel()
        tag.text = text
        tag.font = .systemFont(ofSize: 9, weight: .bold)
        tag.textColor = color
        tag.backgroundColor = color.withAlphaComponent(0.16)
        tag.textAlignment = .center
        tag.adjustsFontSizeToFitWidth = true; tag.minimumScaleFactor = 0.7
        tag.layer.cornerRadius = 5; tag.clipsToBounds = true
        tag.heightAnchor.constraint(equalToConstant: 15).isActive = true
        return tag
    }
}
