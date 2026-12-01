public import Foundation
public import SwiftUI
import WordModelKit

/// The toolbar globe: picks the language whose words the Words and Learn tabs show.
public struct LanguageMenu: View {

    private let languages: [Locale.Language]

    @Binding private var selection: Locale.Language

    public init(languages: [Locale.Language], selection: Binding<Locale.Language>) {
        self.languages = languages
        self._selection = selection
    }

    public var body: some View {
        Menu {
            LanguagePicker(languages: self.languages, selection: self.$selection) {
                EmptyView()
            }
        } label: {
            Image(systemName: "globe")
        }
        .accessibilityLabel(ComponentKitStrings.LanguageMenu.accessibilityLabel)
    }

}
