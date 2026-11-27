//
//  CelebrationViewController.swift
//  LiftDays
//
//  A square card that pops in over a dimmed background with a confetti burst,
//  a counting-up number and a single dismiss button. Used for the calorie result
//  and the "workout finished" appreciation.
//

import UIKit


final class CelebrationViewController: UIViewController {
    private let celebration: Celebration
    private let onDone: () -> Void

    private let dimming = UIView()
    private let card = UIView()
    private let valueLabel = UILabel()
    private var countLink: CADisplayLink?
    private var countStart: CFTimeInterval = 0
    private let countDuration: CFTimeInterval = 1.0
    private var hasAnimated = false

    init(_ celebration: Celebration, onDone: @escaping () -> Void = {}) {
        self.celebration = celebration; self.onDone = onDone
        super.init(nibName: nil, bundle: nil)
        modalPresentationStyle = .overFullScreen
        modalTransitionStyle = .crossDissolve
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .clear
        dimming.backgroundColor = UIColor.black.withAlphaComponent(0.45)
        view.addSubview(dimming)
        dimming.translatesAutoresizingMaskIntoConstraints = false
        buildCard()
        NSLayoutConstraint.activate([
            dimming.topAnchor.constraint(equalTo: view.topAnchor), dimming.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            dimming.leadingAnchor.constraint(equalTo: view.leadingAnchor), dimming.trailingAnchor.constraint(equalTo: view.trailingAnchor)
        ])
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        guard !hasAnimated else { return }
        hasAnimated = true
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        let reduceMotion = UIAccessibility.isReduceMotionEnabled
        if reduceMotion {
            card.alpha = 1; card.transform = .identity
            valueLabel.text = celebration.value.map(String.init)
        } else {
            UIView.animate(withDuration: 0.55, delay: 0, usingSpringWithDamping: 0.62, initialSpringVelocity: 0.8) {
                self.card.alpha = 1
                self.card.transform = .identity
            }
            startCounting()
            burstConfetti()
        }
        UIAccessibility.post(notification: .screenChanged, argument: card)
    }

    // MARK: Card

    private func buildCard() {
        card.backgroundColor = AppTheme.surface
        card.layer.cornerRadius = 28
        card.layer.cornerCurve = .continuous
        card.layer.shadowColor = UIColor.black.cgColor
        card.layer.shadowOpacity = 0.25
        card.layer.shadowRadius = 24
        card.layer.shadowOffset = CGSize(width: 0, height: 10)
        card.alpha = 0
        card.transform = CGAffineTransform(scaleX: 0.8, y: 0.8)

        let badge = UIView()
        badge.backgroundColor = celebration.tint.withAlphaComponent(0.16)
        badge.layer.cornerRadius = 32
        let icon = UIImageView(image: UIImage(systemName: celebration.symbol))
        icon.tintColor = celebration.tint
        icon.preferredSymbolConfiguration = .init(pointSize: 28, weight: .bold)
        badge.addSubview(icon)
        icon.translatesAutoresizingMaskIntoConstraints = false

        let headline = label(celebration.headline, font: .preferredFont(forTextStyle: .headline), color: AppTheme.secondaryText)

        valueLabel.text = celebration.value == nil ? nil : "0"
        valueLabel.font = .monospacedDigitSystemFont(ofSize: 54, weight: .heavy)
        valueLabel.textColor = AppTheme.primaryText
        let unit = label(celebration.unit ?? "", font: .systemFont(ofSize: 20, weight: .semibold), color: celebration.tint)
        let valueRow = UIStackView(arrangedSubviews: [valueLabel, unit])
        valueRow.alignment = .firstBaseline; valueRow.spacing = 6
        valueRow.isHidden = celebration.value == nil

        let message = label(celebration.message, font: .preferredFont(forTextStyle: .title3).bold, color: AppTheme.primaryText)
        let detail = label(celebration.detail ?? "", font: .preferredFont(forTextStyle: .subheadline), color: AppTheme.secondaryText)
        detail.isHidden = celebration.detail == nil

        let button = UIButton(configuration: AppTheme.primaryButtonConfiguration(title: celebration.buttonTitle))
        button.addAction(UIAction { [weak self] _ in self?.close() }, for: .touchUpInside)

        let stack = UIStackView(arrangedSubviews: [badge, headline, valueRow, message, detail, button])
        stack.axis = .vertical; stack.alignment = .center; stack.spacing = 8
        stack.setCustomSpacing(14, after: badge)
        stack.setCustomSpacing(20, after: detail)
        card.addSubview(stack)
        view.addSubview(card)
        [card, stack].forEach { $0.translatesAutoresizingMaskIntoConstraints = false }

        let square = card.heightAnchor.constraint(equalTo: card.widthAnchor)
        square.priority = .defaultHigh // grows taller for large Dynamic Type instead of clipping
        let preferredWidth = card.widthAnchor.constraint(equalToConstant: 330)
        preferredWidth.priority = .defaultHigh
        NSLayoutConstraint.activate([
            badge.widthAnchor.constraint(equalToConstant: 64), badge.heightAnchor.constraint(equalToConstant: 64),
            icon.centerXAnchor.constraint(equalTo: badge.centerXAnchor), icon.centerYAnchor.constraint(equalTo: badge.centerYAnchor),
            card.centerXAnchor.constraint(equalTo: view.centerXAnchor), card.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            card.leadingAnchor.constraint(greaterThanOrEqualTo: view.leadingAnchor, constant: 32),
            preferredWidth, square,
            card.heightAnchor.constraint(greaterThanOrEqualTo: stack.heightAnchor, constant: 48),
            stack.centerYAnchor.constraint(equalTo: card.centerYAnchor),
            stack.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 24), stack.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -24),
            button.widthAnchor.constraint(equalTo: stack.widthAnchor), button.heightAnchor.constraint(equalToConstant: 50)
        ])

        card.accessibilityElements = [headline, valueRow, message, detail, button]
        valueRow.isAccessibilityElement = true
        valueRow.accessibilityLabel = celebration.value.map { "\($0) \(celebration.unit ?? "")" }
    }

    private func label(_ text: String, font: UIFont, color: UIColor) -> UILabel {
        let label = UILabel()
        label.text = text; label.font = font; label.textColor = color
        label.textAlignment = .center; label.numberOfLines = 0
        label.adjustsFontForContentSizeCategory = true
        return label
    }

    private func close() {
        countLink?.invalidate()
        dismiss(animated: true) { [onDone] in onDone() }
    }

    // MARK: Count-up

    private func startCounting() {
        guard celebration.value != nil else { return }
        countStart = CACurrentMediaTime()
        let link = CADisplayLink(target: self, selector: #selector(stepCount))
        link.add(to: .main, forMode: .common)
        countLink = link
    }

    @objc private func stepCount() {
        guard let target = celebration.value else { return }
        let progress = min(1, (CACurrentMediaTime() - countStart) / countDuration)
        let eased = 1 - pow(1 - progress, 3) // ease-out cubic
        valueLabel.text = "\(Int((Double(target) * eased).rounded()))"
        if progress >= 1 { countLink?.invalidate(); countLink = nil }
    }

    // MARK: Confetti

    private func burstConfetti() {
        let emitter = CAEmitterLayer()
        emitter.emitterPosition = CGPoint(x: view.bounds.midX, y: -10)
        emitter.emitterShape = .line
        emitter.emitterSize = CGSize(width: view.bounds.width, height: 1)
        let colors: [UIColor] = [AppTheme.accentFill, celebration.tint, .systemOrange, .systemPink, .systemTeal, .white]
        emitter.emitterCells = colors.flatMap { color in
            [confettiCell(color: color, image: Self.piece(size: CGSize(width: 8, height: 14), round: false)),
             confettiCell(color: color, image: Self.piece(size: CGSize(width: 8, height: 8), round: true))]
        }
        view.layer.insertSublayer(emitter, above: dimming.layer)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { emitter.birthRate = 0 }
        DispatchQueue.main.asyncAfter(deadline: .now() + 5) { emitter.removeFromSuperlayer() }
    }

    private func confettiCell(color: UIColor, image: CGImage?) -> CAEmitterCell {
        let cell = CAEmitterCell()
        cell.contents = image
        cell.color = color.resolvedColor(with: traitCollection).cgColor
        cell.birthRate = 9
        cell.lifetime = 5
        cell.velocity = 260
        cell.velocityRange = 120
        cell.yAcceleration = 220
        cell.emissionLongitude = .pi
        cell.emissionRange = .pi / 5
        cell.spin = 4
        cell.spinRange = 8
        cell.scale = 0.9
        cell.scaleRange = 0.4
        cell.alphaSpeed = -0.15
        return cell
    }

    private static func piece(size: CGSize, round: Bool) -> CGImage? {
        UIGraphicsImageRenderer(size: size).image { _ in
            UIColor.white.setFill()
            (round ? UIBezierPath(ovalIn: CGRect(origin: .zero, size: size)) : UIBezierPath(rect: CGRect(origin: .zero, size: size))).fill()
        }.cgImage
    }
}
