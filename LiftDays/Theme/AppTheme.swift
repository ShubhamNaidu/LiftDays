//
//  AppTheme.swift
//  LiftDays
//
//  Every color is dynamic, so the app follows the system Light/Dark setting.
//

import UIKit

enum AppTheme {
    // "Midnight Neon": one look in both Light and Dark mode. The window is forced to
    // `.dark` (SceneDelegate) so system UI — alerts, keyboards, pickers — matches.
    static let background = UIColor(hex: 0x0B1020)        // deep navy
    static let surface = UIColor(hex: 0x161E36)           // cards / cells — clearly lifted
    static let surfaceSecondary = UIColor(hex: 0x212B4A)  // raised / disabled
    static let border = UIColor(hex: 0x2A3760)            // 1 pt outline on custom cards
    static let divider = UIColor(hex: 0x2A3760)
    /// Primary accent: icons, links, primary buttons.
    static let accent = UIColor(hex: 0xC7F000)            // neon lime
    static let accentFill = accent
    /// Secondary accent for supporting info (chart target, stats).
    static let accentSecondary = UIColor(hex: 0x3DE0FF)   // electric cyan
    static let onAccent = UIColor(hex: 0x0B1020)
    static let primaryText = UIColor(hex: 0xEEF2FF)
    static let secondaryText = UIColor(hex: 0x8E9AC0)

    // Splash
    static let splashTop = UIColor(hex: 0x0B1020)
    static let splashBottom = UIColor(hex: 0x121B38)
    static let splashGlow = UIColor(hex: 0xC7F000, alpha: 0.16)
    static let splashGlowSecondary = UIColor(hex: 0x3DE0FF, alpha: 0.10)
    static let splashTexture = UIColor(white: 1, alpha: 0.035)
    static let splashCard = UIColor(hex: 0x161E36, alpha: 0.7)

    /// Rounded card look shared by custom views.
    static func styleCard(_ view: UIView, cornerRadius: CGFloat = 16) {
        view.backgroundColor = surface
        view.layer.cornerRadius = cornerRadius
        view.layer.cornerCurve = .continuous
        view.layer.borderWidth = 1
        view.layer.borderColor = border.cgColor
    }

    static func primaryButtonConfiguration(title: String) -> UIButton.Configuration {
        var config = UIButton.Configuration.filled()
        config.title = title
        config.baseBackgroundColor = accentFill
        config.baseForegroundColor = onAccent
        config.cornerStyle = .large
        config.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer {
            var attributes = $0; attributes.font = .preferredFont(forTextStyle: .headline); return attributes
        }
        return config
    }
}
