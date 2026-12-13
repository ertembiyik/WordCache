import Foundation
import LearningKit
import SQLiteData
import WordModelKit

/// Everything the statistics sheet shows for a language, read in one transaction.
struct StatisticsRequest: FetchKeyRequest, Hashable {

    struct Value: Equatable {
        var statistics = Statistics()
        var wordCount = 0
        var masteredCount = 0
        var reviewCount = 0
        var rememberedCount = 0
        /// The newest words added and mastered in the period, for the cards people share.
        var newWords = [Word]()
        var masteredWords = [Word]()
        /// The newest words of all, for a period that added none.
        var recentWords = [Word]()
        /// Days in a row with a review in this language.
        var streak = 0
    }

    let language: Locale.Language

    let period: Statistics.Period

    /// As many words as a card has room for.
    static let cardWordLimit = 6

    func fetch(_ db: Database) throws -> Value {
        let now = Date()
        let start = Date.SecondsRepresentation(queryOutput: self.period.start(now: now, calendar: .current))
        let words = Word.library.where { $0.sourceLanguage.eq(self.language) }
        let reviews = Review
            .join(Word.all) { $0.wordID.eq($1.id) }
            .where { review, _ in review.wordID.in(words.select(\.id)) }
        return Value(
            statistics: Statistics(
                period: self.period,
                dates: [
                    .added: try words.where { $0.createdAt.gte(start) }.select(\.createdAt).fetchAll(db),
                    .reviewed: try reviews.where { review, _ in review.reviewedAt.gte(start) }
                        .select { review, _ in review.reviewedAt }
                        .fetchAll(db),
                    .mastered: try words.where { $0.masteredAt.gte(Optional(start)) }.select(\.masteredAt).fetchAll(db)
                        .compactMap(\.self),
                ],
                now: now,
            ),
            wordCount: try words.fetchCount(db),
            masteredCount: try words.where { $0.masteredAt.isNot(nil) }.fetchCount(db),
            reviewCount: try reviews.select { review, _ in review.id.count() }.fetchOne(db) ?? 0,
            rememberedCount: try reviews.where { review, _ in review.grade.eq(Grade.remembered) }
                .select { review, _ in review.id.count() }
                .fetchOne(db) ?? 0,
            newWords: try words.where { $0.createdAt.gte(start) }
                .order { $0.createdAt.desc() }
                .limit(Self.cardWordLimit)
                .fetchAll(db),
            masteredWords: try words.where { $0.masteredAt.gte(Optional(start)) }
                .order { $0.masteredAt.desc() }
                .limit(Self.cardWordLimit)
                .fetchAll(db),
            recentWords: try words.order { $0.createdAt.desc() }.limit(Self.cardWordLimit).fetchAll(db),
            streak: Streak.days(
                reviewedAt: try reviews.select { review, _ in review.reviewedAt }.fetchAll(db),
                now: now,
            ),
        )
    }

}
