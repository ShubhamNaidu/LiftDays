//
//  SplashViewController.swift
//  LiftDays
//
//  Animated in-app splash. Stays until the minimum display time has passed AND
//  `prepare` (Core Data loading) has run, then calls `onFinish`.
//

import UIKit

final class SplashViewController: UIViewController {
    static let tagline = "Show up. Lift. Log it."
    /// Long enough to read the thought of the day; the loader bar fills exactly once over this time.
    private static let minimumDuration: TimeInterval = 4

    private let prepare: () -> Void
    private let onFinish: () -> Void
    private let thought: String

    private let background = SplashBackgroundView()
    private let content = UIStackView()
    private let loader = DumbbellLoaderView()
    private let loaderCaption = UILabel()

    private var hasStarted = false
    private var minimumTimeElapsed = false
    private var isPrepared = false
    private var isFinishing = false

    init(thought: String = DailyThought.random(), prepare: @escaping () -> Void, onFinish: @escaping () -> Void) {
        self.thought = thought; self.prepare = prepare; self.onFinish = onFinish
        super.init(nibName: nil, bundle: nil)
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = AppTheme.splashTop
        buildLayout()
        view.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(skip)))
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        guard !hasStarted else { return }
        hasStarted = true
        background.startAnimating()
        loader.startAnimating(duration: Self.minimumDuration)
        animateEntrance()
        DispatchQueue.main.asyncAfter(deadline: .now() + Self.minimumDuration) { [weak self] in
            self?.minimumTimeElapsed = true
            self?.finishIfReady()
        }
        // Let the first animated frame render before doing the (synchronous) store load.
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            self.prepare()
            self.isPrepared = true
            self.finishIfReady()
        }
    }

    // MARK: Layout

    private func buildLayout() {
        let icon = UIImageView(image: UIImage(systemName: "dumbbell.fill"))
        icon.tintColor = AppTheme.accent
        icon.preferredSymbolConfiguration = .init(pointSize: 44, weight: .bold)

        let wordmark = UILabel()
        wordmark.text = "LiftDays"
        let base = UIFont.systemFont(ofSize: 34, weight: .bold)
        wordmark.font = base.fontDescriptor.withDesign(.rounded).map { UIFont(descriptor: $0, size: 34) } ?? base
        wordmark.textColor = AppTheme.primaryText

        let tagline = UILabel()
        tagline.text = Self.tagline
        tagline.font = UIFontMetrics(forTextStyle: .title3).scaledFont(for: .systemFont(ofSize: 20, weight: .semibold))
        tagline.adjustsFontForContentSizeCategory = true
        tagline.textColor = AppTheme.primaryText
        tagline.textAlignment = .center
        tagline.numberOfLines = 0

        content.addArrangedSubview(icon)
        content.addArrangedSubview(wordmark)
        content.addArrangedSubview(tagline)
        content.addArrangedSubview(makeThoughtCard())
        content.axis = .vertical
        content.alignment = .center
        content.spacing = 8
        content.setCustomSpacing(14, after: icon)
        content.setCustomSpacing(32, after: tagline)

        loaderCaption.text = "Warming up…"
        loaderCaption.font = .preferredFont(forTextStyle: .caption1)
        loaderCaption.textColor = AppTheme.secondaryText
        let loaderStack = UIStackView(arrangedSubviews: [loader, loaderCaption])
        loaderStack.axis = .vertical; loaderStack.alignment = .center; loaderStack.spacing = 10
        loaderStack.isAccessibilityElement = false
        loaderStack.accessibilityElementsHidden = true

        [background, content, loaderStack].forEach { view.addSubview($0); $0.translatesAutoresizingMaskIntoConstraints = false }
        NSLayoutConstraint.activate([
            background.topAnchor.constraint(equalTo: view.topAnchor), background.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            background.leadingAnchor.constraint(equalTo: view.leadingAnchor), background.trailingAnchor.constraint(equalTo: view.trailingAnchor),

            content.centerYAnchor.constraint(equalTo: view.safeAreaLayoutGuide.centerYAnchor, constant: -30),
            content.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 28),
            content.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -28),

            loaderStack.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            loaderStack.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -36)
        ])

        content.isAccessibilityElement = true
        content.accessibilityLabel = "LiftDays. \(Self.tagline). Thought of the day: \(thought)"
    }

    private func makeThoughtCard() -> UIView {
        let heading = UILabel()
        heading.attributedText = NSAttributedString(string: "THOUGHT OF THE DAY", attributes: [
            .kern: 1.6,
            .font: UIFont.systemFont(ofSize: 11, weight: .bold),
            .foregroundColor: AppTheme.accent
        ])
        let body = UILabel()
        body.text = "“\(thought)”"
        body.font = UIFontMetrics(forTextStyle: .callout).scaledFont(for: .italicSystemFont(ofSize: 16))
        body.adjustsFontForContentSizeCategory = true
        body.textColor = AppTheme.secondaryText
        body.textAlignment = .center
        body.numberOfLines = 3

        let stack = UIStackView(arrangedSubviews: [heading, body])
        stack.axis = .vertical; stack.alignment = .center; stack.spacing = 8
        let card = UIView()
        AppTheme.styleCard(card, cornerRadius: 18)
        card.backgroundColor = AppTheme.splashCard
        card.addSubview(stack)
        stack.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: card.topAnchor, constant: 16), stack.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -16),
            stack.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 20), stack.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -20),
            card.widthAnchor.constraint(lessThanOrEqualToConstant: 420)
        ])
        return card
    }

    // MARK: Animation & completion

    private func animateEntrance() {
        content.alpha = 0
        let reduceMotion = UIAccessibility.isReduceMotionEnabled
        if !reduceMotion { content.transform = CGAffineTransform(translationX: 0, y: 12) }
        UIView.animate(withDuration: 0.6, delay: 0.05, options: .curveEaseOut) {
            self.content.alpha = 1
            self.content.transform = .identity
        }
    }

    @objc private func skip() {
        guard isPrepared else { return }
        minimumTimeElapsed = true
        finishIfReady()
    }

    private func finishIfReady() {
        guard minimumTimeElapsed, isPrepared, !isFinishing else { return }
        isFinishing = true
        UIView.animate(withDuration: 0.2) { self.loaderCaption.alpha = 0 }
        loader.finish { [weak self] in self?.onFinish() }
    }
}

#Preview("Splash – Thought of the Day") {
    SplashViewController(prepare: {}, onFinish: {})
}
