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
        Value(
            counts: try Dictionary(uniqueKeysWithValues: Stage.allCases.map { stage in
                (stage, try Word.active(in: self.language, stage: stage).fetchCount(db))
            }),
            archivedCount: try Word.archived(in: self.language).fetchCount(db),
        )
    }

}
