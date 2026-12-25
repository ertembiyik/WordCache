import Foundation
import SQLiteData
import WordModelKit

/// Everything the Words tab shows for a language, read in one transaction: the list (one stage, or all), each stage's count, and the archive's count.
struct WordsRequest: FetchKeyRequest, Hashable {

    struct Value: Equatable {
        var packs = [WordPack]()
        var words = [Word]()
        /// The filter `words` was read with, so an empty list is explained for the right stage while the next one loads.
        var stage: Stage?
        var counts = [Stage: Int]()
        var archivedCount = 0
    }

    let language: Locale.Language

    let source: WordSource
    let stage: Stage?

    func fetch(_ db: Database) throws -> Value {
        let counts = try WordCountsRequest(language: self.language, source: self.source).fetch(db)
        let active = self.source.words(in: self.language).where { $0.isArchived.eq(false) }
        let words = Word.filtered(active, stage: self.stage)
        return Value(
            packs: try WordPack.order { $0.createdAt.desc() }.fetchAll(db),
            words: try words.order { $0.createdAt.desc() }.fetchAll(db),
            stage: self.stage,
            counts: counts.counts,
            archivedCount: counts.archivedCount,
        )
    }

}
