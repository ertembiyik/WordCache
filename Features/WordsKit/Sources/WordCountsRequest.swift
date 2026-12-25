import Foundation
import SQLiteData
import WordModelKit

/// How many words a language has at each stage and in the archive, for the Mac filter counts.
struct WordCountsRequest: FetchKeyRequest, Hashable {

    struct Value: Equatable {
        var counts = [Stage: Int]()
        var archivedCount = 0
    }

    let language: Locale.Language

    let source: WordSource

    func fetch(_ db: Database) throws -> Value {
        let active = self.source.words(in: self.language).where { $0.isArchived.eq(false) }
        return Value(
            counts: try Dictionary(uniqueKeysWithValues: Stage.allCases.map { stage in
                (stage, try Word.filtered(active, stage: stage).fetchCount(db))
            }),
            archivedCount: try self.source.words(in: self.language).where { $0.isArchived.eq(true) }.fetchCount(db),
        )
    }

}
