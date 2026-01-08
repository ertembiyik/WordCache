import Dependencies
import SQLiteData
import SwiftUI

struct LanguageSelectionToolbarView: View {

    @Dependency(\.defaultDatabase) private var database

    @State @FetchOne(AppSettings.find(AppSettings.primaryKey)) private var appSettings: AppSettings?

    @Binding private var selectedLanguage: Locale.Language
    @Binding private var defaultTranslationLanguage: Locale.Language
    @Binding private var error: Error?

    private let supportedLanguages: [Locale.Language]

    init(selectedLanguage: Binding<Locale.Language>,
         defaultTranslationLanguage: Binding<Locale.Language>,
         supportedLanguages: [Locale.Language],
         error: Binding<Error?>) {
        self._selectedLanguage = selectedLanguage
        self._defaultTranslationLanguage = defaultTranslationLanguage
        self._error = error
        self.supportedLanguages = supportedLanguages
    }

    var body: some View {
        Menu {
            ForEach(self.supportedLanguages) { language in
                Button {
                    self.handleLanguageSelection(language)
                } label: {
                    HStack {
                        Text(
                            "\(language.fullDisplayName) \(LanguageFlags.all[language.id] ?? "🏳️")"
                        )

                        Spacer()

                        if self.selectedLanguage.id == language.id {
                            Image(systemName: "checkmark")
                        }
                    }
                }
            }
        } label: {
            Image(systemName: "globe")
        }
    }

    private func handleLanguageSelection(_ language: Locale.Language) {
        do {
            try self.persistAppSettings(
                selected: language,
                translation: self.defaultTranslationLanguage
            )

            self.selectedLanguage = language
        } catch {
            self.error = error
        }
    }

    private func persistAppSettings(
        selected: Locale.Language,
        translation: Locale.Language
    ) throws {
        let maxSwipeSessionCards = self.appSettings?.maxSwipeSessionCards
            ?? AppSettings.defaultMaxSwipeSessionCards
        let swipesToLearn = self.appSettings?.swipesToLearn
            ?? AppSettings.defaultSwipesToLearn

        try self.database.write { db in
            try AppSettings.upsert {
                AppSettings(
                    selectedLanguageIdentifier: selected.id,
                    defaultTranslationLanguageIdentifier: translation.id,
                    maxSwipeSessionCards: maxSwipeSessionCards,
                    swipesToLearn: swipesToLearn
                )
            }
            .execute(db)
        }
    }

}
