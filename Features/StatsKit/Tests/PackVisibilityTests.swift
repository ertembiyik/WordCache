import CustomDump
import Dependencies
import DependenciesTestSupport
import Foundation
import LearningKit
import SQLiteData
import Testing
import WordModelKit
@testable import StatsKit

@Suite(.timeLimit(.minutes(1)), .dependencies { try $0.bootstrapDatabase() })
struct PackVisibilityTests {
    @Dependency(\.defaultDatabase) private var database

    @Test
    func visibility() async throws {
        let vocabulary = Vocabulary(database: self.database)
        let language = Locale.Language(identifier: "de")
        let document = try WordPackDocument(
            title: "Food",
            learn: "de",
            speak: "en",
            cards: [.init(word: "Ei", translation: "egg"), .init(word: "Tee", translation: "tea")],
        )
        let snapshot = try await vocabulary.importPack(document)
        try await vocabulary.grade(try #require(snapshot.words.first), .remembered)
        try await vocabulary.grade(try #require(snapshot.words.last), .forgot, at: Date().addingTimeInterval(-86400 * 10))
        for visible in [true, false] {
            try vocabulary.updateSettings { $0.showPackWords = visible }
            try await self.database.read { db in
                let stats = try StatisticsRequest(language: language, period: .week).fetch(db)
                expectNoDifference(stats.wordCount, 2)
                expectNoDifference(stats.reviewCount, 2)
                expectNoDifference(stats.rememberedCount, 1)
                expectNoDifference(stats.statistics.total(.reviewed), 1)
                expectNoDifference(stats.streak, 1)
                expectNoDifference(stats.recentWords.count, 2)
            }
        }
    }
}
