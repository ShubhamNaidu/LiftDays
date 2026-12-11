//
//  DumbbellLoaderView.swift
//  LiftDays
//
//  A dumbbell that "reps" up and down while its bar fills with the accent color.
//

import UIKit

final class DumbbellLoaderView: UIView {
    private let liftLayer = CALayer()          // moved up/down as one piece
    private let track = CAShapeLayer()         // empty bar
    private let fill = CAShapeLayer()          // progress along the bar
    private let plates: [CAShapeLayer] = (0..<4).map { _ in CAShapeLayer() } // inner L, outer L, inner R, outer R
    private let collars: [CAShapeLayer] = (0..<2).map { _ in CAShapeLayer() }

    private let repDuration: CFTimeInterval = 0.8
    private let barThickness: CGFloat = 6

    override var intrinsicContentSize: CGSize { CGSize(width: 150, height: 52) }

    override init(frame: CGRect) {
        super.init(frame: frame)
        isAccessibilityElement = false
        layer.addSublayer(liftLayer)
        [track, fill].forEach { bar in
            bar.lineWidth = barThickness
            bar.lineCap = .round
            bar.fillColor = nil
            liftLayer.addSublayer(bar)
        }
        fill.strokeEnd = 0
        (collars + plates).forEach(liftLayer.addSublayer)
        applyColors()
        registerForTraitChanges([UITraitUserInterfaceStyle.self]) { (view: DumbbellLoaderView, _) in view.applyColors() }
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    private func applyColors() {
        let traits = traitCollection
        track.strokeColor = AppTheme.divider.resolvedColor(with: traits).cgColor
        fill.strokeColor = AppTheme.accent.resolvedColor(with: traits).cgColor
        let plate = AppTheme.primaryText.resolvedColor(with: traits)
        plates.enumerated().forEach { index, layer in
            layer.fillColor = (index % 2 == 0 ? plate : plate.withAlphaComponent(0.75)).cgColor
        }
        collars.forEach { $0.fillColor = AppTheme.accent.resolvedColor(with: traits).cgColor }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        CATransaction.begin(); CATransaction.setDisableActions(true)
        liftLayer.frame = bounds
        let midY = bounds.midY
        let inset: CGFloat = 4
        let innerPlate = CGSize(width: 11, height: 40)
        let outerPlate = CGSize(width: 8, height: 28)
        let collar = CGSize(width: 5, height: 14)

        // Left side, from the outside in.
        let leftOuterX = bounds.minX + inset
        let leftInnerX = leftOuterX + outerPlate.width + 2
        let leftCollarX = leftInnerX + innerPlate.width + 2
        // Right side mirrors it.
        let rightOuterX = bounds.maxX - inset - outerPlate.width
        let rightInnerX = rightOuterX - 2 - innerPlate.width
        let rightCollarX = rightInnerX - 2 - collar.width

        func place(_ layer: CAShapeLayer, x: CGFloat, size: CGSize, radius: CGFloat) {
            layer.frame = CGRect(x: x, y: midY - size.height / 2, width: size.width, height: size.height)
            layer.path = UIBezierPath(roundedRect: layer.bounds, cornerRadius: radius).cgPath
        }
        place(plates[0], x: leftInnerX, size: innerPlate, radius: 3)
        place(plates[1], x: leftOuterX, size: outerPlate, radius: 2.5)
        place(plates[2], x: rightInnerX, size: innerPlate, radius: 3)
        place(plates[3], x: rightOuterX, size: outerPlate, radius: 2.5)
        place(collars[0], x: leftCollarX, size: collar, radius: 1.5)
        place(collars[1], x: rightCollarX, size: collar, radius: 1.5)

        let bar = UIBezierPath()
        bar.move(to: CGPoint(x: leftCollarX + collar.width + barThickness / 2, y: midY))
        bar.addLine(to: CGPoint(x: rightCollarX - barThickness / 2, y: midY))
        track.path = bar.cgPath
        fill.path = bar.cgPath
        CATransaction.commit()
    }

    /// Fills the bar exactly once over `duration`; the lift/pulse loop until `finish`.
    func startAnimating(duration: CFTimeInterval) {
        fill.strokeEnd = 1 // final state; stays full if loading runs longer than `duration`
        let fillAnimation = CABasicAnimation(keyPath: "strokeEnd")
        fillAnimation.fromValue = 0
        fillAnimation.toValue = 1
        fillAnimation.duration = duration
        fillAnimation.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        fill.add(fillAnimation, forKey: "fill")

        guard !UIAccessibility.isReduceMotionEnabled else { return }
        let lift = CABasicAnimation(keyPath: "transform.translation.y")
        lift.fromValue = 0
        lift.toValue = -6
        lift.duration = repDuration
        lift.autoreverses = true
        lift.repeatCount = .infinity
        lift.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        liftLayer.add(lift, forKey: "lift")

        let pulse = CABasicAnimation(keyPath: "transform.scale")
        pulse.fromValue = 1
        pulse.toValue = 1.07
        pulse.duration = repDuration
        pulse.autoreverses = true
        pulse.repeatCount = .infinity
        pulse.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        plates.forEach { $0.add(pulse, forKey: "pulse") }
    }

    /// Snaps the bar full, then scales up and fades out.
    func finish(completion: @escaping () -> Void) {
        let current = fill.presentation()?.strokeEnd ?? fill.strokeEnd
        fill.removeAnimation(forKey: "fill")
        let complete = CABasicAnimation(keyPath: "strokeEnd")
        complete.fromValue = current
        complete.toValue = 1
        complete.duration = 0.2
        fill.strokeEnd = 1
        fill.add(complete, forKey: "complete")
        UIView.animate(withDuration: 0.25, delay: 0.15, options: .curveEaseIn, animations: {
            self.transform = CGAffineTransform(scaleX: 1.12, y: 1.12)
            self.alpha = 0
        }, completion: { _ in completion() })
    }
}

#Preview(){
DumbbellLoaderView()
}
