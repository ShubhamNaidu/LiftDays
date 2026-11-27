//
//  WeighInViewController.swift
//  LiftDays
//
//  Sheet for logging a weight — the Monday weekly weigh-in, "Log weight" from the profile
//  screen, or a specific (past) day from the workout day page. Saving shows a celebration card.
//

import UIKit

final class WeighInViewController: UIViewController, UIAdaptivePresentationControllerDelegate {
    enum Mode { case weekly, manual }

    private let mode: Mode
    /// The day the weight is logged for (defaults to today).
    private let date: Date
    private let profile: UserProfile
    private let repository: ProfileRepository
    private let onFinish: (_ saved: Bool) -> Void
    private let policy = WeighInPolicy()

    private let valueField = UITextField()
    private let stepper = UIStepper()
    private let saveButton = UIButton(type: .system)
    private var units: UnitSystem { profile.unitSystem }
    private var isToday: Bool { Calendar.current.isDateInToday(date) }
    /// Entry already logged on `date`, if any (saving replaces it).
    private var existingEntry: WeightEntry? {
        profile.orderedWeights.last { $0.date.map { Calendar.current.isDate($0, inSameDayAs: date) } ?? false }
    }
    /// Most recent entry before `date` — the baseline for "change since last weigh-in".
    private var previousEntry: WeightEntry? { profile.orderedWeights.last { ($0.date ?? .distantFuture) < date } }
    private var didFinish = false

    init(mode: Mode, date: Date = Date(), profile: UserProfile, repository: ProfileRepository, onFinish: @escaping (_ saved: Bool) -> Void = { _ in }) {
        self.mode = mode; self.date = Calendar.current.startOfDay(for: date); self.profile = profile; self.repository = repository; self.onFinish = onFinish
        super.init(nibName: nil, bundle: nil)
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    /// Wraps in a navigation controller presented as a medium/large sheet.
    func embeddedInSheet() -> UINavigationController {
        let navigation = UINavigationController(rootViewController: self)
        navigation.presentationController?.delegate = self
        navigation.sheetPresentationController?.detents = [.medium(), .large()]
        navigation.sheetPresentationController?.prefersGrabberVisible = true
        return navigation
    }

    // MARK: Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = AppTheme.background
        title = mode == .weekly ? "Weekly Weigh-in" : (isToday ? "Log Weight" : date.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated)))
        navigationItem.leftBarButtonItem = UIBarButtonItem(systemItem: .cancel, primaryAction: UIAction { [weak self] _ in self?.close(saved: false) })
        buildLayout()
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        valueField.becomeFirstResponder()
    }

    private func buildLayout() {
        let last = previousEntry
        let existing = existingEntry

        let icon = UIImageView(image: UIImage(systemName: "scalemass.fill"))
        icon.tintColor = AppTheme.accent
        icon.preferredSymbolConfiguration = .init(pointSize: 30, weight: .semibold)

        let prompt = UILabel()
        switch (mode, isToday) {
        case (.weekly, _): prompt.text = "Hi \(profile.displayName ?? "there"), what's your weight this week?"
        case (.manual, true): prompt.text = "What's your weight today?"
        case (.manual, false): prompt.text = "What was your weight on \(date.formatted(.dateTime.weekday(.wide).day().month(.wide)))?"
        }
        prompt.font = .preferredFont(forTextStyle: .headline)
        prompt.textColor = AppTheme.primaryText
        prompt.numberOfLines = 0
        prompt.textAlignment = .center

        let startKg = existing?.weightKg ?? last?.weightKg ?? profile.latestWeightKg ?? 70
        let startValue = units.displayWeight(fromKg: startKg)
        valueField.text = format(startValue)
        valueField.keyboardType = .decimalPad
        valueField.textAlignment = .center
        let rounded = UIFont.systemFont(ofSize: 52, weight: .heavy)
        valueField.font = rounded.fontDescriptor.withDesign(.rounded).map { UIFont(descriptor: $0, size: 52) } ?? rounded
        valueField.textColor = AppTheme.primaryText
        valueField.adjustsFontSizeToFitWidth = true
        valueField.accessibilityLabel = "Weight in \(units == .metric ? "kilograms" : "pounds")"
        valueField.addAction(UIAction { [weak self] _ in self?.fieldChanged() }, for: .editingChanged)

        let unitLabel = UILabel()
        unitLabel.text = units.weightUnit
        unitLabel.font = .systemFont(ofSize: 22, weight: .semibold)
        unitLabel.textColor = AppTheme.accent
        let valueRow = UIStackView(arrangedSubviews: [valueField, unitLabel])
        valueRow.alignment = .firstBaseline
        valueRow.spacing = 6

        stepper.minimumValue = units.displayWeight(fromKg: ProfileDraft.weightRangeKg.lowerBound)
        stepper.maximumValue = units.displayWeight(fromKg: ProfileDraft.weightRangeKg.upperBound)
        stepper.stepValue = 0.1
        stepper.value = startValue
        stepper.addAction(UIAction { [weak self] _ in
            guard let self else { return }
            self.valueField.text = self.format(self.stepper.value)
            self.updateSaveEnabled()
        }, for: .valueChanged)

        let hint = UILabel()
        if let existing {
            hint.text = "Already logged \(units.formatWeight(kg: existing.weightKg)) for this day. Saving will update it."
        } else if let last, let date = last.date {
            hint.text = "Previous: \(units.formatWeight(kg: last.weightKg)) on \(date.formatted(.dateTime.day().month(.abbreviated)))"
        } else {
            hint.text = "This will be your first weigh-in."
        }
        hint.font = .preferredFont(forTextStyle: .footnote)
        hint.textColor = AppTheme.secondaryText
        hint.textAlignment = .center
        hint.numberOfLines = 0

        saveButton.configuration = AppTheme.primaryButtonConfiguration(title: existing == nil ? "Save Weight" : "Update Weight")
        saveButton.configurationUpdateHandler = { button in
            button.configuration?.baseBackgroundColor = button.isEnabled ? AppTheme.accentFill : AppTheme.surfaceSecondary
            button.configuration?.baseForegroundColor = button.isEnabled ? AppTheme.onAccent : AppTheme.secondaryText
        }
        saveButton.addAction(UIAction { [weak self] _ in self?.save() }, for: .touchUpInside)

        var arranged: [UIView] = [icon, prompt, valueRow, stepper, hint, saveButton]
        if mode == .weekly {
            let skip = UIButton(type: .system)
            skip.setTitle("Skip this week", for: .normal)
            skip.tintColor = AppTheme.secondaryText
            skip.addAction(UIAction { [weak self] _ in self?.skipWeek() }, for: .touchUpInside)
            arranged.append(skip)
        }
        let stack = UIStackView(arrangedSubviews: arranged)
        stack.axis = .vertical
        stack.alignment = .center
        stack.spacing = 10
        stack.setCustomSpacing(18, after: hint)
        view.addSubview(stack)
        stack.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 16),
            stack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24),
            stack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -24),
            valueField.widthAnchor.constraint(greaterThanOrEqualToConstant: 120),
            saveButton.widthAnchor.constraint(equalTo: stack.widthAnchor),
            saveButton.heightAnchor.constraint(equalToConstant: 52)
        ])
    }

    private func format(_ value: Double) -> String { value.formatted(.number.precision(.fractionLength(1)).grouping(.never)) }

    private var enteredKg: Double? {
        parseDecimal(valueField.text).map(units.kilograms(fromDisplay:)).flatMap { ProfileDraft.weightRangeKg.contains($0) ? $0 : nil }
    }

    private func fieldChanged() {
        if let value = parseDecimal(valueField.text) { stepper.value = value }
        updateSaveEnabled()
    }

    private func updateSaveEnabled() { saveButton.isEnabled = enteredKg != nil }

    // MARK: Actions

    private func save() {
        guard let kg = enteredKg else { return }
        let previous = previousEntry
        do {
            try repository.logWeight(kg, on: date, for: profile)
        } catch {
            return present(UIAlertController.error(error), animated: true)
        }
        ReminderScheduler.shared.refresh(using: repository)
        let celebration = Self.celebration(kg: kg, previousKg: previous?.weightKg, targetKg: profile.targetWeight, units: units)
        let presenter = presentingViewController
        didFinish = true
        dismiss(animated: true) { [onFinish] in
            onFinish(true)
            presenter?.present(CelebrationViewController(celebration), animated: true)
        }
    }

    private func skipWeek() {
        guard let id = profile.id else { return }
        policy.skipThisWeek(for: id)
        ReminderScheduler.shared.refresh(using: repository)
        close(saved: false)
    }

    private func close(saved: Bool) {
        didFinish = true
        dismiss(animated: true) { [onFinish] in onFinish(saved) }
    }

    func presentationControllerDidDismiss(_ presentationController: UIPresentationController) {
        if !didFinish { onFinish(false) }
    }

    // MARK: Celebration content

    static func celebration(kg: Double, previousKg: Double?, targetKg: Double?, units: UnitSystem) -> Celebration {
        var details = [units.formatWeight(kg: kg)]
        let message: String
        if let previousKg {
            let change = kg - previousKg
            details.append("\(units.formatWeightChange(kg: change)) since last weigh-in")
            if let targetKg {
                let before = abs(previousKg - targetKg), after = abs(kg - targetKg)
                if after < 0.25 { message = "Target reached! 🎉" }
                else if after < before { message = "Moving toward your goal! 💪" }
                else if abs(change) < 0.05 { message = "Holding steady. Keep going!" }
                else { message = "Small steps add up. Stay consistent." }
            } else {
                message = abs(change) < 0.05 ? "Holding steady. Nice consistency!" : "Logged. Consistency is everything!"
            }
        } else {
            message = "First weigh-in logged! 🎯"
        }
        if let targetKg, abs(kg - targetKg) >= 0.25 {
            details.append("\(units.formatWeight(kg: abs(kg - targetKg))) to your target")
        }
        return Celebration(symbol: "scalemass.fill", tint: AppTheme.accent, headline: "Weigh-in Saved",
                           value: nil, unit: nil, message: message,
                           detail: details.joined(separator: "\n"), buttonTitle: "Great")
    }
}
