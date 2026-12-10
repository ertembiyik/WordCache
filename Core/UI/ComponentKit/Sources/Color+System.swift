public import SwiftUI

/// UIKit's semantic colours, and the AppKit colours that do the same job in a Mac window.
extension Color {

    public static var systemBackground: Color {
        #if os(macOS)
        Color(nsColor: .windowBackgroundColor)
        #else
        Color(uiColor: .systemBackground)
        #endif
    }

    public static var secondarySystemGroupedBackground: Color {
        #if os(macOS)
        Color(nsColor: .controlBackgroundColor)
        #else
        Color(uiColor: .secondarySystemGroupedBackground)
        #endif
    }

    public static var secondarySystemFill: Color {
        #if os(macOS)
        Color(nsColor: .secondarySystemFill)
        #else
        Color(uiColor: .secondarySystemFill)
        #endif
    }

    public static var tertiarySystemFill: Color {
        #if os(macOS)
        Color(nsColor: .tertiarySystemFill)
        #else
        Color(uiColor: .tertiarySystemFill)
        #endif
    }

}
