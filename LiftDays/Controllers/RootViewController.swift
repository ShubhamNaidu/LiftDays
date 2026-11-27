//
//  RootViewController.swift
//  LiftDays
//
//  Created by Shubham Naidu on 29/10/26.
//
//  Root router: profile chooser ⇄ calendar.
//

import UIKit
import CoreData

final class RootViewController: UIViewController {
    private let appDelegate = UIApplication.shared.delegate as! AppDelegate
    private lazy var repository = WorkoutRepository(context: appDelegate.persistentContainer.viewContext)
    private lazy var profileRepository = ProfileRepository(context: appDelegate.persistentContainer.viewContext)
    private let selectedProfileKey = "selectedProfileID"
    /// When true, the next `install(child:)` crossfades instead of swapping instantly.
    private var currentTransitionAnimated = false

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = AppTheme.splashTop
        let splash = SplashViewController(prepare: { [appDelegate] in
            _ = appDelegate.persistentContainer
        }, onFinish: { [weak self] in
            self?.view.backgroundColor = AppTheme.background
            self?.route(animated: true)
        })
        install(child: splash)
    }

    private func route(animated: Bool = false) {
        currentTransitionAnimated = animated
        defer { currentTransitionAnimated = false }
        _ = appDelegate.persistentContainer
        if let error = appDelegate.storeLoadError { return showError(error) }
        do {
            let profiles = try profileRepository.profiles()
            let scheduler = ReminderScheduler.shared
            scheduler.profileLookup = { [weak self] id in (try? self?.profileRepository.profiles())?.first { $0.id == id } }
            scheduler.reschedule(for: profiles)
            let selectedID = UserDefaults.standard.string(forKey: selectedProfileKey).flatMap(UUID.init(uuidString:))
            if let profile = profiles.first(where: { $0.id == selectedID }) {
                showCalendar(profile: profile)
            } else {
                showProfileChooser(profiles: profiles)
            }
        } catch {
            showError(error)
        }
    }

    private func showProfileChooser(profiles: [UserProfile]) {
        let chooser = ProfileChooserViewController(profiles: profiles, repository: profileRepository) { [weak self] profile in
            guard let self else { return }
            UserDefaults.standard.set(profile.id?.uuidString, forKey: self.selectedProfileKey)
            self.showCalendar(profile: profile)
        }
        install(child: chooser)
    }

    private func showCalendar(profile: UserProfile) {
        let calendar = CalendarViewController(profile: profile, repository: repository, profileRepository: profileRepository) { [weak self] in
            guard let self else { return }
            UserDefaults.standard.removeObject(forKey: self.selectedProfileKey)
            self.route()
        }
        let navigation = UINavigationController(rootViewController: calendar)
        navigation.navigationBar.prefersLargeTitles = true
        navigation.navigationBar.tintColor = AppTheme.accent
        install(child: navigation)
    }

    private func install(child: UIViewController) {
        let swap = { [self] in
            children.forEach { $0.willMove(toParent: nil); $0.view.removeFromSuperview(); $0.removeFromParent() }
            embed(child)
        }
        if currentTransitionAnimated {
            UIView.transition(with: view, duration: 0.35, options: [.transitionCrossDissolve, .allowAnimatedContent], animations: swap)
        } else {
            swap()
        }
    }

    private func embed(_ child: UIViewController) {
        addChild(child)
        view.addSubview(child.view)
        child.view.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            child.view.leadingAnchor.constraint(equalTo: view.leadingAnchor), child.view.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            child.view.topAnchor.constraint(equalTo: view.topAnchor), child.view.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
        child.didMove(toParent: self)
    }

    private func showError(_ error: Error) {
        let container = UIViewController()
        container.view.backgroundColor = AppTheme.background
        let label = UILabel()
        label.text = "Unable to load your workouts.\n\n\(error.localizedDescription)"
        label.textColor = AppTheme.primaryText
        label.font = .preferredFont(forTextStyle: .body)
        label.numberOfLines = 0
        label.textAlignment = .center
        container.view.addSubview(label)
        label.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            label.centerYAnchor.constraint(equalTo: container.view.centerYAnchor),
            label.leadingAnchor.constraint(equalTo: container.view.leadingAnchor, constant: 32),
            label.trailingAnchor.constraint(equalTo: container.view.trailingAnchor, constant: -32)
        ])
        install(child: container)
    }
}
