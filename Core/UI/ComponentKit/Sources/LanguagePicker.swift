public import Foundation
public import SwiftUI
import WordModelKit

/// Picks a language by its stored identifier: "en" and Apple's "en-US" are different `Locale.Language` values but the same choice.
public struct LanguagePicker<Label: View>: View {

    private let languages: [Locale.Language]

    @Binding private var selection: Locale.Language

    private let label: Label

    public init(languages: [Locale.Language], selection: Binding<Locale.Language>, @ViewBuilder label: () -> Label) {
        self.languages = languages
        self._selection = selection
        self.label = label()
    }

    public var body: some View {
        Picker(selection: Binding {
            self.selection.id
        } set: { id in
            guard let language = self.languages.first(where: { $0.id == id }) else {
                return
            }

            self.selection = language
        }) {
            ForEach(self.options) { language in
                Text(language.titleWithFlag)
                    .tag(language.id)
            }
        } label: {
            self.label
        }
    }

    /// The selection stays listed while the supported languages load, so the picker always shows it.
    private var options: [Locale.Language] {
        self.languages.contains { $0.id == self.selection.id } ? self.languages : [self.selection] + self.languages
    }

}
