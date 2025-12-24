import Foundation
import SQLiteData

@Table("appSettings")
struct AppSettings: Identifiable, Equatable {

    static let primaryKey = "main"

    @Column(primaryKey: true)
    var id: String = Self.primaryKey

    var selectedLanguageIdentifier: String

    var defaultTranslationLanguageIdentifier: String

    var selectedLanguage: Locale.Language {
        Locale.Language(identifier: self.selectedLanguageIdentifier)
    }

    var defaultTranslationLanguage: Locale.Language {
        Locale.Language(identifier: self.defaultTranslationLanguageIdentifier)
    }

}
