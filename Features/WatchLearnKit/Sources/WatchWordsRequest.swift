import Foundation
import SQLiteData
import WordModelKit

/// What the Watch's list shows for a language, read in one transaction: the words (one stage, or all) and each stage's count.
struct WatchWordsRequest: FetchKeyRequest {

    struct Value: Equatable {
        var words = [Word]()
        var counts = [Stage: Int]()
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
        )
    }

}
