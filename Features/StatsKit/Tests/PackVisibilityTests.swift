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
        for visible in [true, false] {
            try vocabulary.updateSettings { $0.showPackWords = visible }
            try await self.database.read { db in
                let stats = try StatisticsRequest(language: language, period: .week).fetch(db)
                expectNoDifference(stats.wordCount, visible ? 2 : 0)
                expectNoDifference(stats.reviewCount, visible ? 1 : 0)
                expectNoDifference(stats.streak, visible ? 1 : 0)
                expectNoDifference(stats.recentWords.count, visible ? 2 : 0)
            }
        }
    }
}
