//
//  CalendarViewController.swift
//  LiftDays
//

import UIKit

final class CalendarViewController: UIViewController, UICollectionViewDataSource, UICollectionViewDelegate {
    private let profile: UserProfile
    private let repository: WorkoutRepository
    private let profileRepository: ProfileRepository
    private let didSwitchProfile: () -> Void
    private let weighInPolicy = WeighInPolicy()
    private var hasOfferedProfileCompletion = false
    /// Set when the user cancels the weigh-in sheet, so we don't nag again until next launch.
    private var weighInDeferred = false
    private let calendar = Calendar.current
    private var month = Date()
    private var dates: [Date?] = []
    private var musclesByDay: [Date: [Muscle]] = [:]
    private var collectionView: UICollectionView!
    private let monthLabel = UILabel()
    private let greetingLabel = UILabel()
    private let avatarLabel = UILabel()
    private let monthFormatter: DateFormatter = { let f = DateFormatter(); f.setLocalizedDateFormatFromTemplate("LLLL yyyy"); return f }()

    init(profile: UserProfile, repository: WorkoutRepository, profileRepository: ProfileRepository, didSwitchProfile: @escaping () -> Void) {
        self.profile = profile; self.repository = repository; self.profileRepository = profileRepository; self.didSwitchProfile = didSwitchProfile
        super.init(nibName: nil, bundle: nil)
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = AppTheme.background
        navigationItem.title = "Workouts" // back-button title on pushed screens
        buildLayout()
        NotificationCenter.default.addObserver(self, selector: #selector(appWillEnterForeground), name: UIApplication.willEnterForegroundNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(openTodaysWorkoutIfRequested), name: .openTodaysWorkout, object: nil)
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        // The greeting header replaces the navigation bar on this screen.
        navigationController?.setNavigationBarHidden(true, animated: animated)
        updateGreeting() // name may have changed in Edit Profile
        reloadMonth()
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        navigationController?.setNavigationBarHidden(false, animated: animated)
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        promptIfNeeded()
    }

    // MARK: Profile completion & weekly weigh-in

    @objc private func appWillEnterForeground() {
        weighInDeferred = false
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { [weak self] in self?.promptIfNeeded() }
    }

    /// A tapped "log today's workout" reminder opens today's page (works from a cold launch too:
    /// the request waits in ReminderScheduler until the calendar appears).
    @objc private func openTodaysWorkoutIfRequested() {
        guard view.window != nil, ReminderScheduler.shared.consumePendingWorkout(for: profile.id) else { return }
        presentedViewController?.dismiss(animated: false)
        navigationController?.popToViewController(self, animated: false)
        navigationController?.pushViewController(WorkoutDayViewController(date: Date(), profile: profile, repository: repository, profileRepository: profileRepository), animated: true)
    }

    private func promptIfNeeded() {
        openTodaysWorkoutIfRequested()
        guard view.window != nil, presentedViewController == nil, navigationController?.topViewController === self else { return }
        if !profile.hasBodyMetrics {
            guard !hasOfferedProfileCompletion else { return }
            hasOfferedProfileCompletion = true
            let setup = ProfileSetupViewController(mode: .complete(profile), repository: profileRepository) { [weak self] _ in self?.promptIfNeeded() }
            present(UINavigationController(rootViewController: setup), animated: true)
            return
        }
        guard !weighInDeferred, let id = profile.id,
              weighInPolicy.isDue(lastEntryDate: profile.orderedWeights.last?.date, skippedWeek: weighInPolicy.skippedWeek(for: id)) else { return }
        let sheet = WeighInViewController(mode: .weekly, profile: profile, repository: profileRepository) { [weak self] saved in
            if !saved { self?.weighInDeferred = true }
        }
        present(sheet.embeddedInSheet(), animated: true)
    }

    @objc private func openProfile() {
        navigationController?.pushViewController(ProfileViewController(profile: profile, repository: profileRepository, didSwitchProfile: didSwitchProfile), animated: true)
    }

    // MARK: Greeting header

    private var firstName: String {
        let name = (profile.displayName ?? "").trimmingCharacters(in: .whitespaces)
        return name.split(separator: " ").first.map(String.init) ?? "there"
    }

    private var initials: String {
        let parts = (profile.displayName ?? "").split(separator: " ").prefix(2)
        let letters = parts.compactMap(\.first).map { String($0).uppercased() }.joined()
        return letters.isEmpty ? "?" : letters
    }

    private func updateGreeting() {
        greetingLabel.text = "Hi \(firstName) 👋"
        avatarLabel.text = initials
    }

    private func makeGreetingHeader() -> UIView {
        // Left: avatar + greeting (taps open the profile). Right: Today.
        avatarLabel.font = .systemFont(ofSize: 17, weight: .bold)
        avatarLabel.textColor = AppTheme.onAccent
        avatarLabel.textAlignment = .center
        avatarLabel.backgroundColor = AppTheme.accentFill
        avatarLabel.layer.cornerRadius = 22
        avatarLabel.clipsToBounds = true

        greetingLabel.font = .preferredFont(forTextStyle: .title2).bold
        greetingLabel.adjustsFontForContentSizeCategory = true
        greetingLabel.textColor = AppTheme.primaryText
        greetingLabel.adjustsFontSizeToFitWidth = true
        greetingLabel.minimumScaleFactor = 0.7

        let dateLabel = UILabel()
        dateLabel.text = Date().formatted(.dateTime.weekday(.wide).day().month(.wide))
        dateLabel.font = .preferredFont(forTextStyle: .subheadline)
        dateLabel.adjustsFontForContentSizeCategory = true
        dateLabel.textColor = AppTheme.secondaryText

        let text = UIStackView(arrangedSubviews: [greetingLabel, dateLabel])
        text.axis = .vertical
        text.spacing = 0
        let identity = UIStackView(arrangedSubviews: [avatarLabel, text])
        identity.spacing = 12
        identity.alignment = .center
        identity.isUserInteractionEnabled = true
        identity.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(openProfile)))
        identity.isAccessibilityElement = true
        identity.accessibilityTraits = .button
        identity.accessibilityLabel = "Signed in as \(profile.displayName ?? firstName)"
        identity.accessibilityHint = "Opens your profile and weight progress"

        var todayConfig = UIButton.Configuration.tinted()
        todayConfig.title = "Today"
        todayConfig.baseForegroundColor = AppTheme.accent
        todayConfig.baseBackgroundColor = AppTheme.accent
        todayConfig.cornerStyle = .capsule
        let today = UIButton(configuration: todayConfig)
        today.addTarget(self, action: #selector(goToToday), for: .touchUpInside)
        today.setContentHuggingPriority(.required, for: .horizontal)
        today.setContentCompressionResistancePriority(.required, for: .horizontal)

        let row = UIStackView(arrangedSubviews: [identity, UIView(), today])
        row.alignment = .center
        row.spacing = 12
        NSLayoutConstraint.activate([avatarLabel.widthAnchor.constraint(equalToConstant: 44), avatarLabel.heightAnchor.constraint(equalToConstant: 44)])
        updateGreeting()
        return row
    }

    private func buildLayout() {
        let greeting = makeGreetingHeader()
        let header = UIStackView()
        header.axis = .horizontal; header.alignment = .center; header.distribution = .equalCentering
        let previous = UIButton(type: .system); previous.setImage(UIImage(systemName: "chevron.left"), for: .normal); previous.addTarget(self, action: #selector(previousMonth), for: .touchUpInside)
        let next = UIButton(type: .system); next.setImage(UIImage(systemName: "chevron.right"), for: .normal); next.addTarget(self, action: #selector(nextMonth), for: .touchUpInside)
        previous.accessibilityLabel = "Previous month"; next.accessibilityLabel = "Next month"
        [previous, next].forEach { $0.tintColor = AppTheme.accent; $0.widthAnchor.constraint(equalToConstant: 44).isActive = true }
        monthLabel.textColor = AppTheme.primaryText; monthLabel.font = .preferredFont(forTextStyle: .title2); monthLabel.adjustsFontForContentSizeCategory = true
        header.addArrangedSubview(previous); header.addArrangedSubview(monthLabel); header.addArrangedSubview(next)

        let weekdays = UIStackView(); weekdays.axis = .horizontal; weekdays.distribution = .fillEqually
        let symbols = calendar.shortWeekdaySymbols
        let offset = calendar.firstWeekday - 1
        for index in 0..<7 {
            let label = UILabel(); label.text = symbols[(index + offset) % 7].uppercased()
            label.font = .preferredFont(forTextStyle: .caption2); label.textColor = AppTheme.secondaryText; label.textAlignment = .center
            weekdays.addArrangedSubview(label)
        }

        let layout = UICollectionViewFlowLayout(); layout.minimumInteritemSpacing = 6; layout.minimumLineSpacing = 8
        collectionView = UICollectionView(frame: .zero, collectionViewLayout: layout)
        collectionView.backgroundColor = .clear; collectionView.dataSource = self; collectionView.delegate = self
        collectionView.register(DayCell.self, forCellWithReuseIdentifier: "day")

        let footer = UILabel(); footer.text = "Stored on this device"; footer.font = .preferredFont(forTextStyle: .footnote); footer.textColor = AppTheme.secondaryText; footer.textAlignment = .center
        [greeting, header, weekdays, collectionView, footer].forEach { view.addSubview($0); $0.translatesAutoresizingMaskIntoConstraints = false }
        NSLayoutConstraint.activate([
            greeting.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 8),
            greeting.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16), greeting.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
            header.topAnchor.constraint(equalTo: greeting.bottomAnchor, constant: 12), header.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16), header.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16), header.heightAnchor.constraint(equalToConstant: 48),
            weekdays.topAnchor.constraint(equalTo: header.bottomAnchor, constant: 14), weekdays.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16), weekdays.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
            collectionView.topAnchor.constraint(equalTo: weekdays.bottomAnchor, constant: 10), collectionView.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16), collectionView.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16), collectionView.bottomAnchor.constraint(equalTo: footer.topAnchor, constant: -8),
            footer.leadingAnchor.constraint(equalTo: view.leadingAnchor), footer.trailingAnchor.constraint(equalTo: view.trailingAnchor), footer.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -8)
        ])
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        let width = collectionView.bounds.width
        guard width > 0, let layout = collectionView.collectionViewLayout as? UICollectionViewFlowLayout else { return }
        let side = floor((width - 36) / 7)
        if layout.itemSize.width != side { layout.itemSize = CGSize(width: side, height: side * 1.72) }
    }

    private func reloadMonth() {
        monthLabel.text = monthFormatter.string(from: month)
        guard let interval = calendar.dateInterval(of: .month, for: month), let days = calendar.range(of: .day, in: .month, for: month) else { return }
        let leading = (calendar.component(.weekday, from: interval.start) - calendar.firstWeekday + 7) % 7
        dates = Array(repeating: nil, count: leading)
        dates += days.compactMap { calendar.date(byAdding: .day, value: $0 - 1, to: interval.start) }
        while dates.count % 7 != 0 { dates.append(nil) }
        do {
            let days = try repository.days(in: month, profile: profile)
            musclesByDay = Dictionary(days.compactMap { day in day.date.map { (calendar.startOfDay(for: $0), day.muscles) } }, uniquingKeysWith: { first, _ in first })
            collectionView?.reloadData()
        } catch { present(UIAlertController.error(error), animated: true) }
    }

    @objc private func previousMonth() { month = calendar.date(byAdding: .month, value: -1, to: month) ?? month; reloadMonth() }
    @objc private func nextMonth() { month = calendar.date(byAdding: .month, value: 1, to: month) ?? month; reloadMonth() }
    @objc private func goToToday() { month = Date(); reloadMonth() }

    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int { dates.count }

    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let cell = collectionView.dequeueReusableCell(withReuseIdentifier: "day", for: indexPath) as! DayCell
        guard let date = dates[indexPath.item] else { cell.configureEmpty(); return cell }
        cell.configure(date: date, muscles: musclesByDay[calendar.startOfDay(for: date)] ?? [], isFuture: !WorkoutDatePolicy().canEdit(date))
        return cell
    }

    func collectionView(_ collectionView: UICollectionView, shouldSelectItemAt indexPath: IndexPath) -> Bool { dates[indexPath.item] != nil }

    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        guard let date = dates[indexPath.item] else { return }
        navigationController?.pushViewController(WorkoutDayViewController(date: date, profile: profile, repository: repository, profileRepository: profileRepository), animated: true)
    }
}
