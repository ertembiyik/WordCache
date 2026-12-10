import SwiftUI
import WordModelKit

/// The languages that have words; the Watch adds none of its own.
struct WatchLanguagePicker: View {

    let languages: [Locale.Language]

    let selection: Locale.Language?

    let onSelect: (Locale.Language) -> Void

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List(self.sortedLanguages) { language in
                Button {
                    self.onSelect(language)
                    self.dismiss()
                } label: {
                    HStack {
                        Text(language.titleWithFlag)
                        Spacer()
                        if language == self.selection {
                            Image(systemName: "checkmark")
                                .foregroundStyle(.tint)
                        }
                    }
                }
                .accessibilityAddTraits(language == self.selection ? .isSelected : [])
            }
            .navigationTitle(WatchLearnKitStrings.Language.title)
        }
    }

    private var sortedLanguages: [Locale.Language] {
        self.languages.sorted { $0.displayName.localizedStandardCompare($1.displayName) == .orderedAscending }
    }

}
