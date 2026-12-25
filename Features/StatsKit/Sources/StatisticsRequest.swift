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
        let periodStart = self.period.start(now: now, calendar: .current)
        let start = Date.SecondsRepresentation(queryOutput: periodStart)
        let words = Word.where { $0.sourceLanguage.eq(self.language) }
        // Read once and counted here: finding a language's reviews is the slow part.
        let reviews = try Review.where { $0.wordID.in(words.select(\.id)) }
            .select { ($0.reviewedAt, $0.grade) }
            .fetchAll(db)
        return Value(
            statistics: Statistics(
                period: self.period,
                dates: [
                    .added: try words.where { $0.createdAt.gte(start) }.select(\.createdAt).fetchAll(db),
                    .reviewed: reviews.map(\.0).filter { $0 >= periodStart },
                    .mastered: try words.where { $0.masteredAt.gte(Optional(start)) }.select(\.masteredAt).fetchAll(db)
                        .compactMap(\.self),
                ],
                now: now,
            ),
            wordCount: try words.fetchCount(db),
            masteredCount: try words.where { $0.masteredAt.isNot(nil) }.fetchCount(db),
            reviewCount: reviews.count,
            rememberedCount: reviews.count { $0.1 == .remembered },
            newWords: try words.where { $0.createdAt.gte(start) }
                .order { $0.createdAt.desc() }
                .limit(Self.cardWordLimit)
                .fetchAll(db),
            masteredWords: try words.where { $0.masteredAt.gte(Optional(start)) }
                .order { $0.masteredAt.desc() }
                .limit(Self.cardWordLimit)
                .fetchAll(db),
            recentWords: try words.order { $0.createdAt.desc() }.limit(Self.cardWordLimit).fetchAll(db),
            streak: try Streak.days(reviewing: words, in: db, now: now),
        )
    }

}
