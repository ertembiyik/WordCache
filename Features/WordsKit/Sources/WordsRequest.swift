import Foundation
import SQLiteData
import WordModelKit

/// Everything the Words tab shows for a language, read in one transaction: the list (one stage, or all), each stage's count, and the archive's count.
struct WordsRequest: FetchKeyRequest, Hashable {

    struct Value: Equatable {
        var words = [Word]()
        var counts = [Stage: Int]()
        var archivedCount = 0
    }

    let language: Locale.Language

    let stage: Stage?

    func fetch(_ db: Database) throws -> Value {
        let words =
            if let stage = self.stage {
                Word.active(in: self.language, stage: stage)
            } else {
                Word.active(in: self.language)
            }
        return Value(
            words: try words.order { $0.createdAt.desc() }.fetchAll(db),
            counts: try Dictionary(uniqueKeysWithValues: Stage.allCases.map { stage in
                (stage, try Word.active(in: self.language, stage: stage).fetchCount(db))
            }),
            archivedCount: try Word.archived(in: self.language).fetchCount(db),
        )
    }

}
