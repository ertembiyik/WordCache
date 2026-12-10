import SwiftUI
import UIKit

/// The icons a person can give the app, by the number of their artwork. Each but the default has an icon named
/// `AppIcon-<number>` in `ASSETCATALOG_COMPILER_ALTERNATE_APPICON_NAMES`.
struct AppIcon: Identifiable, Hashable {

    /// The app's own icon.
    static let standard = AppIcon(number: 2)

    /// The default first, then the rest in order. The numbers are the artwork's, and have gaps.
    static let all = [Self.standard] + [1, 3, 4, 5, 6, 7, 8, 9, 12, 13].map(AppIcon.init)

    @MainActor
    static var current: AppIcon {
        let name = UIApplication.shared.alternateIconName
        return Self.all.first { $0.alternateIconName == name } ?? Self.standard
    }

    let number: Int

    var id: Int {
        self.number
    }

    /// Nil is the app's own icon.
    var alternateIconName: String? {
        self == Self.standard ? nil : "AppIcon-\(self.paddedNumber)"
    }

    var preview: Image {
        SettingsKitImages(name: "appIcon\(self.paddedNumber)").swiftUIImage
    }

    private var paddedNumber: String {
        self.number < 10 ? "0\(self.number)" : "\(self.number)"
    }

}
