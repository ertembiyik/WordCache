import Foundation
import SQLiteData
import WordModelKit

/// Everything the Words tab shows for a language, read in one transaction: the list (one stage, or all), each stage's count, and the archive's count.
struct WordsRequest: FetchKeyRequest, Hashable {

    struct Value: Equatable {
        var words = [Word]()
        /// The filter `words` was read with, so an empty list is explained for the right stage while the next one loads.
        var stage: Stage?
        var counts = [Stage: Int]()
        var archivedCount = 0
    }

    let language: Locale.Language

    let stage: Stage?

    func fetch(_ db: Database) throws -> Value {
        let active = Word.practice(in: self.language)
        let words = Word.filtered(active, stage: self.stage)
        return Value(
            words: try words.order { $0.createdAt.desc() }.fetchAll(db),
            stage: self.stage,
            counts: try Dictionary(uniqueKeysWithValues: Stage.allCases.map { stage in
                (stage, try Word.filtered(active, stage: stage).fetchCount(db))
            }),
            archivedCount: try Word.library.where { $0.sourceLanguage.eq(self.language) && $0.isArchived }.fetchCount(db),
        )
    }

}
