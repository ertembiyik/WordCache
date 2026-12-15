#if os(macOS)
import AppKit
#else
import UIKit
#endif

/// Measures text in the bold rounded system font, which SwiftUI draws but can't measure.
enum RoundedBoldText {

    static func width(of text: String, size: CGFloat) -> CGFloat {
        #if os(macOS)
        let font = NSFont.systemFont(ofSize: size, weight: .bold)
        let rounded = font.fontDescriptor.withDesign(.rounded).flatMap { NSFont(descriptor: $0, size: size) } ?? font
        #else
        let rounded = Self.font(size: size)
        #endif
        return (text as NSString).size(withAttributes: [.font: rounded]).width
    }

    #if os(iOS)
    static func font(size: CGFloat) -> UIFont {
        let font = UIFont.systemFont(ofSize: size, weight: .bold)
        return font.fontDescriptor.withDesign(.rounded).map { UIFont(descriptor: $0, size: size) } ?? font
    }
    #endif
}
