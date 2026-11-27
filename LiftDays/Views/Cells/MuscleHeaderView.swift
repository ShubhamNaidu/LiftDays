//
//  MuscleHeaderView.swift
//  LiftDays
//
//  Section header on the workout day screen: icon, muscle, totals, ⋯ menu.
//

import UIKit

final class MuscleHeaderView: UITableViewHeaderFooterView {
    private let icon = UIImageView()
    private let titleLabel = UILabel()
    private let summaryLabel = UILabel()
    private let menuButton = UIButton(type: .system)

    /// Muscle-coloured bar so each muscle section reads as its own block.
    private let accentBar = UIView()

    override init(reuseIdentifier: String?) {
        super.init(reuseIdentifier: reuseIdentifier)
        accentBar.layer.cornerRadius = 2
        contentView.addSubview(accentBar)
        accentBar.translatesAutoresizingMaskIntoConstraints = false
        icon.preferredSymbolConfiguration = .init(pointSize: 17, weight: .semibold); icon.contentMode = .scaleAspectFit
        titleLabel.font = .preferredFont(forTextStyle: .title3).withWeight(.bold); titleLabel.textColor = AppTheme.primaryText
        summaryLabel.font = .preferredFont(forTextStyle: .caption1); summaryLabel.textColor = AppTheme.secondaryText
        menuButton.setImage(UIImage(systemName: "ellipsis.circle"), for: .normal)
        menuButton.tintColor = AppTheme.secondaryText
        menuButton.showsMenuAsPrimaryAction = true
        let text = UIStackView(arrangedSubviews: [titleLabel, summaryLabel]); text.axis = .vertical
        let row = UIStackView(arrangedSubviews: [icon, text, menuButton]); row.spacing = 10; row.alignment = .center
        text.setContentHuggingPriority(.defaultLow, for: .horizontal)
        contentView.addSubview(row); row.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            icon.widthAnchor.constraint(equalToConstant: 26), menuButton.widthAnchor.constraint(equalToConstant: 44), menuButton.heightAnchor.constraint(equalToConstant: 44),
            row.leadingAnchor.constraint(equalTo: contentView.layoutMarginsGuide.leadingAnchor), row.trailingAnchor.constraint(equalTo: contentView.layoutMarginsGuide.trailingAnchor, constant: 10),
            row.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 8), row.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -4),
            accentBar.widthAnchor.constraint(equalToConstant: 4),
            accentBar.trailingAnchor.constraint(equalTo: row.leadingAnchor, constant: -8),
            accentBar.topAnchor.constraint(equalTo: row.topAnchor, constant: 8), accentBar.bottomAnchor.constraint(equalTo: row.bottomAnchor, constant: -6)
        ])
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func configure(muscle: Muscle, summary: String?, onRemove: @escaping () -> Void) {
        icon.image = muscle.symbol; icon.tintColor = muscle.color
        accentBar.backgroundColor = muscle.color
        titleLabel.text = muscle.title
        summaryLabel.text = summary; summaryLabel.isHidden = summary == nil
        menuButton.menu = UIMenu(children: [UIAction(title: "Remove \(muscle.title)", image: UIImage(systemName: "trash"), attributes: .destructive) { _ in onRemove() }])
        menuButton.accessibilityLabel = "\(muscle.title) options"
    }
}
