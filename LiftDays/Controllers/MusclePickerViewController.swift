//
//  MusclePickerViewController.swift
//  LiftDays
//
//  Sheet asking what the user trained (muscle groups + cardio). Ones already on the day are disabled.
//

import UIKit

final class MusclePickerViewController: UIViewController, UICollectionViewDataSource, UICollectionViewDelegate, UIAdaptivePresentationControllerDelegate {
    private let alreadyAdded: Set<Muscle>
    private let onPick: (Muscle) -> Void
    private let onCancel: () -> Void
    private var collectionView: UICollectionView!

    init(alreadyAdded: Set<Muscle>, onPick: @escaping (Muscle) -> Void, onCancel: @escaping () -> Void = {}) {
        self.alreadyAdded = alreadyAdded; self.onPick = onPick; self.onCancel = onCancel
        super.init(nibName: nil, bundle: nil)
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    /// Wraps the picker in a navigation controller configured as a medium/large sheet.
    func embeddedInSheet() -> UINavigationController {
        let navigation = UINavigationController(rootViewController: self)
        navigation.presentationController?.delegate = self
        if let sheet = navigation.sheetPresentationController {
            sheet.detents = [.medium(), .large()]
            sheet.prefersGrabberVisible = true
        }
        return navigation
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = AppTheme.background
        title = "What did you train?"
        navigationItem.leftBarButtonItem = UIBarButtonItem(systemItem: .cancel, primaryAction: UIAction { [weak self] _ in
            self?.dismiss(animated: true) { self?.onCancel() }
        })

        let item = NSCollectionLayoutItem(layoutSize: .init(widthDimension: .fractionalWidth(1.0 / 3.0), heightDimension: .fractionalHeight(1)))
        item.contentInsets = .init(top: 5, leading: 5, bottom: 5, trailing: 5)
        let group = NSCollectionLayoutGroup.horizontal(layoutSize: .init(widthDimension: .fractionalWidth(1), heightDimension: .absolute(104)), subitems: [item])
        let section = NSCollectionLayoutSection(group: group)
        section.contentInsets = .init(top: 8, leading: 11, bottom: 16, trailing: 11)
        collectionView = UICollectionView(frame: .zero, collectionViewLayout: UICollectionViewCompositionalLayout(section: section))
        collectionView.backgroundColor = .clear
        collectionView.dataSource = self; collectionView.delegate = self
        collectionView.register(MuscleTileCell.self, forCellWithReuseIdentifier: "muscle")
        view.addSubview(collectionView)
        collectionView.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            collectionView.topAnchor.constraint(equalTo: view.topAnchor), collectionView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            collectionView.leadingAnchor.constraint(equalTo: view.leadingAnchor), collectionView.trailingAnchor.constraint(equalTo: view.trailingAnchor)
        ])
    }

    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int { Muscle.allCases.count }

    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let cell = collectionView.dequeueReusableCell(withReuseIdentifier: "muscle", for: indexPath) as! MuscleTileCell
        let muscle = Muscle.allCases[indexPath.item]
        cell.configure(muscle: muscle, isAdded: alreadyAdded.contains(muscle))
        return cell
    }

    func collectionView(_ collectionView: UICollectionView, shouldSelectItemAt indexPath: IndexPath) -> Bool {
        !alreadyAdded.contains(Muscle.allCases[indexPath.item])
    }

    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        let muscle = Muscle.allCases[indexPath.item]
        UISelectionFeedbackGenerator().selectionChanged()
        dismiss(animated: true) { [onPick] in onPick(muscle) }
    }

    func presentationControllerDidDismiss(_ presentationController: UIPresentationController) { onCancel() }
}
