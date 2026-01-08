import Foundation
import SQLiteData

@Table("appSettings")
struct AppSettings: Identifiable, Equatable {

    static let primaryKey = "main"

    static let defaultMaxSwipeSessionCards = 10

    static let defaultSwipesToLearn = 5

    @Column(primaryKey: true)
    var id: String = Self.primaryKey

    var selectedLanguageIdentifier: String

    var defaultTranslationLanguageIdentifier: String

    var maxSwipeSessionCards: Int = Self.defaultMaxSwipeSessionCards

    var swipesToLearn: Int = Self.defaultSwipesToLearn

    var selectedLanguage: Locale.Language {
        Locale.Language(identifier: self.selectedLanguageIdentifier)
    }

    var defaultTranslationLanguage: Locale.Language {
        Locale.Language(identifier: self.defaultTranslationLanguageIdentifier)
    }

}
