public import SwiftUI

extension View {

    /// On iPad and Mac, holds the view to the readable width, centred in the space it's given, and places it in that
    /// column by `alignment`. iPhone keeps the full width, in landscape too, so its look never changes.
    public func readableWidth(alignment: HorizontalAlignment = .center) -> some View {
        self.modifier(ReadableWidthModifier(alignment: Alignment(horizontal: alignment, vertical: .center)))
    }

    /// On iPad and Mac, insets a scroll view's content to the readable width, centred, while the scroll view itself stays
    /// full width (it still scrolls from the edges). Zero on iPhone.
    public func readableContentMargins() -> some View {
        self.modifier(ReadableContentMarginsModifier())
    }

}

/// An iPad or a Mac window can be far wider than text reads well.
@MainActor
private var isWide: Bool {
    #if os(iOS)
    UIDevice.current.userInterfaceIdiom == .pad
    #else
    true
    #endif
}

/// UIKit's `readableContentGuide` width on iPad at the default text size; it grows with Dynamic Type as UIKit's does.
private let defaultReadableWidth: CGFloat = 672

private struct ReadableWidthModifier: ViewModifier {

    let alignment: Alignment

    @ScaledMetric(relativeTo: .body) private var readableWidth = defaultReadableWidth

    func body(content: Content) -> some View {
        if isWide {
            content
                .frame(maxWidth: self.readableWidth, alignment: self.alignment)
                .frame(maxWidth: .infinity)
        } else {
            content
        }
    }

}

private struct ReadableContentMarginsModifier: ViewModifier {

    @ScaledMetric(relativeTo: .body) private var readableWidth = defaultReadableWidth

    @State private var width: CGFloat = 0

    func body(content: Content) -> some View {
        if isWide {
            content
                .contentMargins(.horizontal, max(0, (self.width - self.readableWidth) / 2), for: .scrollContent)
                .onGeometryChange(for: CGFloat.self) { proxy in
                    proxy.size.width
                } action: { width in
                    self.width = width
                }
        } else {
            content
        }
    }

}
