public import Foundation
public import SwiftUI
import WordModelKit

/// The screen's title, "English 🇺🇸", which is also the menu that picks the language being learned. Placed as a leading
/// toolbar item so it stays large instead of collapsing into a small centred title on scroll.
public struct LanguageTitleMenu: ToolbarContent {

    private let languages: [Locale.Language]

    @Binding private var selection: Locale.Language

    public init(languages: [Locale.Language], selection: Binding<Locale.Language>) {
        self.languages = languages
        self._selection = selection
    }

    public var body: some ToolbarContent {
        ToolbarItem(placement: .topBarLeading) {
            Menu {
                LanguagePicker(languages: self.languages, selection: self.$selection) {
                    EmptyView()
                }
            } label: {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(self.selection.titleWithFlag)
                        .font(.largeTitle.bold())
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                    Image(systemName: "chevron.down")
                        .font(.body.weight(.semibold))
                        .foregroundStyle(.secondary)
                }
                .fixedSize()
            }
            .accessibilityLabel(ComponentKitStrings.LanguageMenu.accessibilityLabel)
            .accessibilityValue(self.selection.displayName)
        }
        .sharedBackgroundVisibility(.hidden)
    }

}
