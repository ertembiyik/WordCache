import Foundation
import SQLiteData

extension Locale.Language {

    var fullDisplayName: String {
        let currentLocale = Locale.current

        let languageCode = self.minimalIdentifier
        let localizedDescription = currentLocale
            .localizedString(forIdentifier: languageCode)

        return localizedDescription ?? WordCacheStrings.commonNoDescription
    }

    var displayName: String {
        let currentLocale = Locale.current

        let languageCode = self.languageCode?.identifier ?? ""
        let localizedDescription = currentLocale
            .localizedString(forIdentifier: languageCode)

        return localizedDescription ?? WordCacheStrings.commonNoDescription
    }

}
