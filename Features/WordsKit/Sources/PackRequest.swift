import Foundation
import LearningKit
import SQLiteData
import WordModelKit

struct PackRequest: FetchKeyRequest, Hashable {
    struct Value: Equatable {
        var pack: WordPack?
        var words = [Word]()
        var mastered: Int {
            self.words.count(where: { $0.stage == .mastered })
        }

        var due = 0
    }

    let id: UUID

    func fetch(_ db: Database) throws -> Value {
        let active = Word.where { $0.packID.eq(self.id) && !$0.isArchived }
        return try Value(
            pack: WordPack.find(self.id).fetchOne(db),
            words: active.order { ($0.createdAt, $0.id) }.fetchAll(db),
            due: Vocabulary.plan(in: db, packIDs: [self.id]).words.count,
        )
    }
}
