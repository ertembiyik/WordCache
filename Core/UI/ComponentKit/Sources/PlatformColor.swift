#if os(macOS)
public import AppKit

/// The system's colour and image types, under one name on iOS and macOS.
public typealias PlatformColor = NSColor

public typealias PlatformImage = NSImage
#else
public import UIKit

/// The system's colour and image types, under one name on iOS and macOS.
public typealias PlatformColor = UIColor

public typealias PlatformImage = UIImage
#endif

#if canImport(UIKit)
extension UIColor {
    nonisolated public func mixed(with other: UIColor, amount: CGFloat) -> UIColor {
        var red: CGFloat = 0
        var green: CGFloat = 0
        var blue: CGFloat = 0
        var alpha: CGFloat = 0
        var otherRed: CGFloat = 0
        var otherGreen: CGFloat = 0
        var otherBlue: CGFloat = 0
        var otherAlpha: CGFloat = 0
        guard getRed(&red, green: &green, blue: &blue, alpha: &alpha),
              other.getRed(&otherRed, green: &otherGreen, blue: &otherBlue, alpha: &otherAlpha) else {
            return self
        }
        return UIColor(
            red: red + (otherRed - red) * amount,
            green: green + (otherGreen - green) * amount,
            blue: blue + (otherBlue - blue) * amount,
            alpha: alpha,
        )
    }
}
#endif
