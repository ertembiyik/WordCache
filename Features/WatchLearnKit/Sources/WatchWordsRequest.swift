import Foundation
import LearningKit
import SQLiteData
import WordModelKit

/// What the Watch's list and statistics show for a language, read in one transaction: the words, each stage's count and the streak.
struct WatchWordsRequest: FetchKeyRequest {

    struct Value: Equatable {
        var words = [Word]()
        var counts = [Stage: Int]()
        var streak = 0
    }

    let language: Locale.Language

    let stage: Stage?

    func fetch(_ db: Database) throws -> Value {
        let active = Word.practice(in: self.language)
        let words = Word.filtered(active, stage: self.stage)
        let allWords = Word.where { $0.sourceLanguage.eq(self.language) }
        let reviewDates = try Review
            .join(Word.all) { $0.wordID.eq($1.id) }
            .where { review, _ in review.wordID.in(allWords.select(\.id)) }
            .select { review, _ in review.reviewedAt }
            .fetchAll(db)
        return Value(
            words: try words.order { $0.createdAt.desc() }.fetchAll(db),
            counts: try Dictionary(uniqueKeysWithValues: Stage.allCases.map { stage in
                (stage, try Word.filtered(active, stage: stage).fetchCount(db))
            }),
            streak: Streak.days(reviewedAt: reviewDates),
        )
    }

}
