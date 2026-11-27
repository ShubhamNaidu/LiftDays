//
//  MuscleTileCell.swift
//  LiftDays
//
//  Tile in the "What did you train?" grid.
//

import UIKit

final class MuscleTileCell: UICollectionViewCell {
    private let icon = UIImageView()
    private let nameLabel = UILabel()
    private let statusLabel = UILabel()

    override init(frame: CGRect) {
        super.init(frame: frame)
        contentView.backgroundColor = AppTheme.surface
        contentView.layer.cornerRadius = 14; contentView.layer.cornerCurve = .continuous
        icon.contentMode = .scaleAspectFit
        icon.preferredSymbolConfiguration = .init(pointSize: 22, weight: .semibold)
        nameLabel.font = .preferredFont(forTextStyle: .subheadline).bold
        nameLabel.adjustsFontSizeToFitWidth = true; nameLabel.minimumScaleFactor = 0.75; nameLabel.textAlignment = .center
        nameLabel.textColor = AppTheme.primaryText
        statusLabel.font = .preferredFont(forTextStyle: .caption2); statusLabel.textColor = AppTheme.secondaryText
        let tile = UIStackView(arrangedSubviews: [icon, nameLabel, statusLabel]); tile.axis = .vertical; tile.spacing = 6; tile.alignment = .center
        tile.setCustomSpacing(1, after: nameLabel)
        contentView.addSubview(tile); tile.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            icon.heightAnchor.constraint(equalToConstant: 30),
            tile.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
            tile.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 6), tile.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -6)
        ])
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override var isHighlighted: Bool { didSet { contentView.backgroundColor = isHighlighted ? AppTheme.surfaceSecondary : AppTheme.surface } }

    func configure(muscle: Muscle, isAdded: Bool) {
        icon.image = muscle.symbol
        icon.tintColor = muscle.color
        nameLabel.text = muscle.title
        statusLabel.text = isAdded ? "Added" : nil
        statusLabel.isHidden = !isAdded
        contentView.alpha = isAdded ? 0.45 : 1
        statusLabel.textAlignment = .center
        accessibilityLabel = muscle.title
        accessibilityTraits = isAdded ? [.button, .notEnabled] : .button
        isAccessibilityElement = true
    }
}
