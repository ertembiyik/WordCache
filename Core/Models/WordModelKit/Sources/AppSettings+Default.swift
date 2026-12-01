public import Foundation

extension AppSettings {

    /// Translates into the person's own language and starts them on English, or Spanish when English is theirs.
    public static func `default`(locale: Locale) -> AppSettings {
        let ownLanguage = Locale.Language(identifier: locale.language.languageCode?.identifier ?? "en")
        let english = Locale.Language(identifier: "en")
        let learned = ownLanguage.id == english.id ? Locale.Language(identifier: "es") : english
        return AppSettings(selectedLanguage: learned, translationLanguage: ownLanguage)
    }

}
