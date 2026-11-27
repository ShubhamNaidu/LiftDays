//
//  ExercisePickerViewController.swift
//  LiftDays
//
//  Lists only the chosen muscle's exercises (built-in + previously logged custom ones),
//  with search, a custom-exercise option and a sets stepper.
//

import UIKit

final class ExercisePickerViewController: UIViewController, UITableViewDataSource, UITableViewDelegate, UISearchResultsUpdating {
    private enum Section { case custom, yours, catalog }

    private let muscle: Muscle
    private let customNames: [String]
    private let alreadyAdded: Set<String>
    private let onAdd: (ExerciseDraft) -> Void

    private var query = ""
    private var selectedName: String?
    private lazy var value = muscle.metric.defaultValue

    private let tableView = UITableView(frame: .zero, style: .insetGrouped)
    private let setsLabel = UILabel()
    private let stepper = UIStepper()
    private let addButton = UIButton(type: .system)

    init(muscle: Muscle, customNames: [String], alreadyAdded: Set<String>, onAdd: @escaping (ExerciseDraft) -> Void) {
        self.muscle = muscle; self.customNames = customNames; self.alreadyAdded = Set(alreadyAdded.map { $0.lowercased() }); self.onAdd = onAdd
        super.init(nibName: nil, bundle: nil)
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    // MARK: Data

    private func filtered(_ names: [String]) -> [String] {
        let trimmed = query.trimmingCharacters(in: .whitespaces)
        return trimmed.isEmpty ? names : names.filter { $0.localizedCaseInsensitiveContains(trimmed) }
    }
    private var yourExercises: [String] { filtered(customNames) }
    private var catalogExercises: [String] { filtered(muscle.exercises) }
    private var sections: [Section] {
        var result: [Section] = [.custom]
        if !yourExercises.isEmpty { result.append(.yours) }
        if !catalogExercises.isEmpty { result.append(.catalog) }
        return result
    }
    private func names(in section: Section) -> [String] {
        switch section {
        case .custom: return []
        case .yours: return yourExercises
        case .catalog: return catalogExercises
        }
    }

    // MARK: Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = AppTheme.background
        title = "\(muscle.title) Exercises"
        navigationItem.leftBarButtonItem = UIBarButtonItem(systemItem: .cancel, primaryAction: UIAction { [weak self] _ in self?.dismiss(animated: true) })

        let search = UISearchController(searchResultsController: nil)
        search.searchResultsUpdater = self
        search.obscuresBackgroundDuringPresentation = false
        search.searchBar.placeholder = "Search \(muscle.title.lowercased()) exercises"
        navigationItem.searchController = search
        navigationItem.hidesSearchBarWhenScrolling = false

        tableView.backgroundColor = .clear; tableView.separatorColor = AppTheme.divider
        tableView.dataSource = self; tableView.delegate = self
        tableView.keyboardDismissMode = .onDrag
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: "cell")

        let bar = buildBottomBar()
        [tableView, bar].forEach { view.addSubview($0); $0.translatesAutoresizingMaskIntoConstraints = false }
        NSLayoutConstraint.activate([
            tableView.topAnchor.constraint(equalTo: view.topAnchor), tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor), tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor), tableView.bottomAnchor.constraint(equalTo: bar.topAnchor),
            bar.leadingAnchor.constraint(equalTo: view.leadingAnchor), bar.trailingAnchor.constraint(equalTo: view.trailingAnchor), bar.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
        updateControls()
    }

    private func buildBottomBar() -> UIView {
        let bar = UIView()
        bar.backgroundColor = AppTheme.surface
        let divider = UIView(); divider.backgroundColor = AppTheme.divider

        let setsTitle = UILabel(); setsTitle.text = muscle.metric.title; setsTitle.font = .preferredFont(forTextStyle: .subheadline); setsTitle.textColor = AppTheme.secondaryText
        setsLabel.font = .monospacedDigitSystemFont(ofSize: 22, weight: .semibold); setsLabel.textColor = AppTheme.primaryText
        let setsStack = UIStackView(arrangedSubviews: [setsTitle, setsLabel]); setsStack.axis = .vertical; setsStack.spacing = 0

        let metric = muscle.metric
        stepper.minimumValue = Double(metric.range.lowerBound); stepper.maximumValue = Double(metric.range.upperBound)
        stepper.stepValue = Double(metric.step)
        stepper.value = Double(value)
        stepper.addAction(UIAction { [weak self] _ in guard let self else { return }; self.value = Int(self.stepper.value); self.updateControls() }, for: .valueChanged)
        // Tap the number to type an exact value (handy for durations like 12 min).
        setsStack.isUserInteractionEnabled = true
        setsStack.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(typeValue)))
        setsStack.accessibilityHint = "Double-tap to type a value"

        addButton.configuration = AppTheme.primaryButtonConfiguration(title: "Add")
        addButton.configurationUpdateHandler = { button in
            button.configuration?.baseBackgroundColor = button.isEnabled ? AppTheme.accentFill : AppTheme.surfaceSecondary
            button.configuration?.baseForegroundColor = button.isEnabled ? AppTheme.onAccent : AppTheme.secondaryText
        }
        addButton.addAction(UIAction { [weak self] _ in self?.addSelected() }, for: .touchUpInside)

        let row = UIStackView(arrangedSubviews: [setsStack, stepper, addButton]); row.spacing = 16; row.alignment = .center
        setsStack.setContentHuggingPriority(.defaultLow, for: .horizontal)
        [divider, row].forEach { bar.addSubview($0); $0.translatesAutoresizingMaskIntoConstraints = false }
        NSLayoutConstraint.activate([
            divider.topAnchor.constraint(equalTo: bar.topAnchor), divider.leadingAnchor.constraint(equalTo: bar.leadingAnchor), divider.trailingAnchor.constraint(equalTo: bar.trailingAnchor), divider.heightAnchor.constraint(equalToConstant: 1 / max(traitCollection.displayScale, 1)),
            row.topAnchor.constraint(equalTo: bar.topAnchor, constant: 12), row.leadingAnchor.constraint(equalTo: bar.leadingAnchor, constant: 20), row.trailingAnchor.constraint(equalTo: bar.trailingAnchor, constant: -20),
            row.bottomAnchor.constraint(equalTo: bar.safeAreaLayoutGuide.bottomAnchor, constant: -12),
            addButton.widthAnchor.constraint(greaterThanOrEqualToConstant: 96), addButton.heightAnchor.constraint(equalToConstant: 48)
        ])
        return bar
    }

    private func updateControls() {
        setsLabel.text = muscle.metric == .sets ? "\(value)" : muscle.metric.format(value)
        addButton.isEnabled = selectedName != nil
    }

    private func addSelected() {
        guard let selectedName else { return }
        onAdd(ExerciseDraft(name: selectedName, metric: muscle.metric, value: value))
        dismiss(animated: true)
    }

    @objc private func typeValue() {
        let metric = muscle.metric
        presentValueEntry(metric: metric, current: value) { [weak self] newValue in
            guard let self else { return }
            self.value = newValue
            self.stepper.value = Double(newValue)
            self.updateControls()
        }
    }

    private func promptForCustomName() {
        let alert = UIAlertController(title: "Custom \(muscle.title) Exercise", message: nil, preferredStyle: .alert)
        alert.addTextField { [query] field in
            field.placeholder = "Exercise name"; field.autocapitalizationType = .words
            field.text = query.trimmingCharacters(in: .whitespaces)
        }
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        alert.addAction(UIAlertAction(title: "Use", style: .default) { [weak self, weak alert] _ in
            guard let self, let name = alert?.textFields?.first?.text?.trimmingCharacters(in: .whitespacesAndNewlines), !name.isEmpty else { return }
            self.selectedName = name
            self.tableView.reloadData()
            self.updateControls()
        })
        presentedViewController?.dismiss(animated: false)
        present(alert, animated: true)
    }

    // MARK: Search

    func updateSearchResults(for searchController: UISearchController) {
        query = searchController.searchBar.text ?? ""
        tableView.reloadData()
    }

    // MARK: Table

    func numberOfSections(in tableView: UITableView) -> Int { sections.count }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        sections[section] == .custom ? 1 : names(in: sections[section]).count
    }

    func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        switch sections[section] {
        case .custom: return nil
        case .yours: return "Your exercises"
        case .catalog: return "\(muscle.title) exercises"
        }
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "cell", for: indexPath)
        cell.backgroundColor = AppTheme.surface
        var config = cell.defaultContentConfiguration()
        let section = sections[indexPath.section]
        if section == .custom {
            let trimmed = query.trimmingCharacters(in: .whitespaces)
            let isCustomSelected = selectedName.map { name in !customNames.contains(name) && !muscle.exercises.contains(name) } ?? false
            config.text = isCustomSelected ? selectedName : (trimmed.isEmpty ? "Add custom exercise" : "Add “\(trimmed)”")
            config.secondaryText = isCustomSelected ? "Custom exercise" : nil
            config.image = UIImage(systemName: isCustomSelected ? "pencil.circle.fill" : "plus.circle.fill")
            config.imageProperties.tintColor = AppTheme.accent
            config.textProperties.color = isCustomSelected ? AppTheme.primaryText : AppTheme.accent
            cell.accessoryType = isCustomSelected ? .checkmark : .none
        } else {
            let name = names(in: section)[indexPath.row]
            config.text = name
            config.textProperties.color = AppTheme.primaryText
            if alreadyAdded.contains(name.lowercased()) { config.secondaryText = "Already added today" }
            cell.accessoryType = name == selectedName ? .checkmark : .none
        }
        config.secondaryTextProperties.color = AppTheme.secondaryText
        cell.contentConfiguration = config
        cell.tintColor = AppTheme.accent
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        let section = sections[indexPath.section]
        if section == .custom { return promptForCustomName() }
        selectedName = names(in: section)[indexPath.row]
        UISelectionFeedbackGenerator().selectionChanged()
        tableView.reloadData()
        updateControls()
    }
}
