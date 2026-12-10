public import Foundation
import Translation
import WordModelKit

public enum SupportedLanguages {

    /// Languages Apple's on-device translation offers, sorted by name in the person's language.
    @concurrent
    public static func load() async -> [Locale.Language] {
        let availability = LanguageAvailability()
        return await availability.supportedLanguages
            .sorted { $0.fullDisplayName.localizedStandardCompare($1.fullDisplayName) == .orderedAscending }
    }

}
