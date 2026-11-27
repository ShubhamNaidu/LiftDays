//
//  ProfileSetupViewController.swift
//  LiftDays
//
//  Create / edit / complete a profile: name, units, height, weight, optional target,
//  weekly weigh-in + daily workout reminders — with a live BMI preview.
//

import UIKit

final class ProfileSetupViewController: UIViewController, UITextFieldDelegate {
    enum Mode {
        case create
        case edit(UserProfile)
        /// Existing profile created before body metrics existed.
        case complete(UserProfile)
    }

    private let mode: Mode
    private let repository: ProfileRepository
    private let onFinish: (UserProfile) -> Void
    private var draft: ProfileDraft

    private let scrollView = UIScrollView()
    private let stack = UIStackView()
    private let preview = BMICardView()
    private let nameField = UITextField()
    private let unitControl = UISegmentedControl(items: UnitSystem.allCases.map(\.shortTitle))
    private let cmField = UITextField()
    private let feetField = UITextField()
    private let inchesField = UITextField()
    private let weightField = UITextField()
    private let targetField = UITextField()
    private let weightUnitLabel = UILabel()
    private let targetUnitLabel = UILabel()
    private var metricHeightRow: UIView!
    private var imperialHeightRow: UIView!
    private var weightSection: UIView!
    private let reminderSwitch = UISwitch()
    private let workoutReminderSwitch = UISwitch()
    private let workoutTimePicker = UIDatePicker()
    private var workoutTimeRow: UIView!
    private let saveButton = UIButton(type: .system)

    private var requiresWeight: Bool {
        switch mode {
        case .create: return true
        case .edit: return false
        case .complete(let profile): return profile.latestWeightKg == nil
        }
    }

    init(mode: Mode, repository: ProfileRepository, onFinish: @escaping (UserProfile) -> Void) {
        self.mode = mode
        self.repository = repository
        self.onFinish = onFinish
        switch mode {
        case .create: draft = ProfileDraft()
        case .edit(let profile), .complete(let profile): draft = ProfileDraft(profile: profile)
        }
        super.init(nibName: nil, bundle: nil)
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    // MARK: Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = AppTheme.background
        switch mode {
        case .create: title = "New Profile"
        case .edit: title = "Edit Profile"
        case .complete: title = "Complete Your Profile"
        }
        let cancelTitle: String
        if case .complete = mode { cancelTitle = "Later" } else { cancelTitle = "Cancel" }
        navigationItem.leftBarButtonItem = UIBarButtonItem(title: cancelTitle, primaryAction: UIAction { [weak self] _ in self?.dismiss(animated: true) })
        buildForm()
        populateFields()
        refresh()
    }

    // MARK: Form

    private func buildForm() {
        scrollView.keyboardDismissMode = .interactive
        scrollView.alwaysBounceVertical = true
        stack.axis = .vertical
        stack.spacing = 8
        view.addSubview(scrollView)
        scrollView.addSubview(stack)
        [scrollView, stack].forEach { $0.translatesAutoresizingMaskIntoConstraints = false }
        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: view.topAnchor), scrollView.bottomAnchor.constraint(equalTo: view.keyboardLayoutGuide.topAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor), scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            stack.topAnchor.constraint(equalTo: scrollView.contentLayoutGuide.topAnchor, constant: 12),
            stack.bottomAnchor.constraint(equalTo: scrollView.contentLayoutGuide.bottomAnchor, constant: -24),
            stack.leadingAnchor.constraint(equalTo: scrollView.frameLayoutGuide.leadingAnchor, constant: 16),
            stack.trailingAnchor.constraint(equalTo: scrollView.frameLayoutGuide.trailingAnchor, constant: -16)
        ])

        if case .complete = mode {
            stack.addArrangedSubview(caption("Add your height and weight to unlock BMI and weight-progress tracking.", style: .subheadline))
            stack.setCustomSpacing(14, after: stack.arrangedSubviews.last!)
        }
        stack.addArrangedSubview(preview)
        stack.setCustomSpacing(22, after: preview)

        configure(nameField, placeholder: "Your name", keyboard: .default)
        nameField.autocapitalizationType = .words
        nameField.returnKeyType = .done
        addSection("NAME", rows: [fieldRow(nameField, unit: nil)])

        unitControl.selectedSegmentIndex = UnitSystem.allCases.firstIndex(of: draft.unitSystem) ?? 0
        unitControl.selectedSegmentTintColor = AppTheme.accentFill
        unitControl.setTitleTextAttributes([.foregroundColor: AppTheme.onAccent], for: .selected)
        unitControl.addAction(UIAction { [weak self] _ in self?.unitsChanged() }, for: .valueChanged)
        addSection("UNITS", rows: [unitControl])

        configure(cmField, placeholder: "e.g. 175", keyboard: .decimalPad)
        configure(feetField, placeholder: "ft", keyboard: .numberPad)
        configure(inchesField, placeholder: "in", keyboard: .decimalPad)
        metricHeightRow = fieldRow(cmField, unit: "cm")
        let feetRow = fieldRow(feetField, unit: "ft"), inchRow = fieldRow(inchesField, unit: "in")
        let imperial = UIStackView(arrangedSubviews: [feetRow, inchRow]); imperial.spacing = 10; imperial.distribution = .fillEqually
        imperialHeightRow = imperial
        addSection("HEIGHT", rows: [metricHeightRow, imperialHeightRow])

        configure(weightField, placeholder: "Current weight", keyboard: .decimalPad)
        weightSection = addSection("CURRENT WEIGHT", rows: [fieldRow(weightField, unitLabel: weightUnitLabel)])
        weightSection.isHidden = !requiresWeight

        configure(targetField, placeholder: "Optional", keyboard: .decimalPad)
        addSection("TARGET WEIGHT", rows: [fieldRow(targetField, unitLabel: targetUnitLabel)],
                   footer: "Shown as a dashed line on your progress chart. You can change it later.")

        // Daily workout reminder at a chosen time.
        workoutReminderSwitch.isOn = draft.workoutReminderEnabled
        workoutReminderSwitch.onTintColor = AppTheme.accentFill
        workoutReminderSwitch.addAction(UIAction { [weak self] _ in
            guard let self else { return }
            self.draft.workoutReminderEnabled = self.workoutReminderSwitch.isOn
            UIView.animate(withDuration: 0.25) { self.workoutTimeRow.isHidden = !self.workoutReminderSwitch.isOn; self.workoutTimeRow.alpha = self.workoutReminderSwitch.isOn ? 1 : 0 }
        }, for: .valueChanged)
        workoutTimePicker.datePickerMode = .time
        workoutTimePicker.preferredDatePickerStyle = .compact
        workoutTimePicker.minuteInterval = 5
        workoutTimePicker.tintColor = AppTheme.accent
        workoutTimePicker.date = draft.workoutReminderTime.date()
        workoutTimePicker.addAction(UIAction { [weak self] _ in
            guard let self else { return }
            self.draft.workoutReminderTime = ReminderTime(date: self.workoutTimePicker.date)
        }, for: .valueChanged)
        let workoutRow = toggleRow("Daily workout reminder", workoutReminderSwitch)
        let timeText = UILabel(); timeText.text = "Remind me at"; timeText.font = .preferredFont(forTextStyle: .body); timeText.textColor = AppTheme.primaryText
        let timeStack = UIStackView(arrangedSubviews: [timeText, workoutTimePicker]); timeStack.alignment = .center
        workoutTimeRow = card(timeStack)
        workoutTimeRow.isHidden = !draft.workoutReminderEnabled

        reminderSwitch.isOn = draft.reminderEnabled
        reminderSwitch.onTintColor = AppTheme.accentFill
        reminderSwitch.addAction(UIAction { [weak self] _ in self?.draft.reminderEnabled = self?.reminderSwitch.isOn ?? true }, for: .valueChanged)
        let weighInRow = toggleRow("Weekly weigh-in reminder", reminderSwitch)

        addSection("REMINDERS", rows: [workoutRow, workoutTimeRow, weighInRow],
                   footer: "Daily: a nudge to log your workout (skipped once today's is logged). Weekly: every Monday at 5 PM we'll ask for your current weight.")

        saveButton.configuration = AppTheme.primaryButtonConfiguration(title: { if case .create = mode { return "Create Profile" } else { return "Save" } }())
        saveButton.configurationUpdateHandler = { button in
            button.configuration?.baseBackgroundColor = button.isEnabled ? AppTheme.accentFill : AppTheme.surfaceSecondary
            button.configuration?.baseForegroundColor = button.isEnabled ? AppTheme.onAccent : AppTheme.secondaryText
        }
        saveButton.addAction(UIAction { [weak self] _ in self?.save() }, for: .touchUpInside)
        saveButton.heightAnchor.constraint(equalToConstant: 52).isActive = true
        stack.addArrangedSubview(saveButton)
        if case .create = mode {
            stack.addArrangedSubview(caption("Stored only on this device. This is a local profile, not a secure sign-in.", style: .footnote))
        }
    }

    @discardableResult
    private func addSection(_ title: String, rows: [UIView], footer: String? = nil) -> UIView {
        let header = caption(title, style: .caption1)
        let section = UIStackView(arrangedSubviews: [header] + rows + (footer.map { [caption($0, style: .footnote)] } ?? []))
        section.axis = .vertical
        section.spacing = 6
        stack.addArrangedSubview(section)
        stack.setCustomSpacing(18, after: section)
        return section
    }

    private func toggleRow(_ title: String, _ toggle: UISwitch) -> UIView {
        let label = UILabel(); label.text = title; label.font = .preferredFont(forTextStyle: .body); label.textColor = AppTheme.primaryText
        label.numberOfLines = 0
        let row = UIStackView(arrangedSubviews: [label, toggle]); row.alignment = .center; row.spacing = 8
        return card(row)
    }

    private func caption(_ text: String, style: UIFont.TextStyle) -> UILabel {
        let label = UILabel()
        label.text = text; label.font = .preferredFont(forTextStyle: style); label.textColor = AppTheme.secondaryText
        label.numberOfLines = 0; label.adjustsFontForContentSizeCategory = true
        return label
    }

    private func configure(_ field: UITextField, placeholder: String, keyboard: UIKeyboardType) {
        field.placeholder = placeholder
        field.keyboardType = keyboard
        field.textColor = AppTheme.primaryText
        field.font = .preferredFont(forTextStyle: .body)
        field.delegate = self
        field.addAction(UIAction { [weak self] _ in self?.readFields(); self?.refresh() }, for: .editingChanged)
    }

    private func fieldRow(_ field: UITextField, unit: String?) -> UIView {
        let label = UILabel(); label.text = unit
        return fieldRow(field, unitLabel: label)
    }

    private func fieldRow(_ field: UITextField, unitLabel: UILabel) -> UIView {
        unitLabel.font = .preferredFont(forTextStyle: .body)
        unitLabel.textColor = AppTheme.secondaryText
        unitLabel.setContentHuggingPriority(.required, for: .horizontal)
        let row = UIStackView(arrangedSubviews: [field, unitLabel]); row.spacing = 8; row.alignment = .center
        let wrapped = card(row)
        wrapped.addGestureRecognizer(UITapGestureRecognizer(target: field, action: #selector(UIResponder.becomeFirstResponder)))
        return wrapped
    }

    private func card(_ content: UIView) -> UIView {
        let card = UIView()
        card.backgroundColor = AppTheme.surface
        card.layer.cornerRadius = 12
        card.layer.cornerCurve = .continuous
        card.addSubview(content)
        content.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            content.topAnchor.constraint(equalTo: card.topAnchor, constant: 8), content.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -8),
            content.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 14), content.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -14),
            card.heightAnchor.constraint(greaterThanOrEqualToConstant: 50)
        ])
        return card
    }

    // MARK: Fields ⇄ draft (fields show the selected units; the draft is always metric)

    private func format(_ value: Double) -> String { value.formatted(.number.precision(.fractionLength(0...1)).grouping(.never)) }

    private func populateFields() {
        let units = draft.unitSystem
        nameField.text = draft.name
        if let cm = draft.heightCm {
            cmField.text = format(cm)
            let (feet, inches) = UnitSystem.feetAndInches(fromCm: cm)
            feetField.text = "\(feet)"; inchesField.text = "\(inches)"
        } else {
            cmField.text = nil; feetField.text = nil; inchesField.text = nil
        }
        weightField.text = draft.weightKg.map { format(units.displayWeight(fromKg: $0)) }
        targetField.text = draft.targetWeightKg.map { format(units.displayWeight(fromKg: $0)) }
        weightUnitLabel.text = units.weightUnit
        targetUnitLabel.text = units.weightUnit
        metricHeightRow.isHidden = units == .imperial
        imperialHeightRow.isHidden = units == .metric
    }

    private func readFields() {
        let units = draft.unitSystem
        draft.name = nameField.text ?? ""
        switch units {
        case .metric:
            draft.heightCm = parseDecimal(cmField.text)
        case .imperial:
            let feet = Int(feetField.text ?? "")
            let inches = parseDecimal(inchesField.text) ?? 0
            draft.heightCm = feet.map { UnitSystem.centimetres(feet: $0, inches: inches) }
        }
        draft.weightKg = parseDecimal(weightField.text).map(units.kilograms(fromDisplay:))
        draft.targetWeightKg = parseDecimal(targetField.text).map(units.kilograms(fromDisplay:))
    }

    private func unitsChanged() {
        readFields()
        draft.unitSystem = UnitSystem.allCases[unitControl.selectedSegmentIndex]
        populateFields() // re-renders the same metric values in the new units
        refresh()
    }

    private func refresh() {
        let previewWeight = draft.weightKg ?? (requiresWeight ? nil : currentProfileWeight)
        let bmi = draft.isHeightValid ? previewWeight.flatMap { BMI(weightKg: $0, heightCm: draft.heightCm ?? 0) } : nil
        preview.configure(bmi: bmi, heightCm: draft.isHeightValid ? draft.heightCm : nil, unitSystem: draft.unitSystem)
        saveButton.isEnabled = draft.isValid(requiresWeight: requiresWeight)
    }

    private var currentProfileWeight: Double? {
        switch mode {
        case .create: return nil
        case .edit(let profile), .complete(let profile): return profile.latestWeightKg
        }
    }

    func textFieldShouldReturn(_ textField: UITextField) -> Bool { textField.resignFirstResponder(); return true }

    // MARK: Save

    private func save() {
        readFields()
        guard draft.isValid(requiresWeight: requiresWeight) else { return }
        do {
            let profile: UserProfile
            switch mode {
            case .create:
                profile = try repository.createProfile(draft)
            case .edit(let existing):
                try repository.update(existing, with: draft)
                profile = existing
            case .complete(let existing):
                try repository.update(existing, with: draft)
                if requiresWeight, let weight = draft.weightKg { try repository.logWeight(weight, for: existing) }
                profile = existing
            }
            let finish = { [weak self] in
                guard let self else { return }
                ReminderScheduler.shared.refresh(using: self.repository)
                self.dismiss(animated: true) { self.onFinish(profile) }
            }
            if draft.reminderEnabled || draft.workoutReminderEnabled {
                ReminderScheduler.shared.requestAuthorizationIfNeeded { _ in finish() }
            } else {
                finish()
            }
        } catch {
            present(UIAlertController.error(error), animated: true)
        }
    }
}
