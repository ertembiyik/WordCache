import Foundation
import WordModelKit

/// A saved word as the tools return it.
struct WordRecord: Codable, Equatable, Sendable {

    let id: String

    let term: String

    let translation: String

    /// BCP 47 codes, as stored.
    let language: String

    let translationLanguage: String

    /// "new", "learning" or "mastered".
    let stage: String

    /// ISO 8601; nil until the word has been practised once.
    let dueAt: String?

    let createdAt: String

    let reviews: Int

    let lapses: Int

    enum CodingKeys: String, CodingKey {
        case id
        case term
        case translation
        case language
        case translationLanguage = "translation_language"
        case stage
        case dueAt = "due_at"
        case createdAt = "created_at"
        case reviews
        case lapses
    }

    init(_ word: Word) {
        self.id = word.id.uuidString
        self.term = word.term
        self.translation = word.translation
        self.language = word.sourceLanguage.minimalIdentifier
        self.translationLanguage = word.targetLanguage.minimalIdentifier
        self.stage = word.stage.toolName
        self.dueAt = word.memory.state == .new ? nil : word.memory.dueAt.formatted(.iso8601)
        self.createdAt = word.createdAt.formatted(.iso8601)
        self.reviews = word.memory.reps
        self.lapses = word.memory.lapses
    }

}

extension Stage {

    var toolName: String {
        switch self {
        case .new:
            "new"
        case .learning:
            "learning"
        case .mastered:
            "mastered"
        }
    }

    init?(toolName: String) {
        guard let stage = Stage.allCases.first(where: { $0.toolName == toolName }) else {
            return nil
        }

        self = stage
    }

}
