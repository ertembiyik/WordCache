public import Foundation
import WordModelKit
#if !os(watchOS)
import Translation
#endif

public enum SupportedLanguages {

    /// Languages Apple's on-device translation offers, sorted by name in the person's language. Empty on Apple Watch,
    /// which has no on-device translation.
    @concurrent
    public static func load() async -> [Locale.Language] {
        #if !os(watchOS)
        let availability = LanguageAvailability()
        return await availability.supportedLanguages
            .sorted { $0.fullDisplayName.localizedStandardCompare($1.fullDisplayName) == .orderedAscending }
        #else
        return []
        #endif
    }

}
