import Foundation
import SQLiteData
import WordModelKit

struct PacksRequest: FetchKeyRequest {
    @Selection
    struct Row: Equatable, Sendable {
        let pack: WordPack
        let total: Int
        let cover: String?
        let fresh: Int
        let mastered: Int
        var learning: Int {
            self.total - self.fresh - self.mastered
        }
    }

    func fetch(_ db: Database) throws -> [Row] {
        try WordPack.group(by: \.id).order { $0.createdAt.desc() }
            .leftJoin(Word.all) { $1.packID.eq($0.id) && !$1.isArchived }
            .select { packs, words in
                Row.Columns(
                    pack: packs,
                    total: words.id.count(),
                    cover: #sql(
                        "(SELECT term FROM words WHERE packID = \(packs.id) AND NOT isArchived ORDER BY createdAt, id LIMIT 1)",
                        as: String?.self,
                    ),
                    fresh: words.id.count(filter: words.memory.state.eq(MemoryState.new)),
                    mastered: words.id
                        .count(filter: words.memory.state.eq(MemoryState.review) && words.memory.stability
                            .gte(Optional(Memory.masteredStability))),
                )
            }.fetchAll(db)
    }
}
