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
    }

    let language: Locale.Language

    let period: Statistics.Period

    func fetch(_ db: Database) throws -> Value {
        let now = Date()
        let start = Date.SecondsRepresentation(queryOutput: self.period.start(now: now, calendar: .current))
        let words = Word.where { $0.sourceLanguage.eq(self.language) }
        let reviews = Review
            .join(Word.all) { $0.wordID.eq($1.id) }
            .where { $1.sourceLanguage.eq(self.language) }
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
        )
    }

}
