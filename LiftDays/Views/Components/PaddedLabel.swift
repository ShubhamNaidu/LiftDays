//
//  PaddedLabel.swift
//  LiftDays
//
//  UILabel with small horizontal text insets (used for tags).
//

import UIKit

final class PaddedLabel: UILabel {
    /// Horizontal padding on each side; included in the intrinsic size so text isn't truncated.
    var horizontalPadding: CGFloat = 2 { didSet { invalidateIntrinsicContentSize() } }

    override func drawText(in rect: CGRect) { super.drawText(in: rect.insetBy(dx: horizontalPadding, dy: 0)) }

    override var intrinsicContentSize: CGSize {
        let size = super.intrinsicContentSize
        return CGSize(width: size.width + horizontalPadding * 2, height: size.height)
    }
}
