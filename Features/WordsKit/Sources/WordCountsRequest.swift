import Foundation
import SQLiteData
import WordModelKit

/// How many words a language has at each stage and in the archive, for the Mac sidebar's badges.
struct WordCountsRequest: FetchKeyRequest, Hashable {

    struct Value: Equatable {
        var counts = [Stage: Int]()
        var archivedCount = 0
    }

    let language: Locale.Language

    func fetch(_ db: Database) throws -> Value {
        let active = Word.practice(in: self.language)
        return Value(
            counts: try Dictionary(uniqueKeysWithValues: Stage.allCases.map { stage in
                (stage, try Word.filtered(active, stage: stage).fetchCount(db))
            }),
            archivedCount: try Word.library.where { $0.sourceLanguage.eq(self.language) && $0.isArchived }.fetchCount(db),
        )
    }

}
