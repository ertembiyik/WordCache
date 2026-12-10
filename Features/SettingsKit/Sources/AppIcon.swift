import SwiftUI
import UIKit

/// The icons a person can give the app. Names must match `ASSETCATALOG_COMPILER_ALTERNATE_APPICON_NAMES`.
enum AppIcon: CaseIterable, Identifiable {
    case sleeve
    case drawer
    case speech

    @MainActor
    static var current: AppIcon {
        let name = UIApplication.shared.alternateIconName
        return Self.allCases.first { $0.alternateIconName == name } ?? .sleeve
    }

    var id: Self {
        self
    }

    /// Nil is the app's own icon.
    var alternateIconName: String? {
        switch self {
        case .sleeve:
            nil
        case .drawer:
            "AppIcon-Drawer"
        case .speech:
            "AppIcon-Speech"
        }
    }

    var title: String {
        switch self {
        case .sleeve:
            SettingsKitStrings.AppIcon.sleeve
        case .drawer:
            SettingsKitStrings.AppIcon.drawer
        case .speech:
            SettingsKitStrings.AppIcon.speech
        }
    }

    var preview: Image {
        switch self {
        case .sleeve:
            SettingsKitAsset.appIconSleeve.swiftUIImage
        case .drawer:
            SettingsKitAsset.appIconDrawer.swiftUIImage
        case .speech:
            SettingsKitAsset.appIconSpeech.swiftUIImage
        }
    }

}
