//
//  SplashBackgroundView.swift
//  LiftDays
//
//  Gradient + drifting lime glows + faint barbell-knurling texture. Adapts to Light/Dark.
//

import UIKit

final class SplashBackgroundView: UIView {
    private let gradient = CAGradientLayer()
    private let texture = CAShapeLayer()
    private let topGlow = CAGradientLayer()
    private let bottomGlow = CAGradientLayer()

    override init(frame: CGRect) {
        super.init(frame: frame)
        isUserInteractionEnabled = false
        gradient.startPoint = CGPoint(x: 0.5, y: 0)
        gradient.endPoint = CGPoint(x: 0.5, y: 1)
        [topGlow, bottomGlow].forEach { glow in
            glow.type = .radial
            glow.startPoint = CGPoint(x: 0.5, y: 0.5)
            glow.endPoint = CGPoint(x: 1, y: 1)
        }
        texture.lineWidth = 1
        texture.fillColor = nil
        [gradient, topGlow, bottomGlow, texture].forEach(layer.addSublayer)
        applyColors()
        registerForTraitChanges([UITraitUserInterfaceStyle.self]) { (view: SplashBackgroundView, _) in view.applyColors() }
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    /// CGColors don't follow trait changes, so resolve them explicitly.
    private func applyColors() {
        let traits = traitCollection
        gradient.colors = [AppTheme.splashTop, AppTheme.splashBottom].map { $0.resolvedColor(with: traits).cgColor }
        // Lime glow top-right, cyan glow bottom-left.
        func radial(_ color: UIColor) -> [CGColor] {
            let resolved = color.resolvedColor(with: traits)
            return [resolved.cgColor, resolved.withAlphaComponent(0).cgColor]
        }
        topGlow.colors = radial(AppTheme.splashGlow)
        bottomGlow.colors = radial(AppTheme.splashGlowSecondary)
        texture.strokeColor = AppTheme.splashTexture.resolvedColor(with: traits).cgColor
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        CATransaction.begin(); CATransaction.setDisableActions(true)
        gradient.frame = bounds
        texture.frame = bounds
        let size = max(bounds.width, bounds.height) * 0.9
        topGlow.bounds = CGRect(x: 0, y: 0, width: size, height: size)
        bottomGlow.bounds = topGlow.bounds
        topGlow.position = CGPoint(x: bounds.maxX - size * 0.15, y: bounds.minY + size * 0.12)
        bottomGlow.position = CGPoint(x: bounds.minX + size * 0.1, y: bounds.maxY - size * 0.1)
        texture.path = knurlingPath(in: bounds)
        CATransaction.commit()
    }

    private func knurlingPath(in rect: CGRect) -> CGPath {
        let path = UIBezierPath()
        let spacing: CGFloat = 14
        var x = -rect.height
        while x < rect.width {
            path.move(to: CGPoint(x: x, y: rect.maxY))
            path.addLine(to: CGPoint(x: x + rect.height, y: rect.minY))
            x += spacing
        }
        return path.cgPath
    }

    func startAnimating() {
        guard !UIAccessibility.isReduceMotionEnabled else { return }
        drift(topGlow, by: CGSize(width: -40, height: 50), duration: 12)
        drift(bottomGlow, by: CGSize(width: 50, height: -40), duration: 14)
    }

    private func drift(_ layer: CALayer, by offset: CGSize, duration: CFTimeInterval) {
        let animation = CABasicAnimation(keyPath: "transform")
        animation.toValue = CATransform3DConcat(CATransform3DMakeScale(1.15, 1.15, 1), CATransform3DMakeTranslation(offset.width, offset.height, 0))
        animation.duration = duration
        animation.autoreverses = true
        animation.repeatCount = .infinity
        animation.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        layer.add(animation, forKey: "drift")
    }
}
