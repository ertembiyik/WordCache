public import SwiftUI

extension View {

    public func largeToolbarTitle() -> some View {
        self.font(.title.bold())
            .foregroundStyle(.primary)
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .fixedSize()
    }

    /// A small centred title in the navigation bar on iOS; a Mac window's title is always in its toolbar.
    public func inlineNavigationTitle() -> some View {
        #if os(iOS)
        self.navigationBarTitleDisplayMode(.inline)
        #else
        self
        #endif
    }

}

extension ToolbarItemPlacement {

    /// The bar's leading edge on iOS; beside the window's title on a Mac.
    public static var barLeading: ToolbarItemPlacement {
        #if os(iOS)
        .topBarLeading
        #else
        .navigation
        #endif
    }

    /// The bar's trailing edge on iOS; the toolbar's main actions on a Mac.
    public static var barTrailing: ToolbarItemPlacement {
        #if os(iOS)
        .topBarTrailing
        #else
        .primaryAction
        #endif
    }

    /// Where a sheet's close button goes: the bar's trailing edge on iOS, the cancel position on a Mac.
    public static var sheetClose: ToolbarItemPlacement {
        #if os(iOS)
        .topBarTrailing
        #else
        .cancellationAction
        #endif
    }

}
