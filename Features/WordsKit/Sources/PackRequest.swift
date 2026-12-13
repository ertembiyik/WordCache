import Foundation
import LearningKit
import SQLiteData
import WordModelKit

struct PackRequest: FetchKeyRequest, Hashable {
    struct Value: Equatable {
        var pack: WordPack?
        var cover: String?
        var words = [Word]()
        var counts = [Stage: Int]()
        var due = 0
    }

    let id: UUID
    let stage: Stage?

    func fetch(_ db: Database) throws -> Value {
        let active = Word.where { $0.packID.eq(self.id) && !$0.isArchived }
        return try Value(
            pack: WordPack.find(self.id).fetchOne(db),
            cover: active.order { ($0.createdAt, $0.id) }.select(\.term).fetchOne(db),
            words: Word.filtered(active, stage: self.stage).order { ($0.createdAt, $0.id) }.fetchAll(db),
            counts: Dictionary(uniqueKeysWithValues: Stage.allCases.map { stage in
                (stage, try Word.filtered(active, stage: stage).fetchCount(db))
            }),
            due: Vocabulary.plan(in: db, packID: self.id).words.count,
        )
    }
}
