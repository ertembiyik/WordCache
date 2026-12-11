/// The arguments of each tool, decoded from the call's JSON.
enum WordToolInputs {

    struct AddWord: Codable, Equatable, Sendable {

        var term: String

        var language: String?

        var translation: String?

        var translationLanguage: String?

        enum CodingKeys: String, CodingKey {
            case term
            case language
            case translation
            case translationLanguage = "translation_language"
        }

    }

    struct SearchWords: Codable, Equatable, Sendable {

        var query: String?

        var language: String?

        var stage: String?

        var limit: Int?

        var offset: Int?

    }

    struct ListDueWords: Codable, Equatable, Sendable {

        var language: String?

        var limit: Int?

        var offset: Int?

    }

    struct RecordReview: Codable, Equatable, Sendable {

        var wordID: String

        var result: String

        enum CodingKeys: String, CodingKey {
            case wordID = "word_id"
            case result
        }

    }

    struct GetStatistics: Codable, Equatable, Sendable {

        var language: String?

        var period: String?

    }

    struct ListLanguages: Codable, Equatable, Sendable {

        var translationLanguage: String?

        enum CodingKeys: String, CodingKey {
            case translationLanguage = "translation_language"
        }

    }

}
