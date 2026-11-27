//
//  AppTheme.swift
//  LiftDays
//
//  Every color is dynamic, so the app follows the system Light/Dark setting.
//

import UIKit

enum AppTheme {
    static let background = UIColor.dynamic(light: 0xF2F2F6, dark: 0x111111)
    static let surface = UIColor.dynamic(light: 0xFFFFFF, dark: 0x1C1C1E)
    static let surfaceSecondary = UIColor.dynamic(light: 0xE6E6EB, dark: 0x2C2C2E)
    /// Tint for icons, links and accent text. Darker olive in light mode for contrast.
    static let accent = UIColor.dynamic(light: 0x5A7800, dark: 0xC7F000)
    /// Fill for primary buttons (always paired with `onAccent` text).
    static let accentFill = UIColor.dynamic(light: 0xC2EB00, dark: 0xC7F000)
    static let onAccent = UIColor(hex: 0x111111)
    static let primaryText = UIColor.dynamic(light: 0x111111, dark: 0xFFFFFF)
    static let secondaryText = UIColor.dynamic(light: 0x6B6B70, dark: 0xA1A1A1)
    static let divider = UIColor.dynamic(light: 0xD8D8DD, dark: 0x303033)

    // Splash
    static let splashTop = UIColor.dynamic(light: 0xF7F8F2, dark: 0x0B0B0B)
    static let splashBottom = UIColor.dynamic(light: 0xE9F2CC, dark: 0x161A0F)
    static let splashGlow = UIColor { $0.userInterfaceStyle == .dark ? UIColor(hex: 0xC7F000, alpha: 0.16) : UIColor(hex: 0x7FA000, alpha: 0.12) }
    static let splashTexture = UIColor { $0.userInterfaceStyle == .dark ? UIColor(white: 1, alpha: 0.035) : UIColor(white: 0, alpha: 0.04) }
    static let splashCard = UIColor { $0.userInterfaceStyle == .dark ? UIColor(hex: 0x1C1C1E, alpha: 0.6) : UIColor(white: 1, alpha: 0.6) }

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
