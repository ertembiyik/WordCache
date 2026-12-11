#if canImport(UIKit)
import UIKit
#endif

/// Taps the person feels on iPhone; a Mac has nothing to tap with, so these do nothing there.
@MainActor
public enum Haptics {

    public enum Impact {
        case light
        case medium
    }

    public static func selection() {
        #if canImport(UIKit)
        UISelectionFeedbackGenerator().selectionChanged()
        #endif
    }

    public static func impact(_ impact: Impact = .medium) {
        #if canImport(UIKit)
        UIImpactFeedbackGenerator(style: impact == .light ? .light : .medium).impactOccurred()
        #endif
    }

    public static func success() {
        #if canImport(UIKit)
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        #endif
    }

    public static func warning() {
        #if canImport(UIKit)
        UINotificationFeedbackGenerator().notificationOccurred(.warning)
        #endif
    }

    public static func error() {
        #if canImport(UIKit)
        UINotificationFeedbackGenerator().notificationOccurred(.error)
        #endif
    }

}
