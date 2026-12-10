import WordModelKit
#if os(macOS)
import AppKit
#else
import UIKit
#endif

/// Forces the app light or dark, or hands the choice back to the system.
@MainActor
enum AppearanceOverride {

    static func apply(_ appearance: Appearance) {
        #if os(macOS)
        switch appearance {
        case .light:
            NSApp.appearance = NSAppearance(named: .aqua)
        case .dark:
            NSApp.appearance = NSAppearance(named: .darkAqua)
        case .system:
            NSApp.appearance = nil
        }
        #else
        let style: UIUserInterfaceStyle =
            switch appearance {
            case .light:
                .light
            case .dark:
                .dark
            case .system:
                .unspecified
            }
        // Set on the windows, not as a preferred colour scheme: that one doesn't restyle a sheet that's already open.
        for case let scene as UIWindowScene in UIApplication.shared.connectedScenes {
            for window in scene.windows {
                window.overrideUserInterfaceStyle = style
            }
        }
        #endif
    }

}
