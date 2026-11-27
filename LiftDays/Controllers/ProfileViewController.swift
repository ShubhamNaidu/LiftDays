//
//  ProfileViewController.swift
//  LiftDays
//
//  BMI card, weight-progress chart (Swift Charts via UIHostingConfiguration) with target line,
//  weigh-in history, and profile settings.
//

import UIKit
import SwiftUI

final class ProfileViewController: UIViewController, UITableViewDataSource, UITableViewDelegate {
    private enum Section: Int, CaseIterable { case bmi, progress, history, settings }
    private enum ProgressRow: Int, CaseIterable { case range, chart, stats }
    private enum SettingsRow { case edit, target, workoutReminder, workoutTime, reminder, switchProfile }

    /// The time row only appears while the daily reminder is on.
    private var settingsRows: [SettingsRow] {
        [.edit, .target, .workoutReminder] + (profile.workoutReminderEnabled ? [.workoutTime] : []) + [.reminder, .switchProfile]
    }

    private enum ChartRange: Int, CaseIterable {
        case month, quarter, half, year, all
        var title: String { ["1M", "3M", "6M", "1Y", "All"][rawValue] }
        var months: Int? { [1, 3, 6, 12, nil][rawValue] }
    }

    private let profile: UserProfile
    private let repository: ProfileRepository
    private let didSwitchProfile: () -> Void
    private var weights: [WeightEntry] = []          // oldest first
    private var chartRange: ChartRange = .quarter
    private let tableView = UITableView(frame: .zero, style: .insetGrouped)
    private var units: UnitSystem { profile.unitSystem }

    init(profile: UserProfile, repository: ProfileRepository, didSwitchProfile: @escaping () -> Void) {
        self.profile = profile; self.repository = repository; self.didSwitchProfile = didSwitchProfile
        super.init(nibName: nil, bundle: nil)
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    // MARK: Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = AppTheme.background
        navigationItem.largeTitleDisplayMode = .always
        tableView.backgroundColor = .clear; tableView.separatorColor = AppTheme.divider
        tableView.dataSource = self
        tableView.delegate = self
        // Separate reuse IDs: rows with embedded views must never be reused for plain rows.
        ["bmi", "range", "chart", "stats", "row"].forEach { tableView.register(UITableViewCell.self, forCellReuseIdentifier: $0) }
        view.addSubview(tableView)
        tableView.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            tableView.topAnchor.constraint(equalTo: view.topAnchor), tableView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor), tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor)
        ])
        reload()
    }

    private func reload() {
        title = profile.displayName ?? "Profile"
        weights = (try? repository.weights(for: profile)) ?? []
        tableView.reloadData()
    }

    // MARK: Derived values

    private var latest: WeightEntry? { weights.last }
    private var newestFirst: [WeightEntry] { weights.reversed() }

    private var chartPoints: [WeightPoint] {
        let cutoff = chartRange.months.flatMap { Calendar.current.date(byAdding: .month, value: -$0, to: Date()) }
        return weights.compactMap { entry in
            guard let date = entry.date, cutoff.map({ date >= $0 }) ?? true else { return nil }
            return WeightPoint(date: date, value: units.displayWeight(fromKg: entry.weightKg))
        }
    }

    // MARK: Actions

    private func logWeight() {
        let sheet = WeighInViewController(mode: .manual, profile: profile, repository: repository) { [weak self] saved in
            if saved { self?.reload() }
        }
        present(sheet.embeddedInSheet(), animated: true)
    }

    private func editProfile() {
        let setup = ProfileSetupViewController(mode: .edit(profile), repository: repository) { [weak self] _ in self?.reload() }
        present(UINavigationController(rootViewController: setup), animated: true)
    }

    private func editTarget() {
        let alert = UIAlertController(title: "Target Weight", message: "Shown as a dashed line on your chart.", preferredStyle: .alert)
        alert.addTextField { [profile, units] field in
            field.keyboardType = .decimalPad
            field.placeholder = "Target (\(units.weightUnit))"
            field.text = profile.targetWeight.map { units.displayWeight(fromKg: $0).formatted(.number.precision(.fractionLength(0...1)).grouping(.never)) }
        }
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        if profile.targetWeight != nil {
            alert.addAction(UIAlertAction(title: "Remove Target", style: .destructive) { [weak self] _ in self?.saveTarget(nil) })
        }
        alert.addAction(UIAlertAction(title: "Save", style: .default) { [weak self, weak alert] _ in
            guard let self, let value = parseDecimal(alert?.textFields?.first?.text) else { return }
            let kg = self.units.kilograms(fromDisplay: value)
            guard ProfileDraft.weightRangeKg.contains(kg) else {
                return self.present(UIAlertController.error(NSError(domain: "LiftDays", code: 1, userInfo: [NSLocalizedDescriptionKey: "Enter a realistic target weight."])), animated: true)
            }
            self.saveTarget(kg)
        })
        present(alert, animated: true)
    }

    private func saveTarget(_ kg: Double?) {
        do { try repository.setTargetWeight(kg, for: profile); reload() } catch { present(UIAlertController.error(error), animated: true) }
    }

    private func setWorkoutReminder(enabled: Bool, time: ReminderTime) {
        let wasEnabled = profile.workoutReminderEnabled
        let apply = { [weak self] in
            guard let self else { return }
            do { try self.repository.setWorkoutReminder(enabled: enabled, time: time, for: self.profile) } catch { self.present(UIAlertController.error(error), animated: true) }
            ReminderScheduler.shared.refresh(using: self.repository)
            // Show/hide the time row when the switch changes.
            if wasEnabled != enabled { self.tableView.reloadSections([Section.settings.rawValue], with: .automatic) }
        }
        guard enabled else { return apply() }
        ReminderScheduler.shared.requestAuthorizationIfNeeded { [weak self] granted in
            apply()
            if !granted { self?.showNotificationsOffAlert() }
        }
    }

    private func showNotificationsOffAlert() {
        let alert = UIAlertController(title: "Notifications are off",
                                      message: "Allow notifications for LiftDays in Settings to get reminders.",
                                      preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "Not Now", style: .cancel))
        alert.addAction(UIAlertAction(title: "Open Settings", style: .default) { _ in
            if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
        })
        present(alert, animated: true)
    }

    private func setReminder(_ enabled: Bool, toggle: UISwitch) {
        let apply = { [weak self] in
            guard let self else { return }
            do { try self.repository.setReminderEnabled(enabled, for: self.profile) } catch { self.present(UIAlertController.error(error), animated: true) }
            ReminderScheduler.shared.refresh(using: self.repository)
        }
        guard enabled else { return apply() }
        ReminderScheduler.shared.requestAuthorizationIfNeeded { [weak self] granted in
            apply()
            if !granted { self?.showNotificationsOffAlert() }
        }
    }

    // MARK: Table

    func numberOfSections(in tableView: UITableView) -> Int { Section.allCases.count }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        switch Section(rawValue: section)! {
        case .bmi: return 1
        case .progress: return ProgressRow.allCases.count
        case .history: return 1 + weights.count
        case .settings: return settingsRows.count
        }
    }

    func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        switch Section(rawValue: section)! {
        case .bmi: return nil
        case .progress: return "Weight Progress"
        case .history: return "Weigh-ins"
        case .settings: return "Profile"
        }
    }

    func tableView(_ tableView: UITableView, titleForFooterInSection section: Int) -> String? {
        Section(rawValue: section) == .settings
            ? "Daily: reminds you to log your workout (skipped once today's is logged). Weekly: every Monday at 5 PM for your weight."
            : nil
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: reuseIdentifier(for: indexPath), for: indexPath)
        cell.backgroundColor = AppTheme.surface
        cell.accessoryType = .none
        cell.accessoryView = nil
        cell.selectionStyle = .default
        switch Section(rawValue: indexPath.section)! {
        case .bmi: configureBMI(cell)
        case .progress: configureProgress(cell, row: ProgressRow(rawValue: indexPath.row)!)
        case .history: configureHistory(cell, row: indexPath.row)
        case .settings: configureSettings(cell, row: settingsRows[indexPath.row])
        }
        return cell
    }

    private func reuseIdentifier(for indexPath: IndexPath) -> String {
        switch Section(rawValue: indexPath.section)! {
        case .bmi: return "bmi"
        case .progress: return ["range", "chart", "stats"][indexPath.row]
        case .history, .settings: return "row"
        }
    }

    private func configureBMI(_ cell: UITableViewCell) {
        cell.selectionStyle = .none
        cell.backgroundColor = .clear
        let card = BMICardView()
        card.configure(bmi: profile.bmi, heightCm: profile.hasBodyMetrics ? profile.heightCm : nil, unitSystem: units)
        cell.contentView.subviews.forEach { $0.removeFromSuperview() }
        cell.contentView.addSubview(card)
        card.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            card.topAnchor.constraint(equalTo: cell.contentView.topAnchor), card.bottomAnchor.constraint(equalTo: cell.contentView.bottomAnchor),
            card.leadingAnchor.constraint(equalTo: cell.contentView.leadingAnchor), card.trailingAnchor.constraint(equalTo: cell.contentView.trailingAnchor)
        ])
    }

    private func configureProgress(_ cell: UITableViewCell, row: ProgressRow) {
        cell.selectionStyle = .none
        if row != .chart { cell.contentView.subviews.forEach { $0.removeFromSuperview() } }
        switch row {
        case .range:
            let control = UISegmentedControl(items: ChartRange.allCases.map(\.title))
            control.selectedSegmentIndex = chartRange.rawValue
            control.selectedSegmentTintColor = AppTheme.accentFill
            control.setTitleTextAttributes([.foregroundColor: AppTheme.onAccent], for: .selected)
            control.addAction(UIAction { [weak self, weak control] _ in
                guard let self, let control, let range = ChartRange(rawValue: control.selectedSegmentIndex) else { return }
                self.chartRange = range
                self.tableView.reloadRows(at: [IndexPath(row: ProgressRow.chart.rawValue, section: Section.progress.rawValue)], with: .none)
            }, for: .valueChanged)
            embed(control, in: cell, insets: UIEdgeInsets(top: 10, left: 16, bottom: 10, right: 16))
        case .chart:
            cell.contentConfiguration = UIHostingConfiguration {
                WeightChartView(points: chartPoints,
                                target: profile.targetWeight.map(units.displayWeight(fromKg:)),
                                unit: units.weightUnit,
                                accent: Color(uiColor: AppTheme.accent),
                                targetColor: Color(uiColor: AppTheme.accentSecondary),
                                secondaryText: Color(uiColor: AppTheme.secondaryText))
            }
            .margins(.all, 14)
        case .stats:
            embed(statsView(), in: cell, insets: UIEdgeInsets(top: 12, left: 12, bottom: 12, right: 12))
        }
    }

    private func statsView() -> UIView {
        func stat(_ title: String, _ value: String, color: UIColor = AppTheme.accentSecondary) -> UIView {
            let valueLabel = UILabel(); valueLabel.text = value
            valueLabel.font = .preferredFont(forTextStyle: .headline); valueLabel.textColor = color
            valueLabel.adjustsFontSizeToFitWidth = true; valueLabel.minimumScaleFactor = 0.7; valueLabel.textAlignment = .center
            let titleLabel = UILabel(); titleLabel.text = title
            titleLabel.font = .preferredFont(forTextStyle: .caption1); titleLabel.textColor = AppTheme.secondaryText; titleLabel.textAlignment = .center
            let stack = UIStackView(arrangedSubviews: [valueLabel, titleLabel]); stack.axis = .vertical; stack.spacing = 2
            stack.isAccessibilityElement = true; stack.accessibilityLabel = "\(title): \(value)"
            return stack
        }
        let current = latest.map { units.formatWeight(kg: $0.weightKg) } ?? "—"
        var change = "—"
        if let first = weights.first, let latest, weights.count > 1 { change = units.formatWeightChange(kg: latest.weightKg - first.weightKg) }
        var toTarget = "No target", targetColor = AppTheme.secondaryText
        if let target = profile.targetWeight, let latest {
            let remaining = latest.weightKg - target
            if abs(remaining) < 0.25 { toTarget = "Reached 🎉"; targetColor = AppTheme.accent }
            else { toTarget = units.formatWeight(kg: abs(remaining)) + (remaining > 0 ? " ↓" : " ↑"); targetColor = AppTheme.accentSecondary }
        }
        let row = UIStackView(arrangedSubviews: [stat("Current", current), stat("Change", change), stat("To target", toTarget, color: targetColor)])
        row.distribution = .fillEqually
        return row
    }

    private func configureHistory(_ cell: UITableViewCell, row: Int) {
        var config = UIListContentConfiguration.valueCell()
        if row == 0 {
            config = cell.defaultContentConfiguration()
            config.text = "Log Weight"
            config.image = UIImage(systemName: "plus.circle.fill")
            config.imageProperties.tintColor = AppTheme.accent
            config.textProperties.color = AppTheme.accent
            config.textProperties.font = UIFont.preferredFont(forTextStyle: .body).withWeight(.semibold)
        } else {
            let entries = newestFirst
            let entry = entries[row - 1]
            config.text = entry.date?.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated).year()) ?? "—"
            config.textProperties.color = AppTheme.primaryText
            var value = units.formatWeight(kg: entry.weightKg)
            if row < entries.count { value = "\(units.formatWeightChange(kg: entry.weightKg - entries[row].weightKg))   \(value)" }
            config.secondaryText = value
            config.secondaryTextProperties.color = AppTheme.secondaryText
            config.secondaryTextProperties.font = .monospacedDigitSystemFont(ofSize: UIFont.preferredFont(forTextStyle: .body).pointSize, weight: .regular)
            cell.selectionStyle = .none
        }
        cell.contentConfiguration = config
    }

    private func configureSettings(_ cell: UITableViewCell, row: SettingsRow) {
        var config = UIListContentConfiguration.valueCell()
        config.textProperties.color = AppTheme.primaryText
        config.secondaryTextProperties.color = AppTheme.secondaryText
        config.imageProperties.tintColor = AppTheme.accent
        switch row {
        case .edit:
            config.text = "Edit Profile"
            config.image = UIImage(systemName: "person.text.rectangle")
            config.secondaryText = profile.hasBodyMetrics ? units.formatHeight(cm: profile.heightCm) : "Add height"
            cell.accessoryType = .disclosureIndicator
        case .target:
            config.text = "Target Weight"
            config.image = UIImage(systemName: "target")
            config.secondaryText = profile.targetWeight.map { units.formatWeight(kg: $0) } ?? "Set"
            cell.accessoryType = .disclosureIndicator
        case .workoutReminder:
            config.text = "Daily Workout Reminder"
            config.image = UIImage(systemName: "alarm")
            let toggle = UISwitch()
            toggle.isOn = profile.workoutReminderEnabled
            toggle.onTintColor = AppTheme.accentFill
            toggle.addAction(UIAction { [weak self, weak toggle] _ in
                guard let self, let toggle else { return }
                self.setWorkoutReminder(enabled: toggle.isOn, time: self.profile.workoutReminderTime)
            }, for: .valueChanged)
            cell.accessoryView = toggle
            cell.selectionStyle = .none
        case .workoutTime:
            config.text = "Time"
            config.image = UIImage(systemName: "clock")
            let picker = UIDatePicker()
            picker.datePickerMode = .time
            picker.preferredDatePickerStyle = .compact
            picker.minuteInterval = 5
            picker.tintColor = AppTheme.accent
            picker.date = profile.workoutReminderTime.date()
            picker.addAction(UIAction { [weak self, weak picker] _ in
                guard let self, let picker else { return }
                self.setWorkoutReminder(enabled: true, time: ReminderTime(date: picker.date))
            }, for: .valueChanged)
            picker.sizeToFit()
            cell.accessoryView = picker
            cell.selectionStyle = .none
        case .reminder:
            config.text = "Monday Weigh-in Reminder"
            config.image = UIImage(systemName: "bell.badge")
            let toggle = UISwitch()
            toggle.isOn = profile.weighInReminderEnabled
            toggle.onTintColor = AppTheme.accentFill
            toggle.addAction(UIAction { [weak self, weak toggle] _ in
                guard let self, let toggle else { return }
                self.setReminder(toggle.isOn, toggle: toggle)
            }, for: .valueChanged)
            cell.accessoryView = toggle
            cell.selectionStyle = .none
        case .switchProfile:
            config.text = "Switch Profile"
            config.image = UIImage(systemName: "person.2")
        }
        cell.contentConfiguration = config
    }

    private func embed(_ view: UIView, in cell: UITableViewCell, insets: UIEdgeInsets) {
        cell.contentView.addSubview(view)
        view.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            view.topAnchor.constraint(equalTo: cell.contentView.topAnchor, constant: insets.top),
            view.bottomAnchor.constraint(equalTo: cell.contentView.bottomAnchor, constant: -insets.bottom),
            view.leadingAnchor.constraint(equalTo: cell.contentView.leadingAnchor, constant: insets.left),
            view.trailingAnchor.constraint(equalTo: cell.contentView.trailingAnchor, constant: -insets.right)
        ])
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        switch Section(rawValue: indexPath.section)! {
        case .history where indexPath.row == 0: logWeight()
        case .settings:
            switch settingsRows[indexPath.row] {
            case .edit: editProfile()
            case .target: editTarget()
            case .reminder, .workoutReminder, .workoutTime: break
            case .switchProfile: didSwitchProfile()
            }
        default: break
        }
    }

    // MARK: Delete weigh-ins

    func tableView(_ tableView: UITableView, canEditRowAt indexPath: IndexPath) -> Bool {
        Section(rawValue: indexPath.section) == .history && indexPath.row > 0
    }

    func tableView(_ tableView: UITableView, commit editingStyle: UITableViewCell.EditingStyle, forRowAt indexPath: IndexPath) {
        guard editingStyle == .delete else { return }
        let entry = newestFirst[indexPath.row - 1]
        do { try repository.deleteWeight(entry) } catch { return present(UIAlertController.error(error), animated: true) }
        ReminderScheduler.shared.refresh(using: repository)
        reload()
    }
}
