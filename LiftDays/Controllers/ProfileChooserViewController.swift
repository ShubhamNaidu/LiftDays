//
//  ProfileChooserViewController.swift
//  LiftDays
//

import UIKit

final class ProfileChooserViewController: UIViewController, UITableViewDataSource, UITableViewDelegate {
    private var profiles: [UserProfile]
    private let repository: ProfileRepository
    private let didSelect: (UserProfile) -> Void
    private let tableView = UITableView(frame: .zero, style: .insetGrouped)

    init(profiles: [UserProfile], repository: ProfileRepository, didSelect: @escaping (UserProfile) -> Void) {
        self.profiles = profiles
        self.repository = repository
        self.didSelect = didSelect
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = AppTheme.background

        let mark = UIImageView(image: UIImage(systemName: "dumbbell.fill"))
        mark.tintColor = AppTheme.accent
        mark.preferredSymbolConfiguration = .init(pointSize: 48, weight: .bold)
        let title = UILabel()
        title.text = "LiftDays"
        title.font = .systemFont(ofSize: 30, weight: .bold)
        title.textColor = AppTheme.primaryText
        let subtitle = UILabel()
        subtitle.text = "Your training, day by day."
        subtitle.font = .preferredFont(forTextStyle: .body)
        subtitle.textColor = AppTheme.secondaryText
        let stack = UIStackView(arrangedSubviews: [mark, title, subtitle])
        stack.axis = .vertical; stack.alignment = .center; stack.spacing = 6; stack.setCustomSpacing(14, after: mark)

        tableView.dataSource = self; tableView.delegate = self
        tableView.backgroundColor = .clear; tableView.separatorColor = AppTheme.divider
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: "profile")

        let create = UIButton(configuration: AppTheme.primaryButtonConfiguration(title: "Create profile"))
        create.addTarget(self, action: #selector(createProfile), for: .touchUpInside)

        let note = UILabel()
        note.text = "Your workouts stay on this device."
        note.textColor = AppTheme.secondaryText; note.font = .preferredFont(forTextStyle: .footnote); note.textAlignment = .center

        [stack, tableView, create, note].forEach { view.addSubview($0); $0.translatesAutoresizingMaskIntoConstraints = false }
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 48), stack.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            tableView.topAnchor.constraint(equalTo: stack.bottomAnchor, constant: 28), tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 4), tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -4), tableView.bottomAnchor.constraint(equalTo: create.topAnchor, constant: -16),
            create.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24), create.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -24), create.bottomAnchor.constraint(equalTo: note.topAnchor, constant: -14), create.heightAnchor.constraint(equalToConstant: 54),
            note.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24), note.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -24), note.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -18)
        ])
    }

    @objc private func createProfile() {
        let setup = ProfileSetupViewController(mode: .create, repository: repository) { [weak self] profile in
            self?.didSelect(profile)
        }
        present(UINavigationController(rootViewController: setup), animated: true)
    }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { profiles.count }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "profile", for: indexPath)
        var config = cell.defaultContentConfiguration()
        config.image = UIImage(systemName: "person.crop.circle.fill")
        config.imageProperties.tintColor = AppTheme.accent
        config.text = profiles[indexPath.row].displayName ?? "Profile"
        config.textProperties.color = AppTheme.primaryText
        let profile = profiles[indexPath.row]
        config.secondaryText = profile.bmi.map { "BMI \($0.formatted) · \($0.category.title)" } ?? "Stored on this device"
        config.secondaryTextProperties.color = AppTheme.secondaryText
        cell.contentConfiguration = config
        cell.backgroundColor = AppTheme.surface
        cell.accessoryType = .disclosureIndicator
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        didSelect(profiles[indexPath.row])
    }
}
