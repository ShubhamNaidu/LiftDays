//
//  WorkoutDayViewController.swift
//  LiftDays
//
//  One section per muscle trained that day; each section lists its exercises.
//  Every change is saved immediately.
//

import UIKit

final class WorkoutDayViewController: UIViewController, UITableViewDataSource, UITableViewDelegate {
    private enum Row {
        case exercise(session: Int, index: Int)
        case addExercise(session: Int)
        case addMuscle
        case calories
        case bodyWeight
    }

    private let date: Date
    private let profile: UserProfile
    private let repository: WorkoutRepository
    private let profileRepository: ProfileRepository
    private var draft = WorkoutDraft()
    private var hasPromptedForMuscle = false
    private let tableView = UITableView(frame: .zero, style: .insetGrouped)
    private let finishBar = UIView()
    private let finishButton = UIButton(type: .system)
    private var canEdit: Bool { WorkoutDatePolicy().canEdit(date) }

    init(date: Date, profile: UserProfile, repository: WorkoutRepository, profileRepository: ProfileRepository) {
        self.date = date; self.profile = profile; self.repository = repository; self.profileRepository = profileRepository
        super.init(nibName: nil, bundle: nil)
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    // MARK: Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = AppTheme.background
        navigationItem.largeTitleDisplayMode = .never
        title = date.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day())
        guard canEdit else { return showUpcoming() }
        do { draft = try repository.draft(on: date, profile: profile) } catch { present(UIAlertController.error(error), animated: true) }
        buildTable()
        pruneEmptyMuscles() // clean up muscles saved without exercises (older versions)
        updateEditButton()
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        // A muscle only counts once it has an exercise (e.g. its last exercise was deleted).
        if canEdit, isMovingFromParent || isBeingDismissed { pruneEmptyMuscles() }
    }

    private func pruneEmptyMuscles() {
        guard draft.sessions.contains(where: { $0.exercises.isEmpty }) else { return }
        draft.sessions.removeAll { $0.exercises.isEmpty }
        persist()
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        // A fresh day starts by asking what was trained.
        guard canEdit, draft.sessions.isEmpty, !hasPromptedForMuscle else { return }
        hasPromptedForMuscle = true
        presentMusclePicker()
    }

    private func buildTable() {
        tableView.backgroundColor = .clear; tableView.separatorColor = AppTheme.divider
        tableView.dataSource = self; tableView.delegate = self
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: "cell")
        tableView.register(ExerciseCell.self, forCellReuseIdentifier: "exercise")
        tableView.register(MuscleHeaderView.self, forHeaderFooterViewReuseIdentifier: "header")
        tableView.sectionHeaderTopPadding = 8

        let finish = finishButton
        finish.configuration = AppTheme.primaryButtonConfiguration(title: "Finish Workout")
        finish.configuration?.image = UIImage(systemName: "checkmark.seal.fill")
        finish.configuration?.imagePadding = 8
        // Always visible; disabled (with a hint) until the day has at least one exercise.
        finish.configurationUpdateHandler = { button in
            button.configuration?.title = button.isEnabled ? "Finish Workout" : "Add an exercise to finish"
            button.configuration?.image = button.isEnabled ? UIImage(systemName: "checkmark.seal.fill") : nil
            button.configuration?.baseBackgroundColor = button.isEnabled ? AppTheme.accentFill : AppTheme.surfaceSecondary
            button.configuration?.baseForegroundColor = button.isEnabled ? AppTheme.onAccent : AppTheme.secondaryText
        }
        finish.addAction(UIAction { [weak self] _ in self?.finishWorkout() }, for: .touchUpInside)
        finishBar.addSubview(finish)
        finish.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            finish.topAnchor.constraint(equalTo: finishBar.topAnchor, constant: 8),
            finish.leadingAnchor.constraint(equalTo: finishBar.leadingAnchor, constant: 20), finish.trailingAnchor.constraint(equalTo: finishBar.trailingAnchor, constant: -20),
            finish.bottomAnchor.constraint(equalTo: finishBar.bottomAnchor, constant: -8), finish.heightAnchor.constraint(equalToConstant: 52)
        ])

        // Hidden arranged subviews collapse, so the table fills the screen until there's something to finish.
        let stack = UIStackView(arrangedSubviews: [tableView, finishBar])
        stack.axis = .vertical
        view.addSubview(stack)
        stack.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: view.topAnchor), stack.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor),
            stack.leadingAnchor.constraint(equalTo: view.leadingAnchor), stack.trailingAnchor.constraint(equalTo: view.trailingAnchor)
        ])
    }

    private func showUpcoming() {
        let titleLabel = UILabel(); titleLabel.text = "Upcoming"; titleLabel.font = .preferredFont(forTextStyle: .largeTitle); titleLabel.textColor = AppTheme.primaryText
        let detail = UILabel()
        detail.text = "Workout logging opens on \(date.formatted(.dateTime.month(.wide).day()))."
        detail.textColor = AppTheme.secondaryText; detail.font = .preferredFont(forTextStyle: .body); detail.numberOfLines = 0; detail.textAlignment = .center
        let stack = UIStackView(arrangedSubviews: [titleLabel, detail]); stack.axis = .vertical; stack.alignment = .center; stack.spacing = 12
        view.addSubview(stack); stack.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([stack.centerYAnchor.constraint(equalTo: view.centerYAnchor), stack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 35), stack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -35)])
    }

    private func updateEditButton() {
        let hasExercises = draft.sessions.contains { !$0.exercises.isEmpty }
        navigationItem.rightBarButtonItem = hasExercises ? editButtonItem : nil
        finishButton.isEnabled = hasExercises
        if !hasExercises && isEditing { setEditing(false, animated: true) }
    }

    override func setEditing(_ editing: Bool, animated: Bool) {
        super.setEditing(editing, animated: animated)
        tableView.setEditing(editing, animated: animated)
    }

    // MARK: Persistence

    private func persist(reload: Bool = true) {
        let hadWorkout = profile.hasWorkout(on: date)
        do { try repository.save(draft, on: date, profile: profile) } catch { present(UIAlertController.error(error), animated: true) }
        // Today's workout reminder is skipped once a workout is logged (and restored if it's cleared).
        if Calendar.current.isDateInToday(date), hadWorkout != profile.hasWorkout(on: date) {
            ReminderScheduler.shared.refresh(using: profileRepository)
        }
        if reload { tableView.reloadData() }
        updateEditButton()
    }

    // MARK: Actions

    /// Cancelling keeps the user on the day page (they may only want to log weight or calories).
    private func presentMusclePicker() {
        let picker = MusclePickerViewController(alreadyAdded: Set(draft.muscles), onPick: { [weak self] muscle in
            // The muscle is only added once an exercise is picked for it; cancelling adds nothing.
            self?.presentExercisePicker(for: muscle)
        })
        present(picker.embeddedInSheet(), animated: true)
    }

    private func presentExercisePicker(session index: Int) {
        presentExercisePicker(for: draft.sessions[index].muscle)
    }

    /// Adds the picked exercise to `muscle`'s section, creating the section if it doesn't exist yet.
    private func presentExercisePicker(for muscle: Muscle) {
        let existing = draft.sessions.first { $0.muscle == muscle }?.exercises.map(\.name) ?? []
        let custom = (try? repository.customExerciseNames(for: muscle, profile: profile)) ?? []
        let picker = ExercisePickerViewController(muscle: muscle, customNames: custom, alreadyAdded: Set(existing)) { [weak self] exercise in
            guard let self else { return }
            if let index = self.draft.sessions.firstIndex(where: { $0.muscle == muscle }) {
                self.draft.sessions[index].exercises.append(exercise)
            } else {
                self.draft.sessions.append(MuscleSessionDraft(muscle: muscle, exercises: [exercise]))
            }
            self.persist()
        }
        present(UINavigationController(rootViewController: picker), animated: true)
    }

    private func removeMuscle(at index: Int) {
        let session = draft.sessions[index]
        let remove = { [weak self] in
            guard let self else { return }
            self.draft.sessions.remove(at: index)
            self.persist()
        }
        guard !session.exercises.isEmpty else { return remove() }
        let alert = UIAlertController(title: "Remove \(session.muscle.title)?", message: "Its \(session.exercises.count) exercise(s) will be deleted.", preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        alert.addAction(UIAlertAction(title: "Remove", style: .destructive) { _ in remove() })
        present(alert, animated: true)
    }

    private func editCalories() {
        let menu = UIAlertController(title: "Calorie Estimate", message: "Estimate active calories for the whole session.", preferredStyle: .actionSheet)
        CalorieIntensity.allCases.forEach { intensity in
            menu.addAction(UIAlertAction(title: intensity.title, style: .default) { [weak self] _ in self?.showCalorieInputs(intensity) })
        }
        if draft.calories != nil {
            menu.addAction(UIAlertAction(title: "Clear Estimate", style: .destructive) { [weak self] _ in self?.draft.calories = nil; self?.persist() })
        }
        menu.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        if let row = tableView.indexPathsForVisibleRows?.first(where: { if case .calories = self.row(at: $0) { return true }; return false }),
           let cell = tableView.cellForRow(at: row) {
            menu.popoverPresentationController?.sourceView = cell
        }
        present(menu, animated: true)
    }

    private func showCalorieInputs(_ intensity: CalorieIntensity) {
        let alert = UIAlertController(title: intensity.title, message: "MET-based estimate. Actual burn varies.", preferredStyle: .alert)
        alert.addTextField { [draft] field in
            field.placeholder = "Workout duration (minutes)"; field.keyboardType = .numberPad
            if let minutes = draft.calories?.durationMinutes { field.text = "\(minutes)" }
        }
        // Body weight is shown in the profile's units and pre-filled from the latest weigh-in.
        let units = profile.unitSystem
        alert.addTextField { [draft, profile, self] field in
            field.placeholder = "Body weight (\(units.weightUnit))"; field.keyboardType = .decimalPad
            if let kg = draft.calories?.bodyWeightKg ?? self.weightEntryForDay?.weightKg ?? profile.latestWeightKg {
                field.text = units.formatWeight(kg: kg, includeUnit: false)
            }
        }
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        alert.addAction(UIAlertAction(title: "Apply", style: .default) { [weak self, weak alert] _ in
            guard let self else { return }
            let duration = Int(alert?.textFields?[0].text ?? "") ?? 0
            let weight = parseDecimal(alert?.textFields?[1].text).map(units.kilograms(fromDisplay:)) ?? 0
            guard duration > 0, duration <= 600, ProfileDraft.weightRangeKg.contains(weight) else {
                let invalid = UIAlertController(title: "Check your inputs", message: "Enter a duration (1–600 min) and your body weight in \(units.weightUnit).", preferredStyle: .alert)
                invalid.addAction(UIAlertAction(title: "OK", style: .default))
                return self.present(invalid, animated: true)
            }
            let calories = CalorieDraft(durationMinutes: duration, bodyWeightKg: weight, intensity: intensity)
            self.draft.calories = calories
            self.persist()
            self.celebrate(calories)
        })
        present(alert, animated: true)
    }

    // MARK: Celebrations

    private func celebrate(_ calories: CalorieDraft) {
        guard let estimate = calories.estimate else { return }
        let kcal = Int(estimate.rounded())
        let message: String
        switch kcal {
        case ..<150: message = "Every bit counts. Keep moving!"
        case ..<300: message = "Solid burn. Nicely done!"
        case ..<500: message = "That's a serious burn! 🔥"
        default: message = "Absolute furnace. Incredible effort!"
        }
        present(CelebrationViewController(Celebration(
            symbol: "flame.fill", tint: .systemOrange,
            headline: "Calories Burned", value: kcal, unit: "kcal",
            message: message,
            detail: "\(calories.durationMinutes) min · \(calories.intensity.title)\nMET-based estimate",
            buttonTitle: "Awesome"
        )), animated: true)
    }

    private func finishWorkout() {
        let sessions = draft.sessions.filter { !$0.exercises.isEmpty }
        guard !sessions.isEmpty else { return }
        let exercises = sessions.reduce(0) { $0 + $1.exercises.count }
        // Strength sets and cardio minutes are counted separately; the hero number prefers sets.
        let strengthSets = sessions.filter { $0.metric == .sets }.reduce(0) { $0 + $1.total }
        let cardioMinutes = sessions.filter { $0.metric == .minutes }.reduce(0) { $0 + $1.total }
        let (heroValue, heroMetric): (Int, ExerciseMetric) = strengthSets > 0 ? (strengthSets, .sets) : (cardioMinutes, .minutes)
        var detail = "\(exercises) exercise\(exercises == 1 ? "" : "s") · " + sessions.map(\.muscle.title).joined(separator: ", ")
        if strengthSets > 0 && cardioMinutes > 0 { detail += "\n+ \(ExerciseMetric.minutes.format(cardioMinutes)) of cardio" }
        if let kcal = draft.calories?.estimate { detail += "\n~\(Int(kcal.rounded())) kcal burned" }
        let praise = Self.appreciations.randomElement() ?? Self.appreciations[0]
        present(CelebrationViewController(Celebration(
            symbol: "trophy.fill", tint: AppTheme.accent,
            headline: "Workout Logged", value: heroValue, unit: heroMetric.unit(for: heroValue),
            message: praise,
            detail: detail,
            buttonTitle: "Done"
        )) { [weak self] in
            self?.navigationController?.popViewController(animated: true)
        }, animated: true)
    }

    private static let appreciations = [
        "Great work! 💪",
        "Crushed it today!",
        "Another day stronger.",
        "Beast mode: complete.",
        "That's how it's done!",
        "Consistency looks good on you.",
        "Showed up. Lifted. Logged it."
    ]

    // MARK: Table structure

    private var calorieSectionIndex: Int { draft.sessions.count + (canAddMuscle ? 1 : 0) }
    private var canAddMuscle: Bool { draft.sessions.count < Muscle.allCases.count }

    private func row(at indexPath: IndexPath) -> Row {
        if indexPath.section < draft.sessions.count {
            let count = draft.sessions[indexPath.section].exercises.count
            return indexPath.row < count ? .exercise(session: indexPath.section, index: indexPath.row) : .addExercise(session: indexPath.section)
        }
        guard indexPath.section == calorieSectionIndex else { return .addMuscle }
        return indexPath.row == 0 ? .calories : .bodyWeight
    }

    func numberOfSections(in tableView: UITableView) -> Int { calorieSectionIndex + 1 }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        if section < draft.sessions.count { return draft.sessions[section].exercises.count + 1 }
        return section == calorieSectionIndex ? 2 : 1
    }

    func tableView(_ tableView: UITableView, viewForHeaderInSection section: Int) -> UIView? {
        guard section < draft.sessions.count else { return nil }
        let header = tableView.dequeueReusableHeaderFooterView(withIdentifier: "header") as! MuscleHeaderView
        configure(header, section: section)
        return header
    }

    private func configure(_ header: MuscleHeaderView, section: Int) {
        let session = draft.sessions[section]
        let count = session.exercises.count
        let summary = count == 0 ? nil : "\(count) exercise\(count == 1 ? "" : "s") · \(session.metric.format(session.total))"
        header.configure(muscle: session.muscle, summary: summary) { [weak self] in self?.removeMuscle(at: section) }
    }

    private func refreshHeader(section: Int) {
        guard section < draft.sessions.count, let header = tableView.headerView(forSection: section) as? MuscleHeaderView else { return }
        configure(header, section: section)
    }

    func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        section == calorieSectionIndex ? "Session" : nil
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        switch row(at: indexPath) {
        case let .exercise(session, index):
            let cell = tableView.dequeueReusableCell(withIdentifier: "exercise", for: indexPath) as! ExerciseCell
            cell.configure(exercise: draft.sessions[session].exercises[index], metric: draft.sessions[session].metric) { [weak self, weak cell] value in
                // Resolve the current position: rows may have moved since this cell was configured.
                guard let self, let cell, let current = tableView.indexPath(for: cell),
                      case let .exercise(session, index) = self.row(at: current) else { return }
                self.draft.sessions[session].exercises[index][self.draft.sessions[session].metric] = value
                self.persist(reload: false)
                self.refreshHeader(section: session)
            }
            return cell
        case let .addExercise(session):
            return actionCell(indexPath, title: "Add \(draft.sessions[session].muscle.title) exercise", symbol: "plus.circle.fill")
        case .addMuscle:
            return actionCell(indexPath, title: draft.sessions.isEmpty ? "Choose muscle or cardio" : "Add muscle or cardio", symbol: "plus.square.on.square")
        case .calories:
            let cell = tableView.dequeueReusableCell(withIdentifier: "cell", for: indexPath)
            var config = UIListContentConfiguration.valueCell()
            config.image = UIImage(systemName: "flame.fill"); config.imageProperties.tintColor = .systemOrange
            config.text = "Active calories"; config.textProperties.color = AppTheme.primaryText
            if let calories = draft.calories, let estimate = calories.estimate {
                config.secondaryText = "~\(Int(estimate.rounded())) kcal · \(calories.durationMinutes) min"
            } else {
                config.secondaryText = "Estimate"
            }
            config.secondaryTextProperties.color = AppTheme.secondaryText
            cell.contentConfiguration = config
            cell.backgroundColor = AppTheme.surface
            cell.accessoryType = .disclosureIndicator
            return cell
        case .bodyWeight:
            let cell = tableView.dequeueReusableCell(withIdentifier: "cell", for: indexPath)
            var config = UIListContentConfiguration.valueCell()
            config.image = UIImage(systemName: "scalemass.fill"); config.imageProperties.tintColor = AppTheme.accentSecondary
            config.text = "Body weight"; config.textProperties.color = AppTheme.primaryText
            config.secondaryText = weightEntryForDay.map { profile.unitSystem.formatWeight(kg: $0.weightKg) } ?? "Log"
            config.secondaryTextProperties.color = weightEntryForDay == nil ? AppTheme.accent : AppTheme.secondaryText
            cell.contentConfiguration = config
            cell.backgroundColor = AppTheme.surface
            cell.accessoryType = .disclosureIndicator
            return cell
        }
    }

    /// The weigh-in logged on this page's date, if any.
    private var weightEntryForDay: WeightEntry? {
        profile.orderedWeights.last { $0.date.map { Calendar.current.isDate($0, inSameDayAs: date) } ?? false }
    }

    private func logBodyWeight() {
        let sheet = WeighInViewController(mode: .manual, date: date, profile: profile, repository: profileRepository) { [weak self] saved in
            guard saved, let self else { return }
            self.tableView.reloadSections([self.calorieSectionIndex], with: .none)
        }
        present(sheet.embeddedInSheet(), animated: true)
    }

    private func actionCell(_ indexPath: IndexPath, title: String, symbol: String) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "cell", for: indexPath)
        var config = cell.defaultContentConfiguration()
        config.text = title; config.textProperties.color = AppTheme.accent; config.textProperties.font = .preferredFont(forTextStyle: .body).withWeight(.semibold)
        config.image = UIImage(systemName: symbol); config.imageProperties.tintColor = AppTheme.accent
        cell.contentConfiguration = config
        cell.backgroundColor = AppTheme.surface
        cell.accessoryType = .none
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        switch row(at: indexPath) {
        case let .exercise(session, index): typeValue(session: session, index: index)
        case let .addExercise(session): presentExercisePicker(session: session)
        case .addMuscle: presentMusclePicker()
        case .calories: editCalories()
        case .bodyWeight: logBodyWeight()
        }
    }

    /// Tapping an exercise lets you type an exact sets count or duration.
    private func typeValue(session: Int, index: Int) {
        let metric = draft.sessions[session].metric
        let exercise = draft.sessions[session].exercises[index]
        presentValueEntry(metric: metric, current: exercise[metric], title: exercise.name) { [weak self] value in
            guard let self, session < self.draft.sessions.count, index < self.draft.sessions[session].exercises.count else { return }
            self.draft.sessions[session].exercises[index][metric] = value
            self.persist()
        }
    }

    // MARK: Delete & reorder

    func tableView(_ tableView: UITableView, canEditRowAt indexPath: IndexPath) -> Bool {
        if case .exercise = row(at: indexPath) { return true }
        return false
    }

    func tableView(_ tableView: UITableView, commit editingStyle: UITableViewCell.EditingStyle, forRowAt indexPath: IndexPath) {
        guard editingStyle == .delete, case let .exercise(session, index) = row(at: indexPath) else { return }
        draft.sessions[session].exercises.remove(at: index)
        persist(reload: false)
        tableView.performBatchUpdates({ tableView.deleteRows(at: [indexPath], with: .automatic) }) { _ in tableView.reloadData() }
        updateEditButton()
    }

    func tableView(_ tableView: UITableView, canMoveRowAt indexPath: IndexPath) -> Bool {
        if case .exercise = row(at: indexPath) { return true }
        return false
    }

    /// Exercises can only be reordered within their own muscle section.
    func tableView(_ tableView: UITableView, targetIndexPathForMoveFromRowAt source: IndexPath, toProposedIndexPath proposed: IndexPath) -> IndexPath {
        let lastRow = draft.sessions[source.section].exercises.count - 1
        if proposed.section < source.section { return IndexPath(row: 0, section: source.section) }
        if proposed.section > source.section { return IndexPath(row: lastRow, section: source.section) }
        return IndexPath(row: min(proposed.row, lastRow), section: source.section)
    }

    func tableView(_ tableView: UITableView, moveRowAt source: IndexPath, to destination: IndexPath) {
        let moved = draft.sessions[source.section].exercises.remove(at: source.row)
        draft.sessions[source.section].exercises.insert(moved, at: destination.row)
        persist(reload: false)
    }
}
