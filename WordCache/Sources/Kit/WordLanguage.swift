import Foundation
import SQLiteData

enum WordLanguage: String, Equatable, CaseIterable, Identifiable, Codable, Sendable, QueryBindable {

    case english = "English"
    case spanish = "Spanish"
    case french = "French"
    case russian = "Russian"

    var id: String {
        self.rawValue
    }

    var displayName: String {
        self.rawValue
    }

    var locale: Locale.Language {
        switch self {
        case .english:
            Locale.Language(identifier: "en")
        case .spanish:
            Locale.Language(identifier: "es")
        case .french:
            Locale.Language(identifier: "fr")
        case .russian:
            Locale.Language(identifier: "ru")
        }
    }

}
