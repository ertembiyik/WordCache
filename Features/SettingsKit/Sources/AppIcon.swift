#if os(iOS)
import SwiftUI
import UIKit

/// The icons a person can give the app, the default first. Each but the default has an icon named
/// `AppIcon-<number>` in `ASSETCATALOG_COMPILER_ALTERNATE_APPICON_NAMES`; the numbers are the artwork's.
enum AppIcon: Int, CaseIterable, Identifiable {
    case translation = 2
    case midnight = 6
    case flip = 12
    case blue = 4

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
        case .midnight:
            SettingsKitStrings.Appearance.AppIcon.midnight
        case .flip:
            SettingsKitStrings.Appearance.AppIcon.flip
        case .blue:
            SettingsKitStrings.Appearance.AppIcon.blue
        }
    }

    var detail: String {
        switch self {
        case .translation:
            SettingsKitStrings.Appearance.AppIcon.Translation.detail
        case .midnight:
            SettingsKitStrings.Appearance.AppIcon.Midnight.detail
        case .flip:
            SettingsKitStrings.Appearance.AppIcon.Flip.detail
        case .blue:
            SettingsKitStrings.Appearance.AppIcon.Blue.detail
        }
    }

    private var paddedNumber: String {
        self.rawValue < 10 ? "0\(self.rawValue)" : "\(self.rawValue)"
    }

}
#endif
