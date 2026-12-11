#if os(iOS)
import SwiftUI
import UIKit

/// The icons a person can give the app, the default first. Each but the default has an icon named
/// `AppIcon-<number>` in `ASSETCATALOG_COMPILER_ALTERNATE_APPICON_NAMES`; the numbers are the artwork's.
enum AppIcon: Int, CaseIterable, Identifiable {
    case translation = 2
    case blank = 1
    case lines = 3
    case blue = 4
    case dot = 5
    case midnight = 6
    case green = 7
    case letter = 8
    case accent = 9
    case flip = 12
    case glass = 13

    @MainActor
    static var current: AppIcon {
        let name = UIApplication.shared.alternateIconName
        return Self.allCases.first { $0.alternateIconName == name } ?? .translation
    }

    var id: Self {
        self
    }

    /// Nil is the app's own icon.
    var alternateIconName: String? {
        self == .translation ? nil : "AppIcon-\(self.paddedNumber)"
    }

    var preview: Image {
        SettingsKitImages(name: "appIcon\(self.paddedNumber)").swiftUIImage
    }

    var title: String {
        switch self {
        case .translation:
            SettingsKitStrings.Appearance.AppIcon.translation
        case .blank:
            SettingsKitStrings.Appearance.AppIcon.blank
        case .lines:
            SettingsKitStrings.Appearance.AppIcon.lines
        case .blue:
            SettingsKitStrings.Appearance.AppIcon.blue
        case .dot:
            SettingsKitStrings.Appearance.AppIcon.dot
        case .midnight:
            SettingsKitStrings.Appearance.AppIcon.midnight
        case .green:
            SettingsKitStrings.Appearance.AppIcon.green
        case .letter:
            SettingsKitStrings.Appearance.AppIcon.letter
        case .accent:
            SettingsKitStrings.Appearance.AppIcon.accent
        case .flip:
            SettingsKitStrings.Appearance.AppIcon.flip
        case .glass:
            SettingsKitStrings.Appearance.AppIcon.glass
        }
    }

    var detail: String {
        switch self {
        case .translation:
            SettingsKitStrings.Appearance.AppIcon.Translation.detail
        case .blank:
            SettingsKitStrings.Appearance.AppIcon.Blank.detail
        case .lines:
            SettingsKitStrings.Appearance.AppIcon.Lines.detail
        case .blue:
            SettingsKitStrings.Appearance.AppIcon.Blue.detail
        case .dot:
            SettingsKitStrings.Appearance.AppIcon.Dot.detail
        case .midnight:
            SettingsKitStrings.Appearance.AppIcon.Midnight.detail
        case .green:
            SettingsKitStrings.Appearance.AppIcon.Green.detail
        case .letter:
            SettingsKitStrings.Appearance.AppIcon.Letter.detail
        case .accent:
            SettingsKitStrings.Appearance.AppIcon.Accent.detail
        case .flip:
            SettingsKitStrings.Appearance.AppIcon.Flip.detail
        case .glass:
            SettingsKitStrings.Appearance.AppIcon.Glass.detail
        }
    }

    private var paddedNumber: String {
        self.rawValue < 10 ? "0\(self.rawValue)" : "\(self.rawValue)"
    }

}
#endif
