public import Foundation

extension AppSettings {

    /// Translates into the person's own language and starts them on English, or Spanish when English is theirs.
    public static func `default`(locale: Locale) -> AppSettings {
        let ownLanguage = Locale.Language(identifier: locale.language.languageCode?.identifier ?? "en")
        return AppSettings(selectedLanguage: self.learnedLanguage(speaking: ownLanguage), translationLanguage: ownLanguage)
    }

    /// The language to start learning for someone who speaks `language`: English, or Spanish when English is theirs.
    public static func learnedLanguage(speaking language: Locale.Language) -> Locale.Language {
        Locale.Language(identifier: language.languageCode?.identifier == "en" ? "es" : "en")
    }

}
