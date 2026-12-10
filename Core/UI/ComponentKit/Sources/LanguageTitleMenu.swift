public import Foundation
public import SwiftUI
import WordModelKit

/// The screen's title, "English 🇺🇸", which is also the menu that picks the language being learned. Placed as a leading
/// toolbar item so it stays large instead of collapsing into a small centred title on scroll. On a Mac it is an ordinary
/// toolbar menu beside the window's title.
public struct LanguageTitleMenu: ToolbarContent {

    private let languages: [Locale.Language]

    @Binding private var selection: Locale.Language

    public init(languages: [Locale.Language], selection: Binding<Locale.Language>) {
        self.languages = languages
        self._selection = selection
    }

    public var body: some ToolbarContent {
        ToolbarItem(placement: .barLeading) {
            Menu {
                LanguagePicker(languages: self.languages, selection: self.$selection) {
                    EmptyView()
                }
            } label: {
                #if os(iOS)
                Text(self.selection.titleWithFlag)
                    .font(.title.bold())
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .fixedSize()
                #else
                // A Mac toolbar keeps its controls at the toolbar's own size.
                Text(self.selection.titleWithFlag)
                #endif
            }
            .accessibilityLabel(ComponentKitStrings.LanguageMenu.accessibilityLabel)
            .accessibilityValue(self.selection.displayName)
        }
        #if os(iOS)
        .sharedBackgroundVisibility(.hidden)
        #endif
    }

}
